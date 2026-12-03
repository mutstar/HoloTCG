class_name BattleEngine
extends RefCounted

const COLLISION_DAMAGE := 6
const HAND_DRAW_COUNT := 5
const BASE_MAX_ENERGY := 3

var rng := RandomNumberGenerator.new()
var grid := GridSystem.new()

var current_wave: int = 1
var max_waves: int = 3
var wave_title: String = ""
var wave_subtitle: String = ""

var turn_number: int = 1
var max_energy: int = BASE_MAX_ENERGY
var energy: int = BASE_MAX_ENERGY
var free_steps_left: int = 1

var master_deck: Array = []    # Array[CardData]
var draw_pile: Array = []      # Array[CardData]
var hand: Array = []           # Array[CardData]
var discard_pile: Array = []   # Array[CardData]
var exhaust_pile: Array = []   # Array[CardData]

var battle_over: bool = false
var battle_won: bool = false
var run_won: bool = false


func _init() -> void:
	rng.randomize()


func start_new_run() -> void:
	current_wave = 1
	run_won = false
	master_deck = ContentDB.create_starting_deck()
	grid.allies.clear()
	for m in ContentDB.create_gen3_party():
		grid.allies.append(UnitState.from_member(m))
	start_wave(current_wave)


func start_wave(wave_num: int) -> void:
	current_wave = wave_num
	battle_over = false
	battle_won = false
	turn_number = 0

	var enc: Dictionary = ContentDB.create_wave_encounter(wave_num)
	wave_title = String(enc["title"])
	wave_subtitle = String(enc["subtitle"])
	grid.reset_tiles(enc["ally_tiles"], enc["enemy_tiles"])

	# Reset ally positions & transient combat states while carrying over HP/stress
	for a in grid.allies:
		var ally: UnitState = a
		if ally.is_alive():
			ally.grid_pos = ally.member_data.start_pos
			ally.block = 0
			ally.evade = 0
			ally.burn = 0
			ally.bleed = 0
			ally.atk_buff = 0
			ally.atk_buff_turns = 0
			ally.next_atk_mult = 1.0
			ally.counter_dmg = 0
			ally.guarding_behind = false
			ally.actions_this_turn = 0
			# Keep resolve_state across battle or reset on new wave: reset so players can experience Resolve per wave
			ally.resolve_state = GameTypes.ResolveState.NORMAL
			ally.resolve_label = ""

	# Spawn enemies
	grid.enemies.clear()
	var enemy_list: Array = enc["enemies"]
	for i in range(enemy_list.size()):
		var item: Dictionary = enemy_list[i]
		grid.enemies.append(UnitState.from_enemy(item["data"], i, item["pos"]))

	# Build fresh draw pile from master_deck
	draw_pile.clear()
	hand.clear()
	discard_pile.clear()
	exhaust_pile.clear()
	for c in master_deck:
		draw_pile.append(c.duplicate_card())
	_shuffle_array(draw_pile)

	begin_player_turn()


func heal_between_waves() -> void:
	for a in grid.allies:
		var ally: UnitState = a
		if ally.is_alive():
			ally.hp = mini(ally.max_hp, ally.hp + 16)
			ally.stress = maxi(0, ally.stress - 18)


func begin_player_turn() -> void:
	turn_number += 1
	energy = max_energy
	free_steps_left = 1
	for a in grid.allies:
		if a.is_alive():
			a.start_turn_reset()
	_draw_cards(HAND_DRAW_COUNT)
	_plan_enemy_intents()


func _plan_enemy_intents() -> void:
	var alive_allies := grid.get_alive_units(GameTypes.Side.ALLY)
	if alive_allies.is_empty():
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

		# Pick an alive ally cell to threaten (weighted toward frontline for melee attacks)
		var picked: UnitState = alive_allies[rng.randi_range(0, alive_allies.size() - 1)]
		if int(pat["aoe_shape"]) == GameTypes.AoeShape.SINGLE and int(pat["type"]) == GameTypes.EnemyIntentType.ATTACK:
			# Prefer frontmost ally in a random occupied row
			var frontmost: UnitState = picked
			for a in alive_allies:
				if a.grid_pos.x < frontmost.grid_pos.x:
					frontmost = a
			if rng.randf() < 0.65:
				picked = frontmost

		enemy.intent_target_cell = picked.grid_pos
		enemy.intent_affected_cells = GridSystem.get_aoe_cells(picked.grid_pos, int(pat["aoe_shape"]))


func get_telegraphed_ally_cells() -> Dictionary:
	# Returns Vector2i -> Array[UnitState] (which enemies threaten this ally cell)
	var map: Dictionary = {}
	for e in grid.get_alive_units(GameTypes.Side.ENEMY):
		for cell in e.intent_affected_cells:
			if not map.has(cell):
				map[cell] = []
			map[cell].append(e)
	return map


func can_free_step(actor: UnitState, dest: Vector2i) -> bool:
	if battle_over or free_steps_left <= 0:
		return false
	if actor == null or not actor.is_alive() or actor.side != GameTypes.Side.ALLY:
		return false
	if not GridSystem.is_valid_cell(dest) or dest == actor.grid_pos:
		return false
	var dist := absi(dest.x - actor.grid_pos.x) + absi(dest.y - actor.grid_pos.y)
	return dist == 1


func execute_free_step(actor: UnitState, dest: Vector2i) -> Dictionary:
	var result := {"ok": false, "popups": [], "log": ""}
	if not can_free_step(actor, dest):
		return result
	var mv := grid.move_or_swap(actor, dest)
	if not mv["moved"]:
		return result
	free_steps_left -= 1
	result["ok"] = true
	if mv["swapped_with"] != null:
		var other: UnitState = mv["swapped_with"]
		result["log"] = "[무료 스텝] %s ↔ %s 자리 교대!" % [actor.short_name, other.short_name]
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "스왑!", "color": Color(0.5, 0.9, 1.0)})
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": other.grid_pos, "text": "스왑!", "color": Color(0.5, 0.9, 1.0)})
	else:
		result["log"] = "[무료 스텝] %s 이동 (%d열 %d행)" % [actor.short_name, dest.x + 1, dest.y + 1]
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "스텝!", "color": Color(0.5, 0.9, 1.0)})
	return result


