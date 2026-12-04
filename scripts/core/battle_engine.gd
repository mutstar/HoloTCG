class_name BattleEngine
extends RefCounted

const BASE_COLLISION_DAMAGE := 6
const HAND_DRAW_COUNT := 5
const BASE_MAX_ENERGY := 3
const OVERWORK_STRESS_COST := 20

var rng := RandomNumberGenerator.new()
var grid := GridSystem.new()

var run_state: RunState = null
var hero: UnitState = null
var supporters: Array = []   # Array[MemberData]

var node_type: int = GameTypes.MapNodeType.BATTLE
var floor_num: int = 1
var encounter_title: String = ""
var encounter_subtitle: String = ""
var gold_reward: int = 40

var turn_number: int = 0
var max_energy: int = BASE_MAX_ENERGY
var energy: int = BASE_MAX_ENERGY
var free_steps_left: int = 1

var draw_pile: Array = []    # Array[CardData]
var hand: Array = []         # Array[CardData]
var discard_pile: Array = [] # Array[CardData]
var exhaust_pile: Array = [] # Array[CardData]

var battle_over: bool = false
var battle_won: bool = false


func _init() -> void:
	rng.randomize()


func start_battle_from_run(p_run: RunState, p_node_type: int, p_floor: int) -> Array:
	run_state = p_run
	supporters = p_run.supporters.duplicate()
	node_type = p_node_type
	floor_num = p_floor
	battle_over = false
	battle_won = false
	turn_number = 0

	var enc: Dictionary = ContentDB.create_encounter(node_type, floor_num, rng)
	encounter_title = String(enc["title"])
	encounter_subtitle = String(enc["subtitle"])
	gold_reward = int(enc["gold_reward"])
	grid.reset_tiles()

	hero = UnitState.from_member(run_state.main_member, run_state.hp, run_state.max_hp, run_state.stress)
	grid.allies = [hero]

	grid.enemies.clear()
	var enemy_list: Array = enc["enemies"]
	var alert_hp_bonus := run_state.alert_level * 4 if run_state != null else 0
	for i in range(enemy_list.size()):
		var item: Dictionary = enemy_list[i]
		var eu := UnitState.from_enemy(item["data"], i, item["pos"])
		if alert_hp_bonus > 0:
			eu.max_hp += alert_hp_bonus
			eu.hp += alert_hp_bonus
		grid.enemies.append(eu)

	# Build fresh draw pile from run_state.master_deck
	draw_pile.clear()
	hand.clear()
	discard_pile.clear()
	exhaust_pile.clear()
	for c in run_state.master_deck:
		draw_pile.append(c.duplicate_card())
	_shuffle_array(draw_pile)

	# Start-of-battle relic triggers
	var start_logs: Array = []
	if _has_relic("elf_talisman"):
		hero.stress = maxi(0, hero.stress - 15)
		hero.hp = mini(hero.max_hp, hero.hp + 4)
		start_logs.append("[유물: 엘프의 호부] 스트레스 -15, HP +4!")

	begin_player_turn()

	if _has_relic("silver_badge"):
		hero.block += 12
		start_logs.append("[유물: 백은기사단 뱃지] 시작 방어도 +12!")
	if _has_relic("gen3_bracelet"):
		energy += 1
		free_steps_left += 1
		start_logs.append("[유물: 3기생 우정 팔찌] 1턴 에너지 +1, 무료 스텝 +1!")

	return start_logs


func _has_relic(relic_id: String) -> bool:
	return run_state != null and run_state.has_relic(relic_id)


func _collision_damage() -> int:
	return 12 if _has_relic("bump_spring") else BASE_COLLISION_DAMAGE


func begin_player_turn() -> void:
	turn_number += 1
	energy = max_energy
	free_steps_left = 1
	if hero != null and hero.is_alive():
		hero.start_turn_reset()
	_draw_cards(HAND_DRAW_COUNT)
	_plan_stage_environment()
	_plan_enemy_intents()


