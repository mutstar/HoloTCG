class_name ContentDB
extends RefCounted


static func create_gen3_party() -> Array:
	return [
		_make_noel(),
		_make_marine(),
		_make_pekora(),
		_make_flare(),
	]


static func _make_noel() -> MemberData:
	var m := MemberData.new()
	m.id = "noel"
	m.display_name = "시로가네 노엘"
	m.short_name = "노엘"
	m.title = "백은기사단 단장"
	m.role_label = "전열 탱커 · 넉백"
	m.max_hp = 72
	m.start_pos = Vector2i(0, 1)
	m.accent_color = Color(0.78, 0.86, 0.96)
	m.secondary_color = Color(0.28, 0.42, 0.62)
	m.portrait_path = "res://assets/sprites/noel.png"
	m.affliction_name = "근력 폭주"
	m.affliction_quote = "으아아! 힘 조절이 안 돼!"
	m.virtue_name = "백은의 결의"
	m.virtue_quote = "모두는 단장인 내가 지켜낼게!"
	m.skills = {
		"basic": {
			"name": "메이스 스매시",
			"desc": "단일 12 피해 + 1칸 넉백 (벽/적 충돌 시 추가 6 피해)",
			"target_mode": GameTypes.TargetMode.ENEMY_CELL,
			"aoe_shape": GameTypes.AoeShape.SINGLE,
			"power": 12,
			"knockback": 1,
			"cutin_line": "단장의 메이스, 받아라!",
		},
		"defend": {
			"name": "백은의 방패",
			"desc": "자신 방어도 +14 + 바로 뒤 칸 아군 1턴 보호(Guard)",
			"target_mode": GameTypes.TargetMode.NONE,
			"aoe_shape": GameTypes.AoeShape.SINGLE,
			"block": 14,
			"guard_behind": true,
			"cutin_line": "내 뒤로 숨어! 전부 막아낼게!",
		},
		"special": {
			"name": "기사단장의 함성",
			"desc": "자신 방어도 +10, HP +8 회복, 반격(피격 시 8 피해) 태세",
			"target_mode": GameTypes.TargetMode.NONE,
			"aoe_shape": GameTypes.AoeShape.SINGLE,
			"block": 10,
			"heal": 8,
			"counter": 8,
			"cutin_line": "덤벼 봐! 백은기사단장 시로가네 노엘이다!",
		},
		"awakening": {
			"name": "백은의 성채",
			"desc": "아군 전체 방어도 +16, 아군 전체 스트레스 -15, 자신 반격 10",
			"target_mode": GameTypes.TargetMode.NONE,
			"aoe_shape": GameTypes.AoeShape.ALL_3X3,
			"team_block": 16,
			"team_stress": -15,
			"counter": 10,
			"cutin_line": "철벽의 성채! 그 누구도 쓰러지지 않아!",
		},
	}
	return m


static func _make_marine() -> MemberData:
	var m := MemberData.new()
	m.id = "marine"
	m.display_name = "호쇼 마린"
	m.short_name = "마린"
	m.title = "호쇼 해적단 선장"
	m.role_label = "폭딜 · 가로 포격"
	m.max_hp = 58
	m.start_pos = Vector2i(0, 0)
	m.accent_color = Color(0.92, 0.28, 0.38)
	m.secondary_color = Color(0.96, 0.78, 0.28)
	m.portrait_path = "res://assets/sprites/marine.png"
	m.affliction_name = "체력 방전"
	m.affliction_quote = "하아... 하아... 선장, 이제 무리..."
	m.virtue_name = "대해적의 기상"
	m.virtue_quote = "Ahoy!! 지금부터 선장의 본실력이야!"
	m.skills = {
		"basic": {
			"name": "해적 커틀러스",
			"desc": "단일 14 피해 + 출혈 4 (2턴)",
			"target_mode": GameTypes.TargetMode.ENEMY_CELL,
			"aoe_shape": GameTypes.AoeShape.SINGLE,
			"power": 14,
			"status_type": "bleed",
			"status_amount": 4,
			"cutin_line": "선장의 검술을 우습게 보지 마!",
		},
		"defend": {
			"name": "선장의 여유",
			"desc": "방어도 +7, 회피 1스택, 다음 공격 위력 +50%",
			"target_mode": GameTypes.TargetMode.NONE,
			"aoe_shape": GameTypes.AoeShape.SINGLE,
			"block": 7,
			"evade": 1,
			"next_atk_mult": 1.5,
			"cutin_line": "후훗, 그 정도론 선장을 못 맞히지~",
		},
		"special": {
			"name": "보물선 일제 포격",
			"desc": "가로 1줄 전체 12 피해 + 아군 공격력 +3 (2턴) / 본인 스트레스 +8",
			"target_mode": GameTypes.TargetMode.ENEMY_CELL,
			"aoe_shape": GameTypes.AoeShape.ROW,
			"power": 12,
			"team_atk_buff": 3,
			"self_stress": 8,
			"cutin_line": "출항!! 전 포문 일제 사격!!",
		},
		"awakening": {
			"name": "Ahoy!! 전탄 발사",
			"desc": "적 3×3 전체 18 피해 + 에너지 +1",
			"target_mode": GameTypes.TargetMode.NONE,
			"aoe_shape": GameTypes.AoeShape.ALL_3X3,
			"power": 18,
			"energy_gain": 1,
			"cutin_line": "Ahoy!! 보물선 최종 포격, 전부 날려버려!",
		},
	}
	return m