func preview_card_for_member(card: CardData, actor: UnitState) -> Dictionary:
	var info := {
		"can_play": true,
		"reason": "",
		"skill_name": card.title,
		"summary": card.description,
		"cutin_line": "",
		"target_mode": GameTypes.TargetMode.NONE,
		"aoe_shape": GameTypes.AoeShape.SINGLE,
		"overwork_stress": 0,
		"spotlight_active": false,
		"virtue_boost": false,
		"is_owner_bonus": false,
	}

	if battle_over:
		info["can_play"] = false
		info["reason"] = "전투 종료"
		return info
	if actor == null or not actor.is_alive():
		info["can_play"] = false
		info["reason"] = "생존 멤버가 아님"
		return info
	if card.cost > energy:
		info["can_play"] = false
		info["reason"] = "에너지 부족 (필요: %d)" % card.cost
		return info

	var m: MemberData = actor.member_data
	var is_spotlight := grid.get_tile_type(GameTypes.Side.ALLY, actor.grid_pos) == GameTypes.TileType.SPOTLIGHT
	var is_virtuous := actor.resolve_state == GameTypes.ResolveState.VIRTUOUS
	info["spotlight_active"] = is_spotlight
	info["virtue_boost"] = is_virtuous

	# Determine overwork stress (movement/relief/awakening/accidents exempt)
	var causes_overwork := true
	if card.action_type in [
		GameTypes.CardActionType.SWITCH,
		GameTypes.CardActionType.ZONE_SPOTLIGHT_SWAP,
		GameTypes.CardActionType.ZONE_COOLDOWN,
		GameTypes.CardActionType.ZONE_TACTICAL_DRAW,
		GameTypes.CardActionType.AWAKENING,
		GameTypes.CardActionType.ACCIDENT_MUTE,
		GameTypes.CardActionType.ACCIDENT_PONKOTSU,
		GameTypes.CardActionType.ACCIDENT_PANIC,
	]:
		causes_overwork = false
	if causes_overwork:
		info["overwork_stress"] = actor.get_overwork_stress_for_next_action()

	match card.action_type:
		GameTypes.CardActionType.BASIC_ATTACK:
			var sk: Dictionary = m.skills["basic"]
			info["skill_name"] = "%s — %s" % [m.short_name, String(sk["name"])]
			info["summary"] = String(sk["desc"])
			info["cutin_line"] = String(sk.get("cutin_line", ""))
			info["target_mode"] = int(sk["target_mode"])
			info["aoe_shape"] = int(sk["aoe_shape"])

		GameTypes.CardActionType.DEFEND:
			var sk: Dictionary = m.skills["defend"]
			info["skill_name"] = "%s — %s" % [m.short_name, String(sk["name"])]
			info["summary"] = String(sk["desc"])
			info["cutin_line"] = String(sk.get("cutin_line", ""))
			info["target_mode"] = int(sk["target_mode"])
			info["aoe_shape"] = int(sk["aoe_shape"])

		GameTypes.CardActionType.SPECIAL:
			var sk: Dictionary = m.skills["special"]
			info["skill_name"] = "%s — %s" % [m.short_name, String(sk["name"])]
			info["summary"] = String(sk["desc"])
			info["cutin_line"] = String(sk.get("cutin_line", ""))
			info["target_mode"] = int(sk["target_mode"])
			info["aoe_shape"] = int(sk["aoe_shape"])

		GameTypes.CardActionType.SWITCH:
			info["skill_name"] = "%s — 전술 스위치" % m.short_name
			info["summary"] = "아군 3×3의 원하는 칸으로 이동/자리 교대 + 방어도 +4 (과로 없음)"
			info["cutin_line"] = "포지션 체인지!"
			info["target_mode"] = GameTypes.TargetMode.ALLY_CELL
			info["aoe_shape"] = GameTypes.AoeShape.SINGLE

		GameTypes.CardActionType.ZONE_ENCORE_SWITCH:
			var sk: Dictionary = m.skills["special"]
			info["skill_name"] = "%s — 앙코르: %s" % [m.short_name, String(sk["name"])]
			info["summary"] = "[특수행동] %s + 발동 후 뒤 칸과 자동 스위치!" % String(sk["desc"])
			info["cutin_line"] = "앙코르 스위치!! " + String(sk.get("cutin_line", ""))
			info["target_mode"] = int(sk["target_mode"])
			info["aoe_shape"] = int(sk["aoe_shape"])

		GameTypes.CardActionType.ZONE_DUET_CALL:
			var sk: Dictionary = m.skills["basic"]
			var partners := grid.get_adjacent_allies_vertical(actor)
			info["skill_name"] = "%s — 듀엣 콜 (%d명 연계)" % [m.short_name, 1 + partners.size()]
			info["summary"] = "%s + 위/아래 인접 아군(%d명) 동시 평타! (과로 미적용)" % [String(sk["name"]), partners.size()]
			info["cutin_line"] = "3기생 듀엣 콜라보!!"
			info["target_mode"] = GameTypes.TargetMode.ENEMY_CELL
			info["aoe_shape"] = int(sk["aoe_shape"])
			info["overwork_stress"] = 0

		GameTypes.CardActionType.ZONE_OVERDRIVE:
			info["skill_name"] = "%s — 스포트라이트 폭주" % m.short_name
			info["summary"] = "스트레스 +15, 에너지 +1, 이번 턴 다음 공격 위력 2배!"
			info["cutin_line"] = "조명 최대로!! 폭주 간다!"
			info["target_mode"] = GameTypes.TargetMode.NONE

		GameTypes.CardActionType.ZONE_STAGE_RUSH:
			var sk: Dictionary = m.skills["basic"]
			info["skill_name"] = "%s — 무대 난입: %s" % [m.short_name, String(sk["name"])]
			info["summary"] = "전열(1열)로 돌진 스왑 후 [%s] 발동 + 추가 1칸 넉백!" % String(sk["name"])
			info["cutin_line"] = "센터로 난입한다!!"
			info["target_mode"] = GameTypes.TargetMode.ENEMY_CELL
			info["aoe_shape"] = int(sk["aoe_shape"])

		GameTypes.CardActionType.ZONE_COOLDOWN:
			info["skill_name"] = "%s — 쿨다운 브레이크" % m.short_name
			info["summary"] = "스트레스 -25, 방어도 +6, 카드 1장 드로우 (과로 없음)"
			info["cutin_line"] = "물 한 모금 마시고 가자~"
			info["target_mode"] = GameTypes.TargetMode.NONE

		GameTypes.CardActionType.ZONE_DOUBLE_CAST:
			var sk: Dictionary = m.skills["basic"]
			info["skill_name"] = "%s — 앙코르 더블: %s" % [m.short_name, String(sk["name"])]
			info["summary"] = "[%s]를 2회 연속 발동!" % String(sk["name"])
			info["cutin_line"] = "한 번 더!! 앙코르 연격!"
			info["target_mode"] = GameTypes.TargetMode.ENEMY_CELL
			info["aoe_shape"] = int(sk["aoe_shape"])

		GameTypes.CardActionType.ZONE_SPOTLIGHT_SWAP:
			info["skill_name"] = "%s — 센터 바통터치" % m.short_name
			info["summary"] = "다른 아군과 자리 교대 → 둘 다 방어도 +6 & 공격력 +3!"
			info["cutin_line"] = "바통 터치! 부탁할게!"
			info["target_mode"] = GameTypes.TargetMode.ALLY_UNIT
			info["aoe_shape"] = GameTypes.AoeShape.SINGLE

		GameTypes.CardActionType.ZONE_TACTICAL_DRAW:
			info["skill_name"] = "%s — 라이브 리허설" % m.short_name
			info["summary"] = "카드 2장 드로우 + %s 스트레스 -8 (과로 없음)" % m.short_name
			info["cutin_line"] = "리허설 완벽 체크!"
			info["target_mode"] = GameTypes.TargetMode.NONE

		GameTypes.CardActionType.SIG_NOEL_CHARGE:
			var owner_match := (m.id == "noel")
			info["is_owner_bonus"] = owner_match
			info["skill_name"] = "%s — 백은의 돌격%s" % [m.short_name, " ★고유" if owner_match else ""]
			info["summary"] = "가로 1줄 14 피해 + 전원 넉백 + 방어 +10" if owner_match else "단일 10 피해 + 1칸 넉백 (노엘 사용 시 강화)"
			info["cutin_line"] = "백은기사단, 돌격 앞으로!!" if owner_match else "밀어붙여!"
			info["target_mode"] = GameTypes.TargetMode.ENEMY_CELL
			info["aoe_shape"] = GameTypes.AoeShape.ROW if owner_match else GameTypes.AoeShape.SINGLE

		GameTypes.CardActionType.SIG_MARINE_TREASURE:
			var owner_match := (m.id == "marine")
			info["is_owner_bonus"] = owner_match
			info["skill_name"] = "%s — 선장의 보물지도%s" % [m.short_name, " ★고유" if owner_match else ""]
			info["summary"] = "2드로우 + 에너지 +1 + 다음 공격 2배!" if owner_match else "1드로우 + 방어도 +6 (마린 사용 시 강화)"
			info["cutin_line"] = "보물 발견!! Ahoy!" if owner_match else "전술 확인!"
			info["target_mode"] = GameTypes.TargetMode.NONE

		GameTypes.CardActionType.SIG_PEKORA_ROCKET:
			var owner_match := (m.id == "pekora")
			info["is_owner_bonus"] = owner_match
			info["skill_name"] = "%s — 초대형 당근 로켓%s" % [m.short_name, " ★고유" if owner_match else ""]
			info["summary"] = "십자(+) 20 피해 + 화상 6 + 넉백!" if owner_match else "단일 15 피해 (페코라 사용 시 십자 폭발)"
			info["cutin_line"] = "초대형 당근 로켓, 발사 페코!!" if owner_match else "로켓 발사!"
			info["target_mode"] = GameTypes.TargetMode.ENEMY_CELL
			info["aoe_shape"] = GameTypes.AoeShape.CROSS if owner_match else GameTypes.AoeShape.SINGLE

		GameTypes.CardActionType.SIG_FLARE_SONG:
			var owner_match := (m.id == "flare")
			info["is_owner_bonus"] = owner_match
			info["skill_name"] = "%s — 3기생의 유대%s" % [m.short_name, " ★고유" if owner_match else ""]
			info["summary"] = "파티 전체 HP +10, 스트레스 -18, 공 +3!" if owner_match else "자신 스트레스 -15 & 방어 +8 (후레아 사용 시 파티 전체)"
			info["cutin_line"] = "3기생은 하나야! 힘내자!" if owner_match else "같이 힘내자!"
			info["target_mode"] = GameTypes.TargetMode.NONE

		GameTypes.CardActionType.AWAKENING:
			if card.owner_id != "" and m.id != card.owner_id:
				info["can_play"] = false
				info["reason"] = "각성 소유자 전용 카드"
				return info
			var sk: Dictionary = m.skills["awakening"]
			info["skill_name"] = "★ %s — %s" % [m.short_name, String(sk["name"])]
			info["summary"] = String(sk["desc"])
			info["cutin_line"] = String(sk.get("cutin_line", ""))
			info["target_mode"] = int(sk["target_mode"])
			info["aoe_shape"] = int(sk["aoe_shape"])
			info["is_owner_bonus"] = true

		GameTypes.CardActionType.ACCIDENT_MUTE:
			info["skill_name"] = "%s — 마이크 뮤트 해제" % m.short_name
			info["summary"] = "1코스트로 사고 카드 제거(소멸)"
			info["cutin_line"] = "아! 마이크 꺼져 있었어?!"
			info["target_mode"] = GameTypes.TargetMode.NONE

		GameTypes.CardActionType.ACCIDENT_PONKOTSU:
			info["skill_name"] = "%s — 폰코츠 실수" % m.short_name
			info["summary"] = "무작위 칸 이동 + 스트레스 +10 + 1드로우 (소멸)"
			info["cutin_line"] = "앗, 발 헛디뎠다!!"
			info["target_mode"] = GameTypes.TargetMode.NONE

		GameTypes.CardActionType.ACCIDENT_PANIC:
			info["skill_name"] = "%s — 방송 사고 수습" % m.short_name
			info["summary"] = "파티 전체 방어도 +5, 본인 스트레스 +12 (소멸)"
			info["cutin_line"] = "자, 잠깐만! 진정해!"
			info["target_mode"] = GameTypes.TargetMode.NONE

	return info