# Zone 1 Dynamic Environment (Into the Breach style!):
# - Every 2 turns (1, 3, 5...): Roaming Spotlight shifts to fresh ally & enemy tiles!
# - Every turn: Overhead Stage Light Rig telegraphs to fall at turn end (18 dmg to ANY unit standing there!)
func _plan_stage_environment() -> void:
	# 1. Roaming Spotlight shifts every 2 turns
	if turn_number % 2 == 1:
		for c in range(3):
			for r in range(3):
				grid.ally_tiles[Vector2i(c, r)] = GameTypes.TileType.NORMAL
				grid.enemy_tiles[Vector2i(c, r)] = GameTypes.TileType.NORMAL
		var ally_spot := Vector2i(rng.randi_range(0, 2), rng.randi_range(0, 2))
		var enemy_spot := Vector2i(rng.randi_range(0, 2), rng.randi_range(0, 2))
		grid.ally_tiles[ally_spot] = GameTypes.TileType.SPOTLIGHT
		grid.enemy_tiles[enemy_spot] = GameTypes.TileType.SPOTLIGHT

	# 2. Telegraph Falling Overhead Stage Lights (1 on Ally grid, 1 on Enemy grid — 18 dmg!)
	grid.falling_lights.clear()
	if hero != null and hero.is_alive():
		var a_pos := hero.grid_pos
		if rng.randf() < 0.45:
			var adj := grid.get_adjacent_empty_cells(GameTypes.Side.ALLY, hero.grid_pos)
			if not adj.is_empty():
				a_pos = adj[rng.randi_range(0, adj.size() - 1)]
		grid.falling_lights.append({"side": GameTypes.Side.ALLY, "pos": a_pos, "damage": 18})

	var alive_enemies := grid.get_alive_units(GameTypes.Side.ENEMY)
	if not alive_enemies.is_empty():
		var ref_e: UnitState = alive_enemies[rng.randi_range(0, alive_enemies.size() - 1)]
		var e_pos := ref_e.grid_pos
		# 60% chance to telegraph 1 tile BEHIND an enemy so player can Knockback them right under the falling light!
		var behind := Vector2i(ref_e.grid_pos.x + 1, ref_e.grid_pos.y)
		if GridSystem.is_valid_cell(behind) and rng.randf() < 0.60:
			e_pos = behind
		grid.falling_lights.append({"side": GameTypes.Side.ENEMY, "pos": e_pos, "damage": 18})


func _plan_enemy_intents() -> void:
	if hero == null or not hero.is_alive():
		return
	for e in grid.get_alive_units(GameTypes.Side.ENEMY):
		var enemy: UnitState = e
		var patterns: Array = enemy.enemy_data.patterns
		if patterns.is_empty():
			continue
		var pat: Dictionary = patterns[enemy.pattern_index % patterns.size()]
		enemy.pattern_index += 1
		enemy.current_intent = pat

		if int(pat["type"]) == GameTypes.EnemyIntentType.BUFF_BLOCK:
			enemy.intent_target_cell = enemy.grid_pos
			enemy.intent_affected_cells = []
			continue

		# Target hero's current tile (or slightly offset for AoE variety)
		var t_pos := hero.grid_pos
		if int(pat["aoe_shape"]) == GameTypes.AoeShape.SINGLE and rng.randf() < 0.15:
			# Rare minor scatter
			var adj := grid.get_adjacent_empty_cells(GameTypes.Side.ALLY, hero.grid_pos)
			if not adj.is_empty():
				t_pos = adj[rng.randi_range(0, adj.size() - 1)]
		enemy.intent_target_cell = t_pos
		enemy.intent_affected_cells = GridSystem.get_aoe_cells(t_pos, int(pat["aoe_shape"]))


func get_telegraphed_ally_cells() -> Dictionary:
	var map: Dictionary = {}
	for e in grid.get_alive_units(GameTypes.Side.ENEMY):
		for cell in e.intent_affected_cells:
			if not map.has(cell):
				map[cell] = []
			map[cell].append(e)
	return map


func can_free_step(dest: Vector2i) -> bool:
	if battle_over or free_steps_left <= 0 or hero == null or not hero.is_alive():
		return false
	if not GridSystem.is_valid_cell(dest) or dest == hero.grid_pos:
		return false
	var dist := absi(dest.x - hero.grid_pos.x) + absi(dest.y - hero.grid_pos.y)
	return dist == 1


func execute_free_step(dest: Vector2i) -> Dictionary:
	var result := {"ok": false, "popups": [], "log": ""}
	if not can_free_step(dest):
		return result
	hero.grid_pos = dest
	free_steps_left -= 1
	result["ok"] = true
	result["log"] = "[무료 스텝] %s 이동 (%d열 %d행)" % [hero.short_name, dest.x + 1, dest.y + 1]
	result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "스텝!", "color": Color(0.45, 0.94, 1.0)})
	return result


func preview_card(card: CardData) -> Dictionary:
	var is_overwork := (card.cost > energy)
	var is_spotlight := hero != null and grid.get_tile_type(GameTypes.Side.ALLY, hero.grid_pos) == GameTypes.TileType.SPOTLIGHT
	var is_virtuous := hero != null and hero.resolve_state == GameTypes.ResolveState.VIRTUOUS
	return {
		"can_play": (not battle_over and hero != null and hero.is_alive()),
		"is_overwork": is_overwork,
		"overwork_stress": OVERWORK_STRESS_COST if is_overwork else 0,
		"spotlight_active": is_spotlight,
		"spotlight_no_penalty": _has_relic("stage_lens"),
		"virtue_boost": is_virtuous and card.category == GameTypes.CardCategory.MAIN,
		"target_mode": card.target_mode,
		"aoe_shape": card.aoe_shape,
	}