static func _make_pekora() -> MemberData:
	var m := MemberData.new()
	m.id = "pekora"
	m.display_name = "우사다 페코라"
	m.short_name = "페코라"
	m.title = "페코랜드 국왕"
	m.role_label = "광역 폭격 · 도박"
	m.max_hp = 54
	m.start_pos = Vector2i(1, 2)
	m.accent_color = Color(0.36, 0.78, 1.0)
	m.secondary_color = Color(1.0, 0.58, 0.18)
	m.portrait_path = "res://assets/sprites/pekora.png"
	m.affliction_name = "자폭 폰코츠"
	m.affliction_quote = "에?! 잠깐, 스위치가 안 꺼져 페코!!"
	m.virtue_name = "천재 토끼의 계략"
	m.virtue_quote = "하↗하↘하↗하↘! 전부 계산대로라구!"
	m.skills = {
		"basic": {
			"name": "당근 미사일",
			"desc": "적 어느 칸이든 원거리 11 피해 (후열 저격 가능)",
			"target_mode": GameTypes.TargetMode.ENEMY_CELL,
			"aoe_shape": GameTypes.AoeShape.SINGLE,
			"power": 11,
			"cutin_line": "초정밀 당근 미사일 발사!",
		},
		"defend": {
			"name": "노우사기 대타",
			"desc": "방어도 +8, 회피 1스택 + 인접 빈 칸으로 회피 점프",
			"target_mode": GameTypes.TargetMode.NONE,
			"aoe_shape": GameTypes.AoeShape.SINGLE,
			"block": 8,
			"evade": 1,
			"random_hop": true,
			"cutin_line": "노우사기! 대신 좀 맞아줘!",
		},
		"special": {
			"name": "페코라 TNT",
			"desc": "십자(+) 5칸 11 피해 + 화상 4 + 1칸 넉백 (25% 본인 스트레스 +10)",
			"target_mode": GameTypes.TargetMode.ENEMY_CELL,
			"aoe_shape": GameTypes.AoeShape.CROSS,
			"power": 11,
			"status_type": "burn",
			"status_amount": 4,
			"knockback": 1,
			"risky_chance": 0.25,
			"risky_stress": 10,
			"cutin_line": "특제 TNT 투하!! 다 날아가 버려라!",
		},
		"awakening": {
			"name": "페코랜드 개장!",
			"desc": "적 3×3 무작위 5회 폭격 (각 12 피해) + 카드 2장 드로우",
			"target_mode": GameTypes.TargetMode.NONE,
			"aoe_shape": GameTypes.AoeShape.RANDOM_5,
			"power": 12,
			"random_hits": 5,
			"draw_cards": 2,
			"cutin_line": "페코랜드 그랜드 오픈!! 폭죽 터뜨려!",
		},
	}
	return m