func play_card(hand_idx: int, actor: UnitState, target_cell: Vector2i = Vector2i.ZERO) -> Dictionary:
	var result := {
		"ok": false,
		"cutin": {},
		"popups": [],
		"resolves": [],
		"log_lines": [],
		"shake": 0.0,
	}
	if hand_idx < 0 or hand_idx >= hand.size():
		return result
	var card: CardData = hand[hand_idx]
	var preview := preview_card_for_member(card, actor)
	if not preview["can_play"]:
		return result

	# Pay cost & remove from hand
	energy -= card.cost
	hand.remove_at(hand_idx)
	if card.exhaust:
		exhaust_pile.append(card)
	else:
		discard_pile.append(card)

	var m: MemberData = actor.member_data
	var overwork_stress: int = int(preview["overwork_stress"])
	var is_spotlight: bool = bool(preview["spotlight_active"])
	var is_virtuous: bool = bool(preview["virtue_boost"])
	var power_mult: float = 1.0
	if is_spotlight:
		power_mult *= 1.30
	if is_virtuous and card.category == GameTypes.CardCategory.COMMON:
		power_mult *= 1.35

	result["ok"] = true
	result["cutin"] = {
		"actor_uid": actor.uid,
		"actor_name": actor.display_name,
		"actor_short": actor.short_name,
		"skill_name": String(preview["skill_name"]),
		"line": String(preview["cutin_line"]),
		"accent_color": actor.get_accent_color(),
		"secondary_color": actor.get_secondary_color(),
		"portrait_path": actor.get_portrait_path(),
		"is_awakening": card.category == GameTypes.CardCategory.AWAKENING,
		"is_accident": card.category == GameTypes.CardCategory.ACCIDENT,
		"side": GameTypes.Side.ALLY,
	}

	# Apply overwork & spotlight stress
	if overwork_stress > 0:
		_add_stress(actor, overwork_stress, result, "과로 +%d" % overwork_stress)
		result["log_lines"].append("[과로] %s 연속 행동으로 스트레스 +%d!" % [actor.short_name, overwork_stress])

	if card.action_type not in [
		GameTypes.CardActionType.SWITCH,
		GameTypes.CardActionType.ZONE_COOLDOWN,
		GameTypes.CardActionType.ZONE_TACTICAL_DRAW,
		GameTypes.CardActionType.ACCIDENT_MUTE,
	]:
		actor.actions_this_turn += 1
		if is_spotlight:
			_add_stress(actor, 5, result, "조명 +5")

	# Resolve action
	match card.action_type:
		GameTypes.CardActionType.BASIC_ATTACK:
			_execute_member_skill(actor, m.skills["basic"], target_cell, power_mult, result)

		GameTypes.CardActionType.DEFEND:
			_execute_member_skill(actor, m.skills["defend"], target_cell, power_mult, result)

		GameTypes.CardActionType.SPECIAL:
			_execute_member_skill(actor, m.skills["special"], target_cell, power_mult, result)

		GameTypes.CardActionType.SWITCH:
			var mv := grid.move_or_swap(actor, target_cell)
			actor.block += 4
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "스위치! +4🛡", "color": Color(0.45, 0.88, 1.0)})
			if mv["swapped_with"] != null:
				var other: UnitState = mv["swapped_with"]
				result["popups"].append({"side": GameTypes.Side.ALLY, "pos": other.grid_pos, "text": "교대!", "color": Color(0.45, 0.88, 1.0)})
				result["log_lines"].append("%s ↔ %s 전술 스위치 (+4 방어)" % [actor.short_name, other.short_name])
			else:
				result["log_lines"].append("%s 위치 이동 (+4 방어)" % actor.short_name)

		GameTypes.CardActionType.ZONE_ENCORE_SWITCH:
			_execute_member_skill(actor, m.skills["special"], target_cell, power_mult, result)
			var back_pos := Vector2i((actor.grid_pos.x + 1) % 3, actor.grid_pos.y)
			grid.move_or_swap(actor, back_pos)
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "앙코르 스위치!", "color": Color(0.95, 0.45, 0.9)})

		GameTypes.CardActionType.ZONE_DUET_CALL:
			var partners := grid.get_adjacent_allies_vertical(actor)
			_execute_member_skill(actor, m.skills["basic"], target_cell, power_mult, result)
			for p in partners:
				var partner: UnitState = p
				var p_mult := 1.30 if grid.get_tile_type(GameTypes.Side.ALLY, partner.grid_pos) == GameTypes.TileType.SPOTLIGHT else 1.0
				_execute_member_skill(partner, partner.member_data.skills["basic"], target_cell, p_mult, result)
				result["log_lines"].append("[듀엣 연계] %s 합동 공격!" % partner.short_name)

		GameTypes.CardActionType.ZONE_OVERDRIVE:
			_add_stress(actor, 15, result, "폭주 +15")
			energy += 1
			actor.next_atk_mult = maxf(actor.next_atk_mult, 2.0)
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "다음 공격 ×2!", "color": Color(1.0, 0.45, 0.85)})
			result["log_lines"].append("%s 스포트라이트 폭주! 에너지 +1, 다음 공격 2배" % actor.short_name)

		GameTypes.CardActionType.ZONE_STAGE_RUSH:
			var front := Vector2i(0, actor.grid_pos.y)
			grid.move_or_swap(actor, front)
			var sk: Dictionary = m.skills["basic"].duplicate(true)
			sk["knockback"] = int(sk.get("knockback", 0)) + 1
			_execute_member_skill(actor, sk, target_cell, power_mult, result)
			result["log_lines"].append("%s 전열 난입 돌격!" % actor.short_name)

		GameTypes.CardActionType.ZONE_COOLDOWN:
			_reduce_stress(actor, 25, result)
			actor.block += 6
			_draw_cards(1)
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "+6🛡 · 1드로우", "color": Color(0.45, 0.92, 0.72)})
			result["log_lines"].append("%s 쿨다운 브레이크 (스트레스 -25, +6 방어, 1드로우)" % actor.short_name)

		GameTypes.CardActionType.ZONE_DOUBLE_CAST:
			_execute_member_skill(actor, m.skills["basic"], target_cell, power_mult, result)
			if not _check_victory_state():
				_execute_member_skill(actor, m.skills["basic"], target_cell, power_mult, result)
			result["log_lines"].append("%s 앙코르 더블 2연격!" % actor.short_name)

		GameTypes.CardActionType.ZONE_SPOTLIGHT_SWAP:
			var mv := grid.move_or_swap(actor, target_cell)
			actor.block += 6
			actor.add_atk_buff(3, 1)
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "+6🛡 공+3", "color": Color(1.0, 0.78, 0.35)})
			if mv["swapped_with"] != null:
				var other: UnitState = mv["swapped_with"]
				other.block += 6
				other.add_atk_buff(3, 1)
				result["popups"].append({"side": GameTypes.Side.ALLY, "pos": other.grid_pos, "text": "+6🛡 공+3", "color": Color(1.0, 0.78, 0.35)})
				result["log_lines"].append("%s ↔ %s 바통터치 (양측 방어 +6, 공 +3)" % [actor.short_name, other.short_name])

		GameTypes.CardActionType.ZONE_TACTICAL_DRAW:
			_draw_cards(2)
			_reduce_stress(actor, 8, result)
			result["log_lines"].append("%s 라이브 리허설 (2드로우, 스트레스 -8)" % actor.short_name)

		GameTypes.CardActionType.SIG_NOEL_CHARGE:
			var owner_match := (m.id == "noel")
			var sk := {
				"name": "백은의 돌격",
				"aoe_shape": GameTypes.AoeShape.ROW if owner_match else GameTypes.AoeShape.SINGLE,
				"power": 14 if owner_match else 10,
				"knockback": 1,
				"block": 10 if owner_match else 0,
			}
			_execute_member_skill(actor, sk, target_cell, power_mult, result)

		GameTypes.CardActionType.SIG_MARINE_TREASURE:
			if m.id == "marine":
				_draw_cards(2)
				energy += 1
				actor.next_atk_mult = maxf(actor.next_atk_mult, 2.0)
				result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "2드로우 · E+1 · ×2!", "color": Color(1.0, 0.85, 0.3)})
				result["log_lines"].append("마린 선장의 보물지도 발동! (2드로우, 에너지 +1, 다음 공격 2배)")
			else:
				_draw_cards(1)
				actor.block += 6
				result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "1드로우 · +6🛡", "color": Color(0.6, 0.85, 1.0)})

		GameTypes.CardActionType.SIG_PEKORA_ROCKET:
			var owner_match := (m.id == "pekora")
			var sk := {
				"name": "초대형 당근 로켓",
				"aoe_shape": GameTypes.AoeShape.CROSS if owner_match else GameTypes.AoeShape.SINGLE,
				"power": 20 if owner_match else 15,
				"status_type": "burn" if owner_match else "",
				"status_amount": 6 if owner_match else 0,
				"knockback": 1 if owner_match else 0,
			}
			_execute_member_skill(actor, sk, target_cell, power_mult, result)

		GameTypes.CardActionType.SIG_FLARE_SONG:
			if m.id == "flare":
				for a in grid.get_alive_units(GameTypes.Side.ALLY):
					var ally: UnitState = a
					var heal_amt := int(round(10.0 * power_mult))
					ally.hp = mini(ally.max_hp, ally.hp + heal_amt)
					_reduce_stress(ally, 18, result)
					ally.add_atk_buff(3, 2)
					result["popups"].append({"side": GameTypes.Side.ALLY, "pos": ally.grid_pos, "text": "+%d♥ 공+3" % heal_amt, "color": Color(0.45, 0.96, 0.58)})
				result["log_lines"].append("후레아 [3기생의 유대] 파티 전체 회복 & 멘탈 케어 & 공+3!")
			else:
				_reduce_stress(actor, 15, result)
				actor.block += 8
				result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "+8🛡 스트레스-15", "color": Color(0.45, 0.96, 0.58)})

		GameTypes.CardActionType.AWAKENING:
			_execute_member_skill(actor, m.skills["awakening"], target_cell, power_mult, result)
			result["shake"] = 14.0

		GameTypes.CardActionType.ACCIDENT_MUTE:
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "뮤트 해제!", "color": Color(0.8, 0.8, 0.8)})
			result["log_lines"].append("%s 마이크 뮤트 해제 (소멸)" % actor.short_name)

		GameTypes.CardActionType.ACCIDENT_PONKOTSU:
			var empties := grid.get_adjacent_empty_cells(GameTypes.Side.ALLY, actor.grid_pos)
			if not empties.is_empty():
				grid.move_or_swap(actor, empties[rng.randi_range(0, empties.size() - 1)])
			_add_stress(actor, 10, result, "실수 +10")
			_draw_cards(1)
			result["log_lines"].append("%s 폰코츠 실수! 자리 이탈 & 스트레스 +10 & 1드로우" % actor.short_name)

		GameTypes.CardActionType.ACCIDENT_PANIC:
			for a in grid.get_alive_units(GameTypes.Side.ALLY):
				a.block += 5
				result["popups"].append({"side": GameTypes.Side.ALLY, "pos": a.grid_pos, "text": "+5🛡", "color": Color(0.5, 0.85, 1.0)})
			_add_stress(actor, 12, result, "사고 +12")
			result["log_lines"].append("%s 방송 사고 수습 (전체 방어 +5, 본인 스트레스 +12)" % actor.short_name)

	_check_victory_state()
	return result