func play_card(hand_idx: int, target_cell: Vector2i = Vector2i.ZERO) -> Dictionary:
	var result := {
		"ok": false,
		"cutin": {},
		"supporter_swoops": [],   # Array of supporter member ids to swoop!
		"popups": [],
		"resolves": [],
		"log_lines": [],
		"shake": 0.0,
	}
	if battle_over or hero == null or not hero.is_alive():
		return result
	if hand_idx < 0 or hand_idx >= hand.size():
		return result

	var card: CardData = hand[hand_idx]
	var prev := preview_card(card)
	if not prev["can_play"]:
		return result

	var is_overwork: bool = bool(prev["is_overwork"])
	if is_overwork:
		energy = 0
		_add_stress(OVERWORK_STRESS_COST, result, "과로 캐스팅 +%d!" % OVERWORK_STRESS_COST)
		result["log_lines"].append("[과로 캐스팅!] 에너지 부족 → 스트레스 +%d 대가로 [%s] 강제 발동!" % [OVERWORK_STRESS_COST, card.get_display_title()])
	else:
		energy -= card.cost

	hand.remove_at(hand_idx)
	if card.exhaust:
		exhaust_pile.append(card)
	else:
		discard_pile.append(card)

	var is_spotlight: bool = bool(prev["spotlight_active"])
	var power_mult := 1.0
	if is_spotlight:
		power_mult *= (1.50 if _has_relic("stage_lens") else 1.30)
		if not _has_relic("stage_lens") and card.special_tag != "move_to_target" and card.category != GameTypes.CardCategory.ACCIDENT:
			_add_stress(5, result, "조명 +5")
	if bool(prev["virtue_boost"]):
		power_mult *= 1.35

	result["ok"] = true
	result["cutin"] = {
		"actor_uid": hero.uid,
		"actor_name": hero.display_name,
		"actor_short": hero.short_name,
		"skill_name": "%s — %s" % [hero.short_name, card.get_display_title()],
		"line": card.cutin_line,
		"accent_color": hero.get_accent_color(),
		"secondary_color": hero.get_secondary_color(),
		"portrait_path": hero.get_portrait_path(),
		"is_awakening": card.category == GameTypes.CardCategory.AWAKENING,
		"is_accident": card.category == GameTypes.CardCategory.ACCIDENT,
		"side": GameTypes.Side.ALLY,
	}

	# Special Golden Key / Direct Supporter / Double Collab cards!
	if card.special_tag == "golden_key":
		_execute_golden_key(result, power_mult, card.draw_cards)
		_check_battle_end()
		return result
	elif card.special_tag == "double_collab":
		_execute_double_collab(result, power_mult)
		_check_battle_end()
		return result
	elif card.special_tag == "support_direct":
		var sup := ContentDB.get_member_by_id(card.owner_id)
		_execute_supporter_assist(sup, result, power_mult, true)
		_check_battle_end()
		return result

	# Accident cards
	if card.special_tag == "accident_mute":
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "뮤트 해제!", "color": Color(0.82, 0.82, 0.88)})
		result["log_lines"].append("마이크 뮤트 해제 (소멸)")
		_check_battle_end()
		return result
	elif card.special_tag == "accident_ponkotsu":
		var empties := grid.get_adjacent_empty_cells(GameTypes.Side.ALLY, hero.grid_pos)
		if not empties.is_empty():
			hero.grid_pos = empties[rng.randi_range(0, empties.size() - 1)]
		_add_stress(8, result, "실수 +8")
		_draw_cards(1)
		result["log_lines"].append("폰코츠 실수! 자리 이탈 + 스트레스 +8 + 1드로우")
		_check_battle_end()
		return result
	elif card.special_tag == "accident_panic":
		hero.block += 6
		_add_stress(10, result, "사고 +10")
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "+6🛡", "color": Color(0.45, 0.88, 1.0)})
		result["log_lines"].append("방송 사고 수습 (방어 +6, 스트레스 +10)")
		_check_battle_end()
		return result

	# Move effects
	if card.special_tag == "move_to_target" and GridSystem.is_valid_cell(target_cell):
		hero.grid_pos = target_cell
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "이동!", "color": Color(0.45, 0.94, 1.0)})
		result["log_lines"].append("%s [%s] 위치 이동!" % [hero.short_name, card.get_display_title()])
	elif card.move_to_front:
		hero.grid_pos = Vector2i(0, hero.grid_pos.y)
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "전열 돌진!", "color": Color(1.0, 0.78, 0.35)})

	# Special build-around: stress_to_block
	if card.special_tag == "stress_to_block":
		var gain := 6 + int(round(float(hero.stress) * 0.40))
		hero.block += gain
		_reduce_stress(15, result)
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "+%d🛡" % gain, "color": Color(0.45, 0.88, 1.0)})
		result["log_lines"].append("[%s] 긴장감 전환 → 방어도 +%d, 스트레스 -15" % [card.get_display_title(), gain])

	# Special build-around: gamble_dice
	if card.special_tag == "gamble_dice":
		if rng.randf() < 0.5:
			energy += 1
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "대박! 에너지 +1!", "color": Color(0.45, 1.0, 0.72)})
			result["log_lines"].append("[도박 대박!] 에너지 +1 획득!")
		else:
			_add_stress(10, result, "쪽박! +10")
			result["log_lines"].append("[도박 쪽박!] 스트레스 +10!")

	# Damage execution
	if card.power > 0:
		var base_pwr := card.power
		if card.special_tag == "block_as_damage":
			base_pwr += hero.block
		if _has_relic("carrot_charm") and hero.attacks_this_turn == 0:
			base_pwr += 5
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "🥕 +5!", "color": Color(1.0, 0.65, 0.2)})
		hero.attacks_this_turn += 1

		var dmg := maxi(1, int(round(float(base_pwr + hero.atk_buff) * power_mult * hero.next_atk_mult)))
		hero.next_atk_mult = 1.0
		result["shake"] = maxf(float(result["shake"]), 12.0 if card.category == GameTypes.CardCategory.AWAKENING else 8.0)

		var hit_count := maxi(1, card.hits)
		if card.aoe_shape == GameTypes.AoeShape.RANDOM_MULTI:
			for _h in range(hit_count):
				var alive := grid.get_alive_units(GameTypes.Side.ENEMY)
				if alive.is_empty():
					break
				var rand_e: UnitState = alive[rng.randi_range(0, alive.size() - 1)]
				_deal_damage(rand_e, dmg, result, card.status_type, card.status_amount, card.knockback, card.special_tag)
		else:
			var cells := GridSystem.get_aoe_cells(target_cell, card.aoe_shape)
			for _h in range(hit_count):
				var victims: Array = []
				for c in cells:
					var u := grid.get_unit_at(GameTypes.Side.ENEMY, c)
					if u != null and u not in victims:
						victims.append(u)
				for v in victims:
					_deal_damage(v, dmg, result, card.status_type, card.status_amount, card.knockback, card.special_tag)
		result["log_lines"].append("%s [%s] 발동! (위력 %d)" % [hero.short_name, card.get_display_title(), dmg])

	# Block, heal, stress, buffs
	if card.block > 0:
		var b_amt := int(round(float(card.block) * (1.35 if bool(prev["virtue_boost"]) else 1.0)))
		hero.block += b_amt
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "+%d🛡" % b_amt, "color": Color(0.45, 0.88, 1.0)})

	if card.heal > 0:
		var h_amt := int(round(float(card.heal) * power_mult))
		hero.hp = mini(hero.max_hp, hero.hp + h_amt)
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "+%d♥" % h_amt, "color": Color(0.42, 0.96, 0.56)})

	if card.stress_delta < 0:
		_reduce_stress(absi(card.stress_delta), result)
	elif card.stress_delta > 0:
		_add_stress(card.stress_delta, result, "과열 +%d" % card.stress_delta)

	if card.evade > 0:
		hero.evade += card.evade
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "회피 +%d" % card.evade, "color": Color(0.55, 1.0, 0.85)})

	if card.counter > 0:
		hero.counter_dmg = maxi(hero.counter_dmg, card.counter)
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "반격 %d" % hero.counter_dmg, "color": Color(1.0, 0.85, 0.35)})

	if card.atk_buff > 0:
		hero.add_atk_buff(card.atk_buff, 2)
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "공 +%d" % card.atk_buff, "color": Color(1.0, 0.72, 0.35)})

	if card.next_atk_mult > 1.0:
		hero.next_atk_mult = maxf(hero.next_atk_mult, card.next_atk_mult)
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "다음 공격 ×%.1f!" % hero.next_atk_mult, "color": Color(1.0, 0.65, 0.35)})

	if card.random_hop:
		var empties := grid.get_adjacent_empty_cells(GameTypes.Side.ALLY, hero.grid_pos)
		if not empties.is_empty():
			hero.grid_pos = empties[rng.randi_range(0, empties.size() - 1)]
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "대타 점프!", "color": Color(0.45, 0.90, 1.0)})

	if card.cleanse_affliction and hero.resolve_state == GameTypes.ResolveState.AFFLICTED:
		hero.resolve_state = GameTypes.ResolveState.NORMAL
		hero.resolve_label = ""
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "붕괴 해제!", "color": Color(1.0, 0.92, 0.42)})

	if card.energy_gain > 0:
		energy += card.energy_gain
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "에너지 +%d" % card.energy_gain, "color": Color(0.45, 0.95, 1.0)})

	if card.gold_gain > 0 and run_state != null:
		run_state.gold += card.gold_gain
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "+%dG!" % card.gold_gain, "color": Color(1.0, 0.86, 0.32)})

	if card.draw_cards > 0:
		_draw_cards(card.draw_cards)

	if card.risky_chance > 0.0 and rng.randf() < card.risky_chance:
		_add_stress(card.risky_stress, result, "자폭 도박 +%d" % card.risky_stress)
		result["log_lines"].append("[도박 발동!] 반동으로 스트레스 +%d!" % card.risky_stress)

	_check_battle_end()
	return result