static func _make_flare() -> MemberData:
	var m := MemberData.new()
	m.id = "flare"
	m.display_name = "시라누이 후레아"
	m.short_name = "후레아"
	m.title = "하프엘프 레인저"
	m.role_label = "관통 · 힐/멘탈 케어"
	m.max_hp = 56
	m.start_pos = Vector2i(2, 1)
	m.accent_color = Color(1.0, 0.52, 0.24)
	m.secondary_color = Color(1.0, 0.85, 0.42)
	m.portrait_path = "res://assets/sprites/flare.png"
	m.affliction_name = "과열 초조"
	m.affliction_quote = "잠깐, 다들 진정 좀 해줘...!"
	m.virtue_name = "엘프의 불꽃"
	m.virtue_quote = "괜찮아, 내 불꽃이 모두를 밝혀줄게!"
	m.skills = {
		"basic": {
			"name": "화염 화살",
			"desc": "2칸 관통 10 피해 + 화상 4 (2턴)",
			"target_mode": GameTypes.TargetMode.ENEMY_CELL,
			"aoe_shape": GameTypes.AoeShape.PIERCE_2,
			"power": 10,
			"status_type": "burn",
			"status_amount": 4,
			"cutin_line": "꿰뚫어라, 화염의 화살!",
		},
		"defend": {
			"name": "온화한 가호",
			"desc": "지정 아군 방어도 +11 + 스트레스 -15",
			"target_mode": GameTypes.TargetMode.ALLY_UNIT,
			"aoe_shape": GameTypes.AoeShape.SINGLE,
			"block": 11,
			"stress_delta": -15,
			"cutin_line": "숨 한 번 고르자. 괜찮아!",
		},
		"special": {
			"name": "엘프의 모닥불",
			"desc": "아군 십자(+) 범위 HP +11 회복 + 스트레스 -20",
			"target_mode": GameTypes.TargetMode.ALLY_CELL,
			"aoe_shape": GameTypes.AoeShape.CROSS,
			"heal": 11,
			"stress_delta": -20,
			"cutin_line": "잠깐 모여봐, 따뜻한 모닥불 피웠어!",
		},
		"awakening": {
			"name": "엘프렌드 선라이즈",
			"desc": "아군 전체 HP +16, 스트레스 -30, 붕괴 해제 + 적 전체 화상 6",
			"target_mode": GameTypes.TargetMode.NONE,
			"aoe_shape": GameTypes.AoeShape.ALL_3X3,
			"team_heal": 16,
			"team_stress": -30,
			"cleanse_affliction": true,
			"enemy_burn": 6,
			"cutin_line": "새벽빛의 노래! 모두의 마음을 지켜줄게!",
		},
	}
	return m


static func create_starting_deck() -> Array:
	var deck: Array = []
	for _i in range(4):
		deck.append(_make_card("common_attack", "평타", 1, GameTypes.CardCategory.COMMON, GameTypes.CardActionType.BASIC_ATTACK,
			"지정한 멤버의 기본 공격과 고유 범위를 발동합니다."))
	for _i in range(3):
		deck.append(_make_card("common_defend", "수비", 1, GameTypes.CardCategory.COMMON, GameTypes.CardActionType.DEFEND,
			"지정한 멤버의 고유 수비(가드·회피·멘탈 케어)를 발동합니다."))
	for _i in range(2):
		deck.append(_make_card("common_special", "특수행동", 1, GameTypes.CardCategory.COMMON, GameTypes.CardActionType.SPECIAL,
			"지정한 멤버의 핵심 특수행동을 발동합니다."))
	deck.append(_make_card("common_switch", "전술 스위치", 0, GameTypes.CardCategory.COMMON, GameTypes.CardActionType.SWITCH,
		"지정한 멤버를 다른 아군 칸으로 이동하거나 자리를 교대하고 방어도 +4를 얻습니다."))
	return deck


static func create_zone1_card_pool() -> Array:
	return [
		_make_card("z1_encore_switch", "앙코르 스위치", 1, GameTypes.CardCategory.ZONE, GameTypes.CardActionType.ZONE_ENCORE_SWITCH,
			"멤버의 [특수행동]을 발동한 뒤 뒤쪽 칸(또는 아군)과 자리 교대!"),
		_make_card("z1_duet_call", "듀엣 콜", 1, GameTypes.CardCategory.ZONE, GameTypes.CardActionType.ZONE_DUET_CALL,
			"지정 멤버 + 위/아래 인접 아군이 동시에 적에게 [평타] 연격! (과로 미적용)"),
		_make_card("z1_overdrive", "스포트라이트 폭주", 0, GameTypes.CardCategory.ZONE, GameTypes.CardActionType.ZONE_OVERDRIVE,
			"멤버 스트레스 +15, 에너지 +1, 이번 턴 다음 공격 위력 2배!"),
		_make_card("z1_stage_rush", "무대 난입", 1, GameTypes.CardCategory.ZONE, GameTypes.CardActionType.ZONE_STAGE_RUSH,
			"멤버를 전열로 이동(또는 스왑)한 뒤 [평타] 발동 + 추가 1칸 넉백!"),
		_make_card("z1_cooldown", "쿨다운 브레이크", 1, GameTypes.CardCategory.ZONE, GameTypes.CardActionType.ZONE_COOLDOWN,
			"지정 멤버 스트레스 -25, 방어도 +6, 카드 1장 드로우."),
		_make_card("z1_double_cast", "앙코르 더블", 2, GameTypes.CardCategory.ZONE, GameTypes.CardActionType.ZONE_DOUBLE_CAST,
			"지정 멤버의 [평타]를 2회 연속 발동합니다! (과로는 1회만 적용)"),
		_make_card("z1_spotlight_swap", "센터 바통터치", 0, GameTypes.CardCategory.ZONE, GameTypes.CardActionType.ZONE_SPOTLIGHT_SWAP,
			"아군과 자리 교대 + 두 멤버 모두 방어도 +6 & 공격력 +3 (1턴)."),
		_make_card("z1_tactical_draw", "라이브 리허설", 0, GameTypes.CardCategory.ZONE, GameTypes.CardActionType.ZONE_TACTICAL_DRAW,
			"카드를 2장 드로우하고, 지정 멤버의 스트레스 -8."),
	]