func _execute_member_skill(actor: UnitState, sk: Dictionary, target_cell: Vector2i, power_mult: float, result: Dictionary) -> void:
	var sk_name := String(sk.get("name", "액션"))
	var aoe_shape := int(sk.get("aoe_shape", GameTypes.AoeShape.SINGLE))

	# Damage / attack effects
	if int(sk.get("power", 0)) > 0:
		var base_dmg := float(int(sk["power"]) + actor.atk_buff) * power_mult * actor.next_atk_mult
		actor.next_atk_mult = 1.0
		var final_dmg := maxi(1, int(round(base_dmg)))
		result["shake"] = maxf(float(result["shake"]), 8.0)

		var hit_cells: Array = []
		if aoe_shape == GameTypes.AoeShape.RANDOM_5:
			var alive_enemies := grid.get_alive_units(GameTypes.Side.ENEMY)
			var hits := int(sk.get("random_hits", 5))
			for _h in range(hits):
				alive_enemies = grid.get_alive_units(GameTypes.Side.ENEMY)
				if alive_enemies.is_empty():
					break
				var rand_e: UnitState = alive_enemies[rng.randi_range(0, alive_enemies.size() - 1)]
				_deal_damage(rand_e, final_dmg, result, sk)
		else:
			hit_cells = GridSystem.get_aoe_cells(target_cell, aoe_shape)
			var hit_count := 0
			# Collect targets first so knockback doesn't cause double-hits inside same AoE
			var victims: Array = []
			for c in hit_cells:
				var u := grid.get_unit_at(GameTypes.Side.ENEMY, c)
				if u != null and u not in victims:
					victims.append(u)
			for v in victims:
				_deal_damage(v, final_dmg, result, sk)
				hit_count += 1
			if hit_count == 0:
				result["popups"].append({"side": GameTypes.Side.ENEMY, "pos": target_cell, "text": "빗나감!", "color": Color(0.7, 0.7, 0.7)})
		result["log_lines"].append("%s [%s] 발동! (위력 %d)" % [actor.short_name, sk_name, final_dmg])

	# Self block
	if int(sk.get("block", 0)) > 0:
		var b_amt := int(round(float(int(sk["block"])) * power_mult))
		var target_mode := int(sk.get("target_mode", GameTypes.TargetMode.NONE))
		if target_mode == GameTypes.TargetMode.ALLY_UNIT:
			var ally_t := grid.get_unit_at(GameTypes.Side.ALLY, target_cell)
			if ally_t == null:
				ally_t = actor
			ally_t.block += b_amt
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": ally_t.grid_pos, "text": "+%d🛡" % b_amt, "color": Color(0.45, 0.85, 1.0)})
			if int(sk.get("stress_delta", 0)) < 0:
				_reduce_stress(ally_t, absi(int(sk["stress_delta"])), result)
			result["log_lines"].append("%s [%s] → %s (+%d 방어)" % [actor.short_name, sk_name, ally_t.short_name, b_amt])
		else:
			actor.block += b_amt
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "+%d🛡" % b_amt, "color": Color(0.45, 0.85, 1.0)})
			result["log_lines"].append("%s [%s] (+%d 방어)" % [actor.short_name, sk_name, b_amt])

	# Self or AoE heal
	if int(sk.get("heal", 0)) > 0:
		var h_amt := int(round(float(int(sk["heal"])) * power_mult))
		var target_mode := int(sk.get("target_mode", GameTypes.TargetMode.NONE))
		if target_mode == GameTypes.TargetMode.ALLY_CELL:
			var cells := GridSystem.get_aoe_cells(target_cell, aoe_shape)
			for c in cells:
				var ally := grid.get_unit_at(GameTypes.Side.ALLY, c)
				if ally != null:
					ally.hp = mini(ally.max_hp, ally.hp + h_amt)
					ally.burn = 0
					result["popups"].append({"side": GameTypes.Side.ALLY, "pos": ally.grid_pos, "text": "+%d♥" % h_amt, "color": Color(0.42, 0.96, 0.56)})
					if int(sk.get("stress_delta", 0)) < 0:
						_reduce_stress(ally, absi(int(sk["stress_delta"])), result)
			result["log_lines"].append("%s [%s] 아군 십자 회복 (+%d HP, 스트레스 해소)" % [actor.short_name, sk_name, h_amt])
		else:
			actor.hp = mini(actor.max_hp, actor.hp + h_amt)
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "+%d♥" % h_amt, "color": Color(0.42, 0.96, 0.56)})

	# Guard behind (Noel)
	if bool(sk.get("guard_behind", false)):
		actor.guarding_behind = true
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "후열 보호!", "color": Color(0.75, 0.9, 1.0)})

	# Counter stance
	if int(sk.get("counter", 0)) > 0:
		actor.counter_dmg = maxi(actor.counter_dmg, int(sk["counter"]))
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "반격 %d!" % actor.counter_dmg, "color": Color(1.0, 0.82, 0.35)})

	# Evade
	if int(sk.get("evade", 0)) > 0:
		actor.evade += int(sk["evade"])
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "회피 +%d" % int(sk["evade"]), "color": Color(0.55, 1.0, 0.85)})

	# Next attack multiplier
	if float(sk.get("next_atk_mult", 1.0)) > 1.0:
		actor.next_atk_mult = maxf(actor.next_atk_mult, float(sk["next_atk_mult"]))
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "다음 공격 강화!", "color": Color(1.0, 0.65, 0.35)})

	# Random hop (Pekora decoy)
	if bool(sk.get("random_hop", false)):
		var empties := grid.get_adjacent_empty_cells(GameTypes.Side.ALLY, actor.grid_pos)
		if not empties.is_empty():
			grid.move_or_swap(actor, empties[rng.randi_range(0, empties.size() - 1)])
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": actor.grid_pos, "text": "대타 점프!", "color": Color(0.45, 0.88, 1.0)})

	# Team buffs & awakening effects
	if int(sk.get("team_atk_buff", 0)) > 0:
		var buff := int(sk["team_atk_buff"])
		for a in grid.get_alive_units(GameTypes.Side.ALLY):
			a.add_atk_buff(buff, 2)
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": a.grid_pos, "text": "공 +%d" % buff, "color": Color(1.0, 0.72, 0.35)})

	if int(sk.get("team_block", 0)) > 0:
		var tb := int(sk["team_block"])
		for a in grid.get_alive_units(GameTypes.Side.ALLY):
			a.block += tb
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": a.grid_pos, "text": "+%d🛡" % tb, "color": Color(0.5, 0.88, 1.0)})

	if int(sk.get("team_heal", 0)) > 0:
		var th := int(sk["team_heal"])
		for a in grid.get_alive_units(GameTypes.Side.ALLY):
			a.hp = mini(a.max_hp, a.hp + th)
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": a.grid_pos, "text": "+%d♥" % th, "color": Color(0.42, 0.96, 0.56)})

	if int(sk.get("team_stress", 0)) < 0:
		for a in grid.get_alive_units(GameTypes.Side.ALLY):
			_reduce_stress(a, absi(int(sk["team_stress"])), result)

	if bool(sk.get("cleanse_affliction", false)):
		for a in grid.get_alive_units(GameTypes.Side.ALLY):
			if a.resolve_state == GameTypes.ResolveState.AFFLICTED:
				a.resolve_state = GameTypes.ResolveState.NORMAL
				a.resolve_label = ""
				result["popups"].append({"side": GameTypes.Side.ALLY, "pos": a.grid_pos, "text": "붕괴 해제!", "color": Color(1.0, 0.92, 0.45)})

	if int(sk.get("enemy_burn", 0)) > 0:
		var eb := int(sk["enemy_burn"])
		for e in grid.get_alive_units(GameTypes.Side.ENEMY):
			e.burn += eb
			result["popups"].append({"side": GameTypes.Side.ENEMY, "pos": e.grid_pos, "text": "화상 +%d" % eb, "color": Color(1.0, 0.48, 0.2)})

	if int(sk.get("energy_gain", 0)) > 0:
		energy += int(sk["energy_gain"])

	if int(sk.get("draw_cards", 0)) > 0:
		_draw_cards(int(sk["draw_cards"]))

	# Self stress or risky gamble stress
	if int(sk.get("self_stress", 0)) > 0:
		_add_stress(actor, int(sk["self_stress"]), result, "과열 +%d" % int(sk["self_stress"]))

	if float(sk.get("risky_chance", 0.0)) > 0.0:
		if rng.randf() < float(sk["risky_chance"]):
			var rs := int(sk.get("risky_stress", 10))
			_add_stress(actor, rs, result, "자폭 도박! +%d" % rs)
			result["log_lines"].append("[도박 발동!] %s TNT 반동으로 스트레스 +%d!" % [actor.short_name, rs])