func _execute_golden_key(result: Dictionary, power_mult: float, bonus_draw: int) -> void:
	if supporters.is_empty():
		return
	var picked: MemberData = supporters[0]
	_execute_supporter_assist(picked, result, power_mult, true)

	# Golden Key Roulette bonus (부루마불 황금열쇠 랜덤 대박!)
	var roll := rng.randi_range(0, 4)
	var bonus_txt := ""
	match roll:
		0:
			energy += 1
			bonus_txt = "황금열쇠 룰렛: 에너지 +1!"
		1:
			_draw_cards(2)
			bonus_txt = "황금열쇠 룰렛: 카드 2장 드로우!"
		2:
			_reduce_stress(20, result)
			bonus_txt = "황금열쇠 룰렛: 스트레스 -20!"
		3:
			hero.next_atk_mult = maxf(hero.next_atk_mult, 2.0)
			bonus_txt = "황금열쇠 룰렛: 다음 공격 위력 2배!"
		_:
			if run_state != null:
				run_state.gold += 30
			bonus_txt = "황금열쇠 룰렛: 보너스 골드 +30G!"

	result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "🔑 " + bonus_txt, "color": Color(1.0, 0.90, 0.34)})
	result["log_lines"].append("🔑 [%s]" % bonus_txt)
	result["cutin"]["skill_name"] = "★ 황금열쇠: %s" % picked.support_title
	if bonus_draw > 0:
		_draw_cards(bonus_draw)