static func create_gen3_signature_pool() -> Array:
	return [
		_make_card("sig_noel", "백은의 돌격", 1, GameTypes.CardCategory.SIGNATURE, GameTypes.CardActionType.SIG_NOEL_CHARGE,
			"[노엘 고유] 적 가로 1줄 14 피해 + 전원 1칸 넉백 + 자신 방어도 +10. (타 멤버: 단일 10 + 넉백)", "noel"),
		_make_card("sig_marine", "선장의 보물지도", 1, GameTypes.CardCategory.SIGNATURE, GameTypes.CardActionType.SIG_MARINE_TREASURE,
			"[마린 고유] 카드 2장 드로우 + 에너지 +1 + 다음 공격 2배. (타 멤버: 1드로우 + 방어도 6)", "marine"),
		_make_card("sig_pekora", "초대형 당근 로켓", 2, GameTypes.CardCategory.SIGNATURE, GameTypes.CardActionType.SIG_PEKORA_ROCKET,
			"[페코라 고유] 적 십자(+) 20 피해 + 화상 6 + 넉백. (타 멤버: 단일 15 피해)", "pekora"),
		_make_card("sig_flare", "3기생의 유대", 1, GameTypes.CardCategory.SIGNATURE, GameTypes.CardActionType.SIG_FLARE_SONG,
			"[후레아 고유] 파티 전체 HP +10 & 스트레스 -18 & 공 +3. (타 멤버: 단일 스트레스 -15 & 방어 8)", "flare"),
	]


static func create_awakening_card(member: MemberData) -> CardData:
	var sk: Dictionary = member.skills["awakening"]
	var c := _make_card(
		"awake_" + member.id,
		"★ " + String(sk["name"]),
		0,
		GameTypes.CardCategory.AWAKENING,
		GameTypes.CardActionType.AWAKENING,
		"[영웅의 기상 — %s 전용] %s (소멸)" % [member.short_name, String(sk["desc"])],
		member.id
	)
	c.exhaust = true
	return c


static func create_accident_card(rng: RandomNumberGenerator) -> CardData:
	var roll := rng.randi_range(0, 2)
	match roll:
		0:
			var c := _make_card("acc_mute", "마이크 뮤트", 1, GameTypes.CardCategory.ACCIDENT, GameTypes.CardActionType.ACCIDENT_MUTE,
				"[사고 카드] 1코스트를 써서 제거(소멸). 손패에 남아있으면 턴 종료 시 전원 스트레스 +5.")
			c.exhaust = true
			return c
		1:
			var c := _make_card("acc_ponkotsu", "폰코츠 실수", 0, GameTypes.CardCategory.ACCIDENT, GameTypes.CardActionType.ACCIDENT_PONKOTSU,
				"[사고 카드] 사용 시 지정 멤버가 무작위 칸으로 이동하고 스트레스 +10, 카드 1장 드로우 (소멸).")
			c.exhaust = true
			return c
		_:
			var c := _make_card("acc_panic", "방송 사고", 1, GameTypes.CardCategory.ACCIDENT, GameTypes.CardActionType.ACCIDENT_PANIC,
				"[사고 카드] 사용 시 아군 전체 방어도 +5, 대신 지정 멤버 스트레스 +12 (소멸).")
			c.exhaust = true
			return c