func _deal_damage(target: UnitState, amount: int, result: Dictionary, sk: Dictionary) -> void:
	if not target.is_alive():
		return
	var rem := amount
	if target.block > 0:
		var absorbed := mini(target.block, rem)
		target.block -= absorbed
		rem -= absorbed
	target.hp = maxi(0, target.hp - rem)

	var popup_text := "-%d" % amount if rem == amount else "-%d (방어)" % rem
	result["popups"].append({
		"side": target.side,
		"pos": target.grid_pos,
		"text": popup_text,
		"color": Color(1.0, 0.35, 0.32),
	})

	# Status
	var st_type := String(sk.get("status_type", ""))
	var st_amt := int(sk.get("status_amount", 0))
	if target.is_alive() and st_amt > 0:
		if st_type == "burn":
			target.burn += st_amt
			result["popups"].append({"side": target.side, "pos": target.grid_pos, "text": "화상 +%d" % st_amt, "color": Color(1.0, 0.55, 0.2)})
		elif st_type == "bleed":
			target.bleed += st_amt
			result["popups"].append({"side": target.side, "pos": target.grid_pos, "text": "출혈 +%d" % st_amt, "color": Color(0.92, 0.2, 0.28)})

	# Knockback + collision
	var kb := int(sk.get("knockback", 0))
	if target.is_alive() and kb > 0:
		var kb_res := grid.try_knockback(target, kb)
		if kb_res["moved"]:
			result["popups"].append({"side": target.side, "pos": target.grid_pos, "text": "넉백!", "color": Color(1.0, 0.85, 0.35)})
		if kb_res["collided"]:
			target.hp = maxi(0, target.hp - COLLISION_DAMAGE)
			result["popups"].append({"side": target.side, "pos": target.grid_pos, "text": "충돌 -%d!" % COLLISION_DAMAGE, "color": Color(1.0, 0.72, 0.18)})
			result["shake"] = maxf(float(result["shake"]), 11.0)
			if kb_res["collided_unit"] != null:
				var other: UnitState = kb_res["collided_unit"]
				other.hp = maxi(0, other.hp - COLLISION_DAMAGE)
				result["popups"].append({"side": other.side, "pos": other.grid_pos, "text": "연쇄 충돌 -%d!" % COLLISION_DAMAGE, "color": Color(1.0, 0.72, 0.18)})
				result["log_lines"].append("[충돌!] %s ↔ %s 부딪혀 각 %d 추가 피해!" % [target.short_name, other.short_name, COLLISION_DAMAGE])
			else:
				result["log_lines"].append("[벽 충돌!] %s 그리드 끝 충돌 +%d 피해!" % [target.short_name, COLLISION_DAMAGE])