func _execute_double_collab(result: Dictionary, power_mult: float) -> void:
	if supporters.is_empty():
		return
	var sup: MemberData = supporters[0]
	_execute_supporter_assist(sup, result, power_mult, true)
	if not _check_battle_end():
		_execute_supporter_assist(sup, result, power_mult, false)
	result["cutin"]["skill_name"] = "★ 울트라 콜라보 — %s 2연속 난입!" % sup.short_name
	result["cutin"]["line"] = "최강 콤비 2연속 합동 지원 발동!!"


func _execute_supporter_assist(sup: MemberData, result: Dictionary, power_mult: float, set_cutin: bool) -> void:
	result["supporter_swoops"].append(sup.id)
	if set_cutin:
		result["cutin"] = {
			"actor_uid": "ally_" + sup.id,
			"actor_name": sup.display_name,
			"actor_short": sup.short_name,
			"skill_name": "★ 서포트 난입: %s" % sup.support_title,
			"line": sup.support_quote,
			"accent_color": sup.accent_color,
			"secondary_color": sup.secondary_color,
			"portrait_path": sup.portrait_path,
			"is_awakening": true,
			"is_accident": false,
			"side": GameTypes.Side.ALLY,
		}

	var p: Dictionary = sup.support_payload
	if int(p.get("block", 0)) > 0:
		hero.block += int(p["block"])
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "+%d🛡" % int(p["block"]), "color": Color(0.45, 0.88, 1.0)})
	if int(p.get("counter", 0)) > 0:
		hero.counter_dmg = maxi(hero.counter_dmg, int(p["counter"]))
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "반격 %d" % hero.counter_dmg, "color": Color(1.0, 0.85, 0.35)})
	if int(p.get("heal", 0)) > 0:
		hero.hp = mini(hero.max_hp, hero.hp + int(p["heal"]))
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "+%d♥" % int(p["heal"]), "color": Color(0.42, 0.96, 0.56)})
	if int(p.get("stress_delta", 0)) < 0:
		_reduce_stress(absi(int(p["stress_delta"])), result)
	if int(p.get("atk_buff", 0)) > 0:
		hero.add_atk_buff(int(p["atk_buff"]), 2)
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "공 +%d" % int(p["atk_buff"]), "color": Color(1.0, 0.75, 0.35)})

	if int(p.get("power", 0)) > 0:
		var alive := grid.get_alive_units(GameTypes.Side.ENEMY)
		if not alive.is_empty():
			var focus: UnitState = alive[0]
			var center := focus.grid_pos
			var shape := int(p.get("aoe_shape", GameTypes.AoeShape.SINGLE))
			if shape == GameTypes.AoeShape.CROSS:
				center = Vector2i(1, 1)
			elif shape == GameTypes.AoeShape.COL:
				center = Vector2i(0, 1)
			var dmg := maxi(1, int(round(float(int(p["power"])) * power_mult)))
			var cells := GridSystem.get_aoe_cells(center, shape)
			var victims: Array = []
			for c in cells:
				var u := grid.get_unit_at(GameTypes.Side.ENEMY, c)
				if u != null and u not in victims:
					victims.append(u)
			for v in victims:
				_deal_damage(v, dmg, result, String(p.get("status_type", "")), int(p.get("status_amount", 0)), int(p.get("knockback", 0)), "")
			result["shake"] = maxf(float(result["shake"]), 11.0)

	if _has_relic("golden_mic"):
		_draw_cards(1)
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "🎤 +1드로우!", "color": Color(1.0, 0.90, 0.38)})

	result["log_lines"].append("★ [서포트 난입] %s — %s!" % [sup.short_name, sup.support_title])