static func _make_card(
	p_id: String,
	p_title: String,
	p_cost: int,
	p_cat: int,
	p_action: int,
	p_desc: String,
	p_owner: String = ""
) -> CardData:
	var c := CardData.new()
	c.id = p_id
	c.title = p_title
	c.cost = p_cost
	c.category = p_cat
	c.action_type = p_action
	c.description = p_desc
	c.owner_id = p_owner
	return c


static func create_wave_encounter(wave_num: int) -> Dictionary:
	# Returns { title, subtitle, ally_tiles, enemy_tiles, enemies: Array[{data, pos}] }
	match wave_num:
		1:
			return {
				"title": "STAGE 1 — 네온 무대 리허설",
				"subtitle": "스포트라이트 타일 위에서는 딜/회복 +30% (단, 행동 시 스트레스 +5)",
				"ally_tiles": {
					Vector2i(0, 1): GameTypes.TileType.SPOTLIGHT,
					Vector2i(1, 0): GameTypes.TileType.SPOTLIGHT,
				},
				"enemy_tiles": {
					Vector2i(0, 1): GameTypes.TileType.SPOTLIGHT,
					Vector2i(2, 2): GameTypes.TileType.HAZARD,
				},
				"enemies": [
					{"data": _make_fanbot(), "pos": Vector2i(0, 0)},
					{"data": _make_fanbot(), "pos": Vector2i(0, 2)},
					{"data": _make_noise_drone(), "pos": Vector2i(1, 1)},
				],
			}
		2:
			return {
				"title": "STAGE 2 — 엘리트 · 악성 채팅 습격",
				"subtitle": "스트레스 공격에 주의! 빨간 예고 타일은 스위치로 피해 봐!",
				"ally_tiles": {
					Vector2i(0, 0): GameTypes.TileType.SPOTLIGHT,
					Vector2i(1, 1): GameTypes.TileType.SPOTLIGHT,
					Vector2i(2, 2): GameTypes.TileType.HAZARD,
				},
				"enemy_tiles": {
					Vector2i(0, 1): GameTypes.TileType.SPOTLIGHT,
					Vector2i(2, 0): GameTypes.TileType.HAZARD,
					Vector2i(2, 1): GameTypes.TileType.HAZARD,
				},
				"enemies": [
					{"data": _make_stage_guardian(), "pos": Vector2i(0, 1)},
					{"data": _make_anti_shadow(), "pos": Vector2i(1, 0)},
					{"data": _make_anti_shadow(), "pos": Vector2i(1, 2)},
				],
			}
		_:
			return {
				"title": "BOSS — 폭주 홀로그램 「네온 오버로드」",
				"subtitle": "1구역 최종 보스! 넉백·가드·영웅의 기상을 총동원하라!",
				"ally_tiles": {
					Vector2i(0, 1): GameTypes.TileType.SPOTLIGHT,
					Vector2i(1, 0): GameTypes.TileType.SPOTLIGHT,
					Vector2i(1, 2): GameTypes.TileType.SPOTLIGHT,
				},
				"enemy_tiles": {
					Vector2i(0, 0): GameTypes.TileType.HAZARD,
					Vector2i(0, 2): GameTypes.TileType.HAZARD,
					Vector2i(2, 1): GameTypes.TileType.SPOTLIGHT,
				},
				"enemies": [
					{"data": _make_neon_boss(), "pos": Vector2i(1, 1)},
					{"data": _make_fanbot(), "pos": Vector2i(0, 0)},
					{"data": _make_anti_shadow(), "pos": Vector2i(2, 2)},
				],
			}


static func _make_fanbot() -> EnemyData:
	var e := EnemyData.new()
	e.id = "fanbot"
	e.display_name = "폭주 팬봇"
	e.short_name = "팬봇"
	e.max_hp = 38
	e.accent_color = Color(0.95, 0.38, 0.45)
	e.secondary_color = Color(0.32, 0.16, 0.24)
	e.portrait_path = "res://assets/sprites/fanbot.png"
	e.patterns = [
		{
			"name": "응원봉 강타",
			"type": GameTypes.EnemyIntentType.ATTACK,
			"aoe_shape": GameTypes.AoeShape.SINGLE,
			"damage": 11,
			"stress": 4,
			"cutin_line": "삐빅! 전열 타격 개시!",
		},
		{
			"name": "돌진 태클",
			"type": GameTypes.EnemyIntentType.ATTACK,
			"aoe_shape": GameTypes.AoeShape.PIERCE_2,
			"damage": 8,
			"knockback": 1,
			"cutin_line": "밀어붙인다!!",
		},
	]
	return e