func _add_stress(unit: UnitState, amount: int, result: Dictionary, label: String = "") -> void:
	if not unit.is_alive() or unit.side != GameTypes.Side.ALLY or amount <= 0:
		return
	unit.stress += amount
	var txt := label if label != "" else "스트레스 +%d" % amount
	result["popups"].append({"side": GameTypes.Side.ALLY, "pos": unit.grid_pos, "text": txt, "color": Color(0.82, 0.36, 0.98)})

	if unit.stress >= unit.max_stress:
		if unit.resolve_state == GameTypes.ResolveState.VIRTUOUS:
			unit.stress = 99
			return
		if unit.resolve_state == GameTypes.ResolveState.AFFLICTED:
			# Heart attack!
			unit.hp = maxi(1, unit.hp - 12)
			unit.stress = 75
			result["popups"].append({"side": GameTypes.Side.ALLY, "pos": unit.grid_pos, "text": "심장 멎음 -12!", "color": Color(1.0, 0.15, 0.25)})
			result["log_lines"].append("[위험!] %s 멘탈 한계 재돌파로 HP -12!" % unit.short_name)
			return

		# Trigger Darkest Dungeon Resolve Check!
		var virtue_chance := 0.25
		if grid.get_tile_type(GameTypes.Side.ALLY, unit.grid_pos) == GameTypes.TileType.SPOTLIGHT:
			virtue_chance = 0.38  # Spotlight boosts idol awakening chance!
		var is_virtue := rng.randf() < virtue_chance
		var added_names: Array = []

		if is_virtue:
			unit.resolve_state = GameTypes.ResolveState.VIRTUOUS
			unit.resolve_label = unit.member_data.virtue_name
			unit.stress = maxi(0, unit.stress - 40)
			var awake_card := ContentDB.create_awakening_card(unit.member_data)
			hand.append(awake_card)
			added_names.append(awake_card.title)
			result["log_lines"].append("★★★ [영웅의 기상] %s — %s! (%s 손패 추가)" % [unit.display_name, unit.resolve_label, awake_card.title])
		else:
			unit.resolve_state = GameTypes.ResolveState.AFFLICTED
			unit.resolve_label = unit.member_data.affliction_name
			unit.stress = 80
			for _i in range(2):
				var acc := ContentDB.create_accident_card(rng)
				discard_pile.append(acc)
				added_names.append(acc.title)
			result["log_lines"].append("✖ [붕괴] %s — %s! (사고 카드 2장 덱 혼입)" % [unit.display_name, unit.resolve_label])

		result["resolves"].append({
			"unit": unit,
			"is_virtue": is_virtue,
			"title": unit.resolve_label,
			"quote": unit.member_data.virtue_quote if is_virtue else unit.member_data.affliction_quote,
			"added_cards": added_names,
		})