func _deal_damage(target: UnitState, amount: int, result: Dictionary, st_type: String, st_amt: int, kb: int, special_tag: String) -> void:
	if not target.is_alive():
		return
	var total := amount
	if special_tag == "detonate_burn" and target.burn > 0:
		var bonus := target.burn * 2
		total += bonus
		result["popups"].append({"side": target.side, "pos": target.grid_pos, "text": "화상 기폭 +%d!" % bonus, "color": Color(1.0, 0.56, 0.16)})
	elif special_tag == "burn_chain" and target.burn > 0:
		total += 8
		result["popups"].append({"side": target.side, "pos": target.grid_pos, "text": "연쇄 폭발 +8!", "color": Color(1.0, 0.56, 0.16)})

	var rem := total
	if target.block > 0:
		var absorbed := mini(target.block, rem)
		target.block -= absorbed
		rem -= absorbed
	target.hp = maxi(0, target.hp - rem)

	var popup_text := "-%d" % total if rem == total else "-%d (방어)" % rem
	result["popups"].append({"side": target.side, "pos": target.grid_pos, "text": popup_text, "color": Color(1.0, 0.35, 0.32)})

	if target.is_alive() and st_amt > 0:
		if st_type == "burn":
			target.burn += st_amt
			result["popups"].append({"side": target.side, "pos": target.grid_pos, "text": "화상 +%d" % st_amt, "color": Color(1.0, 0.55, 0.2)})
		elif st_type == "bleed":
			target.bleed += st_amt
			result["popups"].append({"side": target.side, "pos": target.grid_pos, "text": "출혈 +%d" % st_amt, "color": Color(0.92, 0.2, 0.28)})

	if target.is_alive() and special_tag == "double_bleed" and target.bleed > 0:
		target.bleed *= 2
		result["popups"].append({"side": target.side, "pos": target.grid_pos, "text": "출혈 ×2 (%d)!" % target.bleed, "color": Color(0.95, 0.18, 0.30)})

	if target.is_alive() and kb > 0:
		var kb_res := grid.try_knockback(target, kb)
		var col_dmg := _collision_damage()
		if kb_res["moved"]:
			result["popups"].append({"side": target.side, "pos": target.grid_pos, "text": "넉백!", "color": Color(1.0, 0.85, 0.35)})
		if kb_res["collided"]:
			target.hp = maxi(0, target.hp - col_dmg)
			result["popups"].append({"side": target.side, "pos": target.grid_pos, "text": "충돌 -%d!" % col_dmg, "color": Color(1.0, 0.72, 0.18)})
			result["shake"] = maxf(float(result["shake"]), 11.0)
			if kb_res["collided_unit"] != null:
				var other: UnitState = kb_res["collided_unit"]
				other.hp = maxi(0, other.hp - col_dmg)
				result["popups"].append({"side": other.side, "pos": other.grid_pos, "text": "연쇄 충돌 -%d!" % col_dmg, "color": Color(1.0, 0.72, 0.18)})
				result["log_lines"].append("[충돌!] %s ↔ %s 각 %d 추가 피해!" % [target.short_name, other.short_name, col_dmg])
			else:
				result["log_lines"].append("[벽 충돌!] %s 그리드 끝 충돌 +%d 피해!" % [target.short_name, col_dmg])