static func _make_noise_drone() -> EnemyData:
	var e := EnemyData.new()
	e.id = "drone"
	e.display_name = "노이즈 드론"
	e.short_name = "드론"
	e.max_hp = 34
	e.accent_color = Color(0.75, 0.35, 0.96)
	e.secondary_color = Color(0.24, 0.14, 0.38)
	e.portrait_path = "res://assets/sprites/drone.png"
	e.patterns = [
		{
			"name": "하울링 방송 방해",
			"type": GameTypes.EnemyIntentType.STRESS_ATTACK,
			"aoe_shape": GameTypes.AoeShape.ROW,
			"damage": 5,
			"stress": 16,
			"cutin_line": "끼이익—! 오디오 찢어진다!",
		},
		{
			"name": "스포트라이트 레이저",
			"type": GameTypes.EnemyIntentType.ATTACK,
			"aoe_shape": GameTypes.AoeShape.SINGLE,
			"damage": 12,
			"stress": 6,
			"cutin_line": "조명 과출력 발사!",
		},
	]
	return e


static func _make_stage_guardian() -> EnemyData:
	var e := EnemyData.new()
	e.id = "guardian"
	e.display_name = "무대 가디언"
	e.short_name = "가디언"
	e.max_hp = 58
	e.accent_color = Color(0.95, 0.62, 0.22)
	e.secondary_color = Color(0.36, 0.22, 0.14)
	e.portrait_path = "res://assets/sprites/guardian.png"
	e.patterns = [
		{
			"name": "스피커 충격파",
			"type": GameTypes.EnemyIntentType.ATTACK,
			"aoe_shape": GameTypes.AoeShape.COL,
			"damage": 11,
			"knockback": 1,
			"cutin_line": "중저음 충격파 발동!",
		},
		{
			"name": "철벽 방음벽",
			"type": GameTypes.EnemyIntentType.BUFF_BLOCK,
			"aoe_shape": GameTypes.AoeShape.SINGLE,
			"block": 16,
			"cutin_line": "방음 배리어 전개!",
		},
	]
	return e


static func _make_anti_shadow() -> EnemyData:
	var e := EnemyData.new()
	e.id = "shadow"
	e.display_name = "악성 댓글 쉐도우"
	e.short_name = "쉐도우"
	e.max_hp = 36
	e.accent_color = Color(0.62, 0.22, 0.78)
	e.secondary_color = Color(0.18, 0.08, 0.24)
	e.portrait_path = "res://assets/sprites/shadow.png"
	e.patterns = [
		{
			"name": "멘탈 흔들기",
			"type": GameTypes.EnemyIntentType.STRESS_ATTACK,
			"aoe_shape": GameTypes.AoeShape.CROSS,
			"damage": 4,
			"stress": 18,
			"cutin_line": "불안한 채팅이 밀려온다...",
		},
		{
			"name": "그림자 찌르기",
			"type": GameTypes.EnemyIntentType.ATTACK,
			"aoe_shape": GameTypes.AoeShape.SINGLE,
			"damage": 12,
			"stress": 10,
			"cutin_line": "빈틈 발견!",
		},
	]
	return e


static func _make_neon_boss() -> EnemyData:
	var e := EnemyData.new()
	e.id = "neon_boss"
	e.display_name = "네온 오버로드"
	e.short_name = "오버로드"
	e.max_hp = 115
	e.is_boss = true
	e.accent_color = Color(1.0, 0.22, 0.62)
	e.secondary_color = Color(0.28, 0.08, 0.34)
	e.portrait_path = "res://assets/sprites/neon_boss.png"
	e.patterns = [
		{
			"name": "메가 빔 스윕",
			"type": GameTypes.EnemyIntentType.ATTACK,
			"aoe_shape": GameTypes.AoeShape.ROW,
			"damage": 14,
			"stress": 8,
			"cutin_line": "가로 라인 전원 소각!!",
		},
		{
			"name": "방송 사고 폭주파",
			"type": GameTypes.EnemyIntentType.STRESS_ATTACK,
			"aoe_shape": GameTypes.AoeShape.CROSS,
			"damage": 8,
			"stress": 22,
			"cutin_line": "전 송출 회선 과부하!! 멘탈을 꺾어주마!",
		},
		{
			"name": "네온 노바",
			"type": GameTypes.EnemyIntentType.ATTACK,
			"aoe_shape": GameTypes.AoeShape.COL,
			"damage": 16,
			"knockback": 1,
			"cutin_line": "무대 붕괴 카운트다운!!",
		},
	]
	return e