func _reduce_stress(unit: UnitState, amount: int, result: Dictionary) -> void:
	if not unit.is_alive() or unit.side != GameTypes.Side.ALLY or amount <= 0:
		return
	var actual := mini(unit.stress, amount)
	unit.stress -= actual
	if actual > 0:
		result["popups"].append({"side": GameTypes.Side.ALLY, "pos": unit.grid_pos, "text": "스트레스 -%d" % actual, "color": Color(0.45, 0.96, 0.82)})


func end_player_turn() -> Dictionary:
	var turn_report := {
		"end_popups": [],
		"end_resolves": [],
		"end_logs": [],
		"enemy_actions": [],
		"dot_popups": [],
		"dot_logs": [],
	}
	if battle_over:
		return turn_report

	# 1. Check unplayed ACCIDENT_MUTE penalty in hand
	var mute_count := 0
	for c in hand:
		if c.action_type == GameTypes.CardActionType.ACCIDENT_MUTE:
			mute_count += 1
	if mute_count > 0:
		var pen := mute_count * 5
		var dummy_res := {"popups": turn_report["end_popups"], "resolves": turn_report["end_resolves"], "log_lines": turn_report["end_logs"]}
		for a in grid.get_alive_units(GameTypes.Side.ALLY):
			_add_stress(a, pen, dummy_res, "뮤트 +%d" % pen)
		turn_report["end_logs"].append("[사고 카드] 손패의 마이크 뮤트로 전원 스트레스 +%d!" % pen)

	# 2. Discard remaining hand
	while not hand.is_empty():
		discard_pile.append(hand.pop_back())

	# 3. Ally hazard tile check
	for a in grid.get_alive_units(GameTypes.Side.ALLY):
		if grid.get_tile_type(GameTypes.Side.ALLY, a.grid_pos) == GameTypes.TileType.HAZARD:
			a.hp = maxi(0, a.hp - 6)
			turn_report["end_popups"].append({"side": GameTypes.Side.ALLY, "pos": a.grid_pos, "text": "위험 바닥 -6", "color": Color(1.0, 0.4, 0.2)})

	# 4. Enemy actions
	for e in grid.get_alive_units(GameTypes.Side.ENEMY):
		if _check_victory_state():
			break
		var enemy: UnitState = e
		enemy.block = 0
		var pat: Dictionary = enemy.current_intent
		if pat.is_empty():
			continue

		var action_res := {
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
			var b := int(pat.get("block", 12))
			enemy.block += b
			action_res["popups"].append({"side": GameTypes.Side.ENEMY, "pos": enemy.grid_pos, "text": "+%d🛡" % b, "color": Color(0.5, 0.85, 1.0)})
			action_res["log_lines"].append("%s [%s] 방어도 +%d" % [enemy.short_name, String(pat["name"]), b])
			action_res["shake"] = 0.0
		else:
			var hit_any := false
			var dmg := int(pat.get("damage", 0))
			var stress_amt := int(pat.get("stress", 0))
			var kb := int(pat.get("knockback", 0))
			var struck_units: Array = []

			for cell in enemy.intent_affected_cells:
				var victim := grid.get_unit_at(GameTypes.Side.ALLY, cell)
				if victim == null or victim in struck_units:
					continue
				hit_any = true

				# Check Noel's Guard Behind!
				var protector := grid.find_protector_for(victim)
				if protector != null and protector != victim:
					action_res["popups"].append({"side": GameTypes.Side.ALLY, "pos": protector.grid_pos, "text": "대신 가드!", "color": Color(0.75, 0.92, 1.0)})
					action_res["log_lines"].append("[보호] %s가 %s 대신 공격을 막아냄!" % [protector.short_name, victim.short_name])
					victim = protector

				if victim in struck_units:
					continue
				struck_units.append(victim)

				if victim.evade > 0:
					victim.evade -= 1
					action_res["popups"].append({"side": GameTypes.Side.ALLY, "pos": victim.grid_pos, "text": "회피!", "color": Color(0.45, 1.0, 0.85)})
					action_res["log_lines"].append("%s 공격 회피!" % victim.short_name)
					continue

				if dmg > 0:
					_deal_damage(victim, dmg, action_res, {"knockback": kb})
				if stress_amt > 0 and victim.is_alive():
					_add_stress(victim, stress_amt, action_res)

				# Counter attack!
				if victim.is_alive() and victim.counter_dmg > 0 and enemy.is_alive():
					_deal_damage(enemy, victim.counter_dmg, action_res, {})
					action_res["popups"].append({"side": GameTypes.Side.ALLY, "pos": victim.grid_pos, "text": "반격!", "color": Color(1.0, 0.85, 0.35)})
					action_res["log_lines"].append("[반격] %s → %s에게 %d 피해!" % [victim.short_name, enemy.short_name, victim.counter_dmg])

			if not hit_any:
				action_res["popups"].append({"side": GameTypes.Side.ALLY, "pos": enemy.intent_target_cell, "text": "빈 칸! 회피 성공!", "color": Color(0.45, 0.96, 0.72)})
				action_res["log_lines"].append("%s [%s] — 아군이 자리를 피해 빗나감!" % [enemy.short_name, String(pat["name"])])
				action_res["shake"] = 0.0

		turn_report["enemy_actions"].append(action_res)

	# 5. Enemy DoTs & hazard tiles
	for e in grid.get_alive_units(GameTypes.Side.ENEMY):
		var enemy: UnitState = e
		if enemy.burn > 0:
			var b_dmg := enemy.burn
			enemy.hp = maxi(0, enemy.hp - b_dmg)
			enemy.burn = maxi(0, enemy.burn - 2)
			turn_report["dot_popups"].append({"side": GameTypes.Side.ENEMY, "pos": enemy.grid_pos, "text": "화상 -%d" % b_dmg, "color": Color(1.0, 0.52, 0.18)})
		if enemy.is_alive() and enemy.bleed > 0:
			var bl_dmg := enemy.bleed
			enemy.hp = maxi(0, enemy.hp - bl_dmg)
			enemy.bleed = maxi(0, enemy.bleed - 2)
			turn_report["dot_popups"].append({"side": GameTypes.Side.ENEMY, "pos": enemy.grid_pos, "text": "출혈 -%d" % bl_dmg, "color": Color(0.92, 0.2, 0.28)})
		if enemy.is_alive() and grid.get_tile_type(GameTypes.Side.ENEMY, enemy.grid_pos) == GameTypes.TileType.HAZARD:
			enemy.hp = maxi(0, enemy.hp - 6)
			turn_report["dot_popups"].append({"side": GameTypes.Side.ENEMY, "pos": enemy.grid_pos, "text": "함정 바닥 -6", "color": Color(1.0, 0.4, 0.2)})

	if not _check_victory_state():
		begin_player_turn()

	return turn_report


func _check_victory_state() -> bool:
	if grid.get_alive_units(GameTypes.Side.ENEMY).is_empty():
		battle_over = true
		battle_won = true
		if current_wave >= max_waves:
			run_won = true
		return true
	if grid.get_alive_units(GameTypes.Side.ALLY).is_empty():
		battle_over = true
		battle_won = false
		return true
	return false


func generate_reward_choices() -> Array:
	var zone_pool := ContentDB.create_zone1_card_pool()
	var sig_pool := ContentDB.create_gen3_signature_pool()
	_shuffle_array(zone_pool)
	_shuffle_array(sig_pool)
	var choices: Array = []
	if zone_pool.size() >= 2:
		choices.append(zone_pool[0])
		choices.append(zone_pool[1])
	if sig_pool.size() >= 1:
		choices.append(sig_pool[0])
	return choices


func add_reward_card(card: CardData) -> void:
	if card != null:
		master_deck.append(card.duplicate_card())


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