func _add_stress(amount: int, result: Dictionary, label: String = "") -> void:
	if hero == null or not hero.is_alive() or amount <= 0:
		return
	hero.stress += amount
	var txt := label if label != "" else "스트레스 +%d" % amount
	result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": txt, "color": Color(0.84, 0.38, 0.98)})

	if hero.stress >= hero.max_stress:
		if hero.resolve_state == GameTypes.ResolveState.VIRTUOUS:
			hero.stress = 99
			return
		if hero.resolve_state == GameTypes.ResolveState.AFFLICTED:
			hero.hp = maxi(1, hero.hp - 12)
			hero.stress = 75
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "심장 멎음 -12!", "color": Color(1.0, 0.15, 0.25)})
			result["log_lines"].append("[위험!] %s 멘탈 재붕괴 HP -12!" % hero.short_name)
			return

		var virtue_chance := 0.55 if _has_relic("pirate_patch") else 0.28
		if grid.get_tile_type(GameTypes.Side.ALLY, hero.grid_pos) == GameTypes.TileType.SPOTLIGHT:
			virtue_chance += 0.12
		var is_virtue := rng.randf() < virtue_chance
		var added_names: Array = []

		if is_virtue:
			hero.resolve_state = GameTypes.ResolveState.VIRTUOUS
			hero.resolve_label = hero.member_data.virtue_name
			hero.stress = maxi(0, hero.stress - 40)
			var awake_card := ContentDB.create_awakening_card(hero.member_data)
			hand.append(awake_card)
			added_names.append(awake_card.title)
			result["log_lines"].append("★★★ [영웅의 기상] %s — %s! (%s 손패 추가)" % [hero.display_name, hero.resolve_label, awake_card.title])
		else:
			hero.resolve_state = GameTypes.ResolveState.AFFLICTED
			hero.resolve_label = hero.member_data.affliction_name
			hero.stress = 80
			for _i in range(2):
				var acc := ContentDB.create_accident_card(rng)
				discard_pile.append(acc)
				added_names.append(acc.title)
			result["log_lines"].append("✖ [붕괴] %s — %s! (사고 카드 2장 혼입)" % [hero.display_name, hero.resolve_label])

		result["resolves"].append({
			"unit": hero,
			"is_virtue": is_virtue,
			"title": hero.resolve_label,
			"quote": hero.member_data.virtue_quote if is_virtue else hero.member_data.affliction_quote,
			"added_cards": added_names,
		})


func _reduce_stress(amount: int, result: Dictionary) -> void:
	if hero == null or not hero.is_alive() or amount <= 0:
		return
	var actual := mini(hero.stress, amount)
	hero.stress -= actual
	if actual > 0:
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "스트레스 -%d" % actual, "color": Color(0.45, 0.96, 0.82)})


func end_player_turn() -> Dictionary:
	var report := {
		"end_popups": [],
		"end_resolves": [],
		"end_logs": [],
		"env_popups": [],
		"env_logs": [],
		"env_shake": 0.0,
		"enemy_actions": [],
		"dot_popups": [],
	}
	if battle_over:
		return report

	# 1. Check unplayed ACCIDENT_MUTE
	var mute_cnt := 0
	for c in hand:
		if c.special_tag == "accident_mute":
			mute_cnt += 1
	if mute_cnt > 0:
		var dummy := {"popups": report["end_popups"], "resolves": report["end_resolves"], "log_lines": report["end_logs"]}
		_add_stress(mute_cnt * 6, dummy, "뮤트 +%d" % (mute_cnt * 6))

	while not hand.is_empty():
		discard_pile.append(hand.pop_back())

	# 2. INTO THE BREACH ENVIRONMENT PHASE: Falling Overhead Stage Lights crash BEFORE enemies act!
	if not grid.falling_lights.is_empty():
		var env_dummy := {"popups": report["env_popups"], "resolves": report["end_resolves"], "log_lines": report["env_logs"], "shake": 0.0}
		for fl in grid.falling_lights:
			var side: int = int(fl["side"])
			var pos: Vector2i = fl["pos"]
			var dmg: int = int(fl["damage"])
			var victim := grid.get_unit_at(side, pos)
			if victim != null and victim.is_alive():
				if victim.side == GameTypes.Side.ALLY and victim.evade > 0:
					victim.evade -= 1
					report["env_popups"].append({"side": side, "pos": pos, "text": "💡 조명 회피!", "color": Color(0.45, 1.0, 0.85)})
					report["env_logs"].append("[환경 기믹] 천장 조명 낙하 — %s 회피!" % victim.short_name)
				else:
					_deal_damage(victim, dmg, env_dummy, "", 0, 0, "")
					report["env_popups"].append({"side": side, "pos": pos, "text": "💡 조명 낙하!", "color": Color(1.0, 0.84, 0.24)})
					report["env_logs"].append("💥 [환경 기믹] 천장 조명이 %s 위로 추락! (%d 피해!)" % [victim.short_name, dmg])
					report["env_shake"] = 14.0
			else:
				report["env_popups"].append({"side": side, "pos": pos, "text": "💡 쾅! (빈 칸)", "color": Color(0.85, 0.78, 0.50)})
				report["env_shake"] = maxf(float(report["env_shake"]), 7.0)
		grid.falling_lights.clear()

	# 3. Enemy actions (enemies crushed by Falling Stage Lights can no longer attack!)
	for e in grid.get_alive_units(GameTypes.Side.ENEMY):
		if _check_battle_end():
			break
		var enemy: UnitState = e
		enemy.block = 0
		var pat: Dictionary = enemy.current_intent
		if pat.is_empty():
			continue

		var act_res := {
			"cutin": {
				"actor_uid": enemy.uid,
				"actor_name": enemy.display_name,
				"actor_short": enemy.short_name,
				"skill_name": String(pat.get("name", "공격")),
				"line": String(pat.get("cutin_line", "")),
				"accent_color": enemy.get_accent_color(),
				"secondary_color": enemy.get_secondary_color(),
				"portrait_path": enemy.get_portrait_path(),
				"is_awakening": false,
				"is_accident": false,
				"side": GameTypes.Side.ENEMY,
			},
			"popups": [],
			"resolves": [],
			"log_lines": [],
			"shake": 6.0,
		}

		if int(pat["type"]) == GameTypes.EnemyIntentType.BUFF_BLOCK:
			var b := int(pat.get("block", 14))
			enemy.block += b
			act_res["popups"].append({"side": GameTypes.Side.ENEMY, "pos": enemy.grid_pos, "text": "+%d🛡" % b, "color": Color(0.5, 0.88, 1.0)})
			act_res["log_lines"].append("%s [%s] 방어 +%d" % [enemy.short_name, String(pat["name"]), b])
			act_res["shake"] = 0.0
		else:
			if hero.is_alive() and hero.grid_pos in enemy.intent_affected_cells:
				if hero.evade > 0:
					hero.evade -= 1
					act_res["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "회피!", "color": Color(0.45, 1.0, 0.85)})
					act_res["log_lines"].append("%s 완벽 회피!" % hero.short_name)
					act_res["shake"] = 0.0
				else:
					var dmg := int(pat.get("damage", 0))
					var st_amt := int(pat.get("stress", 0))
					var kb := int(pat.get("knockback", 0))
					if dmg > 0:
						_deal_damage(hero, dmg, act_res, "", 0, kb, "")
					if st_amt > 0 and hero.is_alive():
						_add_stress(st_amt, act_res)
					if hero.is_alive() and hero.counter_dmg > 0 and enemy.is_alive():
						_deal_damage(enemy, hero.counter_dmg, act_res, "", 0, 0, "")
						act_res["popups"].append({"side": GameTypes.Side.ALLY, "pos": hero.grid_pos, "text": "반격!", "color": Color(1.0, 0.85, 0.35)})
						act_res["log_lines"].append("[반격] %s → %s에게 %d 피해!" % [hero.short_name, enemy.short_name, hero.counter_dmg])
			else:
				act_res["popups"].append({"side": GameTypes.Side.ALLY, "pos": enemy.intent_target_cell, "text": "빈 칸! 회피!", "color": Color(0.45, 0.96, 0.72)})
				act_res["log_lines"].append("%s [%s] — 자리 이동으로 회피!" % [enemy.short_name, String(pat["name"])])
				act_res["shake"] = 0.0

		report["enemy_actions"].append(act_res)

	# 4. Enemy DoTs & hazard tiles
	for e in grid.get_alive_units(GameTypes.Side.ENEMY):
		var enemy: UnitState = e
		if enemy.burn > 0:
			var bd := enemy.burn
			enemy.hp = maxi(0, enemy.hp - bd)
			enemy.burn = maxi(0, enemy.burn - 2)
			report["dot_popups"].append({"side": GameTypes.Side.ENEMY, "pos": enemy.grid_pos, "text": "화상 -%d" % bd, "color": Color(1.0, 0.52, 0.18)})
		if enemy.is_alive() and enemy.bleed > 0:
			var bld := enemy.bleed
			enemy.hp = maxi(0, enemy.hp - bld)
			enemy.bleed = maxi(0, enemy.bleed - 2)
			report["dot_popups"].append({"side": GameTypes.Side.ENEMY, "pos": enemy.grid_pos, "text": "출혈 -%d" % bld, "color": Color(0.92, 0.2, 0.28)})
		if enemy.is_alive() and grid.get_tile_type(GameTypes.Side.ENEMY, enemy.grid_pos) == GameTypes.TileType.HAZARD:
			enemy.hp = maxi(0, enemy.hp - 6)
			report["dot_popups"].append({"side": GameTypes.Side.ENEMY, "pos": enemy.grid_pos, "text": "함정 -6", "color": Color(1.0, 0.4, 0.2)})

	if not _check_battle_end():
		begin_player_turn()

	return report


func _check_battle_end() -> bool:
	if grid.get_alive_units(GameTypes.Side.ENEMY).is_empty():
		battle_over = true
		battle_won = true
		sync_back_to_run()
		return true
	if hero == null or not hero.is_alive():
		battle_over = true
		battle_won = false
		sync_back_to_run()
		return true
	return false


func sync_back_to_run() -> void:
	if run_state == null or hero == null:
		return
	run_state.hp = hero.hp
	run_state.stress = hero.stress
	if battle_over:
		if battle_won:
			run_state.gold += gold_reward
			if node_type == GameTypes.MapNodeType.BOSS:
				run_state.run_cleared = true
		else:
			run_state.run_failed = true


func _draw_cards(count: int) -> void:
	for _i in range(count):
		if hand.size() >= 9:
			break
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				break
			while not discard_pile.is_empty():
				draw_pile.append(discard_pile.pop_back())
			_shuffle_array(draw_pile)
		hand.append(draw_pile.pop_back())


func _shuffle_array(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
