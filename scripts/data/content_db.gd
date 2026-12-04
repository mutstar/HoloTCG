class_name ContentDB
extends RefCounted


static func create_gen3_roster() -> Array:
	return [
		_make_pekora(),
		_make_noel(),
		_make_marine(),
		_make_flare(),
	]


static func get_member_by_id(member_id: String) -> MemberData:
	for m in create_gen3_roster():
		if m.id == member_id:
			return m
	return _make_pekora()


static func _make_pekora() -> MemberData:
	var m := MemberData.new()
	m.id = "pekora"
	m.display_name = "우사다 페코라"
	m.short_name = "페코라"
	m.title = "페코랜드 국왕"
	m.role_label = "광역 폭격 · 도박"
	m.archetype_summary = "십자(+) TNT 폭발, 원거리 저격, 하이리스크 주사위 도박 덱!"
	m.max_hp = 74
	m.start_pos = Vector2i(1, 1)
	m.accent_color = Color(0.36, 0.78, 1.0)
	m.secondary_color = Color(1.0, 0.58, 0.18)
	m.portrait_path = "res://assets/sprites/pekora.png"
	m.affliction_name = "자폭 폰코츠"
	m.affliction_quote = "에?! 잠깐, 스위치가 안 꺼져 페코!!"
	m.virtue_name = "천재 토끼의 계략"
	m.virtue_quote = "하↗하↘하↗하↘! 전부 계산대로라구!"
	m.support_title = "페코라의 기습 TNT"
	m.support_desc = "적 중앙 십자(+) 15 피해 + 화상 4 + 1칸 넉백!"
	m.support_quote = "페코라 등장이요! 특제 TNT 선물이다!"
	m.support_payload = {
		"aoe_shape": GameTypes.AoeShape.CROSS,
		"power": 15,
		"status_type": "burn",
		"status_amount": 4,
		"knockback": 1,
	}
	m.awakening_title = "페코랜드 개장!"
	m.awakening_desc = "적 3×3 무작위 5회 폭격 (각 13 피해) + 카드 2장 드로우 (소멸)"
	m.awakening_quote = "페코랜드 그랜드 오픈!! 폭죽 터뜨려!"
	m.awakening_payload = {
		"aoe_shape": GameTypes.AoeShape.RANDOM_MULTI,
		"power": 13,
		"hits": 5,
		"draw_cards": 2,
	}
	return m


static func _make_noel() -> MemberData:
	var m := MemberData.new()
	m.id = "noel"
	m.display_name = "시로가네 노엘"
	m.short_name = "노엘"
	m.title = "백은기사단 단장"
	m.role_label = "철벽 탱커 · 넉백"
	m.archetype_summary = "높은 방어도, 방패 강타(방어도=딜), 넉백 충돌과 반격 덱!"
	m.max_hp = 92
	m.start_pos = Vector2i(0, 1)
	m.accent_color = Color(0.78, 0.86, 0.96)
	m.secondary_color = Color(0.28, 0.42, 0.62)
	m.portrait_path = "res://assets/sprites/noel.png"
	m.affliction_name = "근력 폭주"
	m.affliction_quote = "으아아! 힘 조절이 안 돼!"
	m.virtue_name = "백은의 결의"
	m.virtue_quote = "단장의 명예를 걸고 끝까지 지켜낼게!"
	m.support_title = "노엘의 철벽 원호"
	m.support_desc = "방어도 +18 획득 + 반격 8 + 적 전열 1칸 넉백!"
	m.support_quote = "단장이 엄호할게! 안심하고 공격해!"
	m.support_payload = {
		"block": 18,
		"counter": 8,
		"aoe_shape": GameTypes.AoeShape.COL,
		"power": 8,
		"knockback": 1,
	}
	m.awakening_title = "백은의 성채"
	m.awakening_desc = "방어도 +24, 스트레스 -20, 반격 12, 적 전체 10 피해 + 넉백 (소멸)"
	m.awakening_quote = "철벽의 성채! 그 무엇도 날 뚫지 못해!"
	m.awakening_payload = {
		"aoe_shape": GameTypes.AoeShape.ALL_3X3,
		"power": 10,
		"knockback": 1,
		"block": 24,
		"stress_delta": -20,
		"counter": 12,
	}
	return m


static func _make_marine() -> MemberData:
	var m := MemberData.new()
	m.id = "marine"
	m.display_name = "호쇼 마린"
	m.short_name = "마린"
	m.title = "호쇼 해적단 선장"
	m.role_label = "출혈 · 가로 폭격"
	m.archetype_summary = "가로 1줄 일제 포격, 출혈 폭발, 과열→각성 폭딜 덱!"
	m.max_hp = 78
	m.start_pos = Vector2i(0, 1)
	m.accent_color = Color(0.94, 0.30, 0.40)
	m.secondary_color = Color(0.96, 0.78, 0.28)
	m.portrait_path = "res://assets/sprites/marine.png"
	m.affliction_name = "체력 방전"
	m.affliction_quote = "하아... 하아... 선장, 이제 무리..."
	m.virtue_name = "대해적의 기상"
	m.virtue_quote = "Ahoy!! 지금부터 선장의 본실력이야!"
	m.support_title = "마린의 보물선 지원 포격"
	m.support_desc = "적 가로 1줄 16 피해 + 출혈 4 + 공격력 +3!"
	m.support_quote = "Ahoy!! 선장의 화력 지원 받아라!"
	m.support_payload = {
		"aoe_shape": GameTypes.AoeShape.ROW,
		"power": 16,
		"status_type": "bleed",
		"status_amount": 4,
		"atk_buff": 3,
	}
	m.awakening_title = "Ahoy!! 전탄 발사"
	m.awakening_desc = "적 3×3 전체 22 피해 + 출혈 4 + 에너지 +1 (소멸)"
	m.awakening_quote = "Ahoy!! 보물선 최종 포격, 전부 날려버려!"
	m.awakening_payload = {
		"aoe_shape": GameTypes.AoeShape.ALL_3X3,
		"power": 22,
		"status_type": "bleed",
		"status_amount": 4,
		"energy_gain": 1,
	}
	return m


static func _make_flare() -> MemberData:
	var m := MemberData.new()
	m.id = "flare"
	m.display_name = "시라누이 후레아"
	m.short_name = "후레아"
	m.title = "하프엘프 레인저"
	m.role_label = "화염 관통 · 케어"
	m.archetype_summary = "2칸 관통 화염 화살, 화상 기폭, 모닥불 회복/멘탈 케어 덱!"
	m.max_hp = 80
	m.start_pos = Vector2i(2, 1)
	m.accent_color = Color(1.0, 0.54, 0.24)
	m.secondary_color = Color(1.0, 0.85, 0.42)
	m.portrait_path = "res://assets/sprites/flare.png"
	m.affliction_name = "과열 초조"
	m.affliction_quote = "잠깐, 다들 진정 좀 해줘...!"
	m.virtue_name = "엘프의 불꽃"
	m.virtue_quote = "괜찮아, 내 불꽃이 어둠을 밝혀줄게!"
	m.support_title = "후레아의 치유 모닥불"
	m.support_desc = "HP +14 회복 + 스트레스 -25 + 적 전체 화상 4!"
	m.support_quote = "잠깐 숨 좀 고르자! 따뜻한 불꽃이야!"
	m.support_payload = {
		"heal": 14,
		"stress_delta": -25,
		"aoe_shape": GameTypes.AoeShape.ALL_3X3,
		"power": 4,
		"status_type": "burn",
		"status_amount": 4,
	}
	m.awakening_title = "엘프렌드 선라이즈"
	m.awakening_desc = "HP +18, 스트레스 -35, 붕괴 해제 + 적 전체 14 피해 & 화상 8 (소멸)"
	m.awakening_quote = "새벽빛의 화살! 모두의 마음을 지켜줄게!"
	m.awakening_payload = {
		"aoe_shape": GameTypes.AoeShape.ALL_3X3,
		"power": 14,
		"status_type": "burn",
		"status_amount": 8,
		"heal": 18,
		"stress_delta": -35,
		"cleanse_affliction": true,
	}
	return m


# ---------------------------------------------------------------------------
# STARTING DECKS (10 cards tailored to chosen Main Hero + 2 Golden Keys!)
# ---------------------------------------------------------------------------
static func create_starting_deck_for(member_id: String) -> Array:
	var deck: Array = []
	match member_id:
		"noel":
			for _i in range(3):
				deck.append(_card({
					"id": "noel_mace", "title": "메이스 스매시", "cost": 1, "owner": "noel", "icon": "sword",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.SINGLE,
					"power": 11, "knockback": 1,
					"desc": "적 1칸에 11 피해 + 1칸 넉백 (충돌 시 추가 피해).",
					"line": "단장의 메이스, 받아라!",
				}))
			for _i in range(3):
				deck.append(_card({
					"id": "noel_shield", "title": "백은의 방패", "cost": 1, "owner": "noel", "icon": "shield",
					"target": GameTypes.TargetMode.NONE, "block": 13, "counter": 5,
					"desc": "방어도 +13 획득 + 반격 5 태세.",
					"line": "어떤 공격도 전부 막아낼게!",
				}))
			deck.append(_card({
				"id": "noel_warcry", "title": "기사단장의 함성", "cost": 1, "owner": "noel", "icon": "star",
				"target": GameTypes.TargetMode.NONE, "block": 9, "heal": 6, "stress_delta": -10,
				"desc": "방어도 +9, HP +6, 스트레스 -10.",
				"line": "백은기사단장, 시로가네 노엘이다!",
			}))
		"marine":
			for _i in range(3):
				deck.append(_card({
					"id": "marine_cutlass", "title": "해적 커틀러스", "cost": 1, "owner": "marine", "icon": "sword",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.SINGLE,
					"power": 12, "status_type": "bleed", "status_amount": 3,
					"desc": "단일 12 피해 + 출혈 3 부여.",
					"line": "선장의 검술을 우습게 보지 마!",
				}))
			for _i in range(2):
				deck.append(_card({
					"id": "marine_poise", "title": "선장의 여유", "cost": 1, "owner": "marine", "icon": "shield",
					"target": GameTypes.TargetMode.NONE, "block": 8, "evade": 1, "next_atk_mult": 1.5,
					"desc": "방어도 +8, 회피 +1, 다음 공격 위력 +50%.",
					"line": "후훗, 그 정도론 못 맞히지~",
				}))
			for _i in range(2):
				deck.append(_card({
					"id": "marine_broadside", "title": "보물선 포격", "cost": 1, "owner": "marine", "icon": "star",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.ROW,
					"power": 11, "stress_delta": 6,
					"desc": "가로 1줄 전체 11 피해 (본인 스트레스 +6).",
					"line": "출항!! 전 포문 일제 사격!!",
				}))
		"flare":
			for _i in range(3):
				deck.append(_card({
					"id": "flare_arrow", "title": "화염 화살", "cost": 1, "owner": "flare", "icon": "fire",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.PIERCE_2,
					"power": 9, "status_type": "burn", "status_amount": 4,
					"desc": "2칸 관통 9 피해 + 화상 4 부여.",
					"line": "꿰뚫어라, 화염의 화살!",
				}))
			for _i in range(2):
				deck.append(_card({
					"id": "flare_ward", "title": "온화한 가호", "cost": 1, "owner": "flare", "icon": "shield",
					"target": GameTypes.TargetMode.NONE, "block": 10, "stress_delta": -14,
					"desc": "방어도 +10 + 스트레스 -14.",
					"line": "숨 한 번 고르자. 괜찮아!",
				}))
			for _i in range(2):
				deck.append(_card({
					"id": "flare_bonfire", "title": "엘프의 모닥불", "cost": 1, "owner": "flare", "icon": "heart",
					"target": GameTypes.TargetMode.NONE, "heal": 9, "stress_delta": -16, "block": 5,
					"desc": "HP +9 회복, 스트레스 -16, 방어도 +5.",
					"line": "따뜻한 모닥불 피웠어!",
				}))
		_:  # pekora
			for _i in range(3):
				deck.append(_card({
					"id": "pekora_carrot", "title": "당근 미사일", "cost": 1, "owner": "pekora", "icon": "sword",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.SINGLE,
					"power": 11,
					"desc": "적 3×3 어디든 원거리 11 피해.",
					"line": "초정밀 당근 미사일 발사!",
				}))
			for _i in range(2):
				deck.append(_card({
					"id": "pekora_decoy", "title": "노우사기 대타", "cost": 1, "owner": "pekora", "icon": "shield",
					"target": GameTypes.TargetMode.NONE, "block": 9, "evade": 1, "random_hop": true,
					"desc": "방어도 +9, 회피 +1 + 인접 칸 회피 점프.",
					"line": "노우사기! 대신 좀 맞아줘!",
				}))
			for _i in range(2):
				deck.append(_card({
					"id": "pekora_tnt", "title": "페코라 TNT", "cost": 1, "owner": "pekora", "icon": "tnt",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.CROSS,
					"power": 10, "status_type": "burn", "status_amount": 3, "knockback": 1,
					"risky_chance": 0.25, "risky_stress": 8,
					"desc": "십자(+) 5칸 10 피해 + 화상 3 + 넉백 (25% 스트레스 +8).",
					"line": "특제 TNT 투하!! 다 날아가 버려라!",
				}))

	# Universal starter movement + 2 Golden Key Supporter cards!
	deck.append(_card({
		"id": "common_step", "title": "전술 스텝", "cost": 0, "cat": GameTypes.CardCategory.ZONE, "icon": "swap",
		"target": GameTypes.TargetMode.ALLY_CELL, "block": 5, "special_tag": "move_to_target",
		"desc": "아군 3×3 원하는 칸으로 즉시 이동 + 방어도 +5.",
		"line": "포지션 체인지!",
	}))
	for _k in range(2):
		deck.append(create_golden_key_card())

	return deck


static func create_golden_key_card() -> CardData:
	return _card({
		"id": "support_golden_key", "title": "★ 콜라보 찬스", "cost": 1,
		"cat": GameTypes.CardCategory.SUPPORT, "icon": "key",
		"target": GameTypes.TargetMode.NONE, "special_tag": "golden_key",
		"desc": "[황금열쇠] 짝꿍 페이몬 서포터가 난입해 필살 지원 + 무작위 황금열쇠 룰렛 대박 효과!",
		"line": "황금열쇠 발동!! 대박 룰렛 가자!!",
	})


# ---------------------------------------------------------------------------
# CHARACTER EXPANSION CARD POOLS (5 unique build-around cards per Gen 3 Hero!)
# ---------------------------------------------------------------------------
static func create_character_pool(member_id: String) -> Array:
	match member_id:
		"noel":
			return [
				_card({
					"id": "noel_bodyslam", "title": "방패 강타", "cost": 1, "owner": "noel", "icon": "shield",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.SINGLE,
					"power": 6, "special_tag": "block_as_damage", "knockback": 1,
					"desc": "6 + 현재 내 방어도만큼 초강력 피해 + 1칸 넉백!",
					"line": "이 방패의 무게를 느껴봐!!",
				}),
				_card({
					"id": "noel_charge", "title": "백은의 돌격", "cost": 1, "owner": "noel", "icon": "sword",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.ROW,
					"power": 13, "knockback": 1, "block": 8, "move_to_front": true,
					"desc": "전열 돌진 + 가로 1줄 13 피해 + 전원 넉백 + 방어 +8.",
					"line": "백은기사단, 돌격 앞으로!!",
				}),
				_card({
					"id": "noel_counter_wall", "title": "철벽 반격진", "cost": 2, "owner": "noel", "icon": "shield",
					"target": GameTypes.TargetMode.NONE, "block": 20, "counter": 12,
					"desc": "방어도 +20 + 반격 12 (맞을 때마다 반격!).",
					"line": "때려 봐! 두 배로 돌려줄 테니까!",
				}),
				_card({
					"id": "noel_quake", "title": "대지 분쇄", "cost": 2, "owner": "noel", "icon": "star",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.CROSS,
					"power": 15, "knockback": 2,
					"desc": "십자(+) 15 피해 + 강력한 2칸 넉백 (연쇄 충돌 노림!).",
					"line": "지축을 흔드는 일격!!",
				}),
				_card({
					"id": "noel_dignity", "title": "단장의 위엄", "cost": 1, "owner": "noel", "icon": "heart",
					"target": GameTypes.TargetMode.NONE, "block": 10, "stress_delta": -18, "draw_cards": 1,
					"desc": "방어도 +10, 스트레스 -18, 카드 1장 드로우.",
					"line": "마음을 다잡고 전진하자!",
				}),
			]
		"marine":
			return [
				_card({
					"id": "marine_treasure", "title": "선장의 보물지도", "cost": 1, "owner": "marine", "icon": "star",
					"target": GameTypes.TargetMode.NONE, "draw_cards": 2, "energy_gain": 1, "next_atk_mult": 2.0,
					"desc": "카드 2장 드로우 + 에너지 +1 + 다음 공격 위력 2배!",
					"line": "보물 발견!! Ahoy!",
				}),
				_card({
					"id": "marine_blood_blade", "title": "피의 커틀러스", "cost": 1, "owner": "marine", "icon": "sword",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.SINGLE,
					"power": 11, "status_type": "bleed", "status_amount": 4, "special_tag": "double_bleed",
					"desc": "단일 11 피해 + 출혈 4 후 대상의 출혈 스택을 2배로 증폭!",
					"line": "붉게 물들어라!!",
				}),
				_card({
					"id": "marine_double_barrage", "title": "전 포문 2연사", "cost": 2, "owner": "marine", "icon": "fire",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.ROW,
					"power": 10, "hits": 2, "stress_delta": 8,
					"desc": "적 가로 1줄에 10 피해를 2회 연사! (본인 스트레스 +8)",
					"line": "화약 아끼지 마! 2연속 일제 포격!!",
				}),
				_card({
					"id": "marine_mad_voyage", "title": "광기의 항해", "cost": 0, "owner": "marine", "icon": "star",
					"target": GameTypes.TargetMode.NONE, "stress_delta": 16, "atk_buff": 5, "energy_gain": 1,
					"desc": "스트레스 +16, 에너지 +1, 공격력 +5 (2턴). 각성 도박용!",
					"line": "폭풍 속으로 전속 전진!!",
				}),
				_card({
					"id": "marine_plunder", "title": "해적의 약탈", "cost": 1, "owner": "marine", "icon": "sword",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.SINGLE,
					"power": 14, "gold_gain": 14,
					"desc": "단일 14 피해 + 전투 중 즉시 골드 +14 약탈!",
					"line": "이 보물은 선장이 접수한다~!",
				}),
			]
		"flare":
			return [
				_card({
					"id": "flare_detonate", "title": "화염 기폭", "cost": 1, "owner": "flare", "icon": "fire",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.SINGLE,
					"power": 8, "special_tag": "detonate_burn",
					"desc": "단일 8 피해 + 대상의 현재 [화상 × 2]만큼 즉시 폭발 피해!",
					"line": "불꽃이여, 한꺼번에 터져라!!",
				}),
				_card({
					"id": "flare_sun_arrow", "title": "태양의 화살", "cost": 1, "owner": "flare", "icon": "fire",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.COL,
					"power": 12, "status_type": "burn", "status_amount": 5,
					"desc": "적 세로 1열 전체 12 피해 + 화상 5 부여!",
					"line": "세로로 꿰뚫는 태양의 일격!",
				}),
				_card({
					"id": "flare_tea", "title": "따뜻한 차 한 잔", "cost": 1, "owner": "flare", "icon": "heart",
					"target": GameTypes.TargetMode.NONE, "heal": 10, "stress_delta": -26, "draw_cards": 1,
					"desc": "HP +10 회복, 스트레스 -26, 카드 1장 드로우.",
					"line": "잠깐 쉬었다 가자, 따뜻한 차야~",
				}),
				_card({
					"id": "flare_leap", "title": "엘프의 도약", "cost": 0, "owner": "flare", "icon": "swap",
					"target": GameTypes.TargetMode.ALLY_CELL, "special_tag": "move_to_target",
					"evade": 1, "atk_buff": 3,
					"desc": "원하는 아군 칸으로 이동 + 회피 +1 + 공격력 +3 (2턴).",
					"line": "가볍게 피해 줄게!",
				}),
				_card({
					"id": "flare_inferno", "title": "인페르노 애로우", "cost": 2, "owner": "flare", "icon": "fire",
					"target": GameTypes.TargetMode.NONE, "aoe": GameTypes.AoeShape.ALL_3X3,
					"power": 13, "status_type": "burn", "status_amount": 6,
					"desc": "적 3×3 전체에 13 피해 + 화상 6 부여!",
					"line": "무대를 불바다로 만들어 줄게!!",
				}),
			]
		_:  # pekora
			return [
				_card({
					"id": "pekora_rocket", "title": "초대형 당근 로켓", "cost": 2, "owner": "pekora", "icon": "tnt",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.CROSS,
					"power": 19, "status_type": "burn", "status_amount": 5, "knockback": 1,
					"desc": "십자(+) 5칸 19 피해 + 화상 5 + 1칸 넉백!",
					"line": "초대형 당근 로켓 발사 페코!!",
				}),
				_card({
					"id": "pekora_dice", "title": "도박사의 주사위", "cost": 0, "owner": "pekora", "icon": "star",
					"target": GameTypes.TargetMode.NONE, "draw_cards": 2, "special_tag": "gamble_dice",
					"desc": "카드 2장 드로우! 50% 확률 에너지 +1 / 50% 스트레스 +10.",
					"line": "운명을 건 한 판 승부다!",
				}),
				_card({
					"id": "pekora_barrage", "title": "당근 미사일 폭풍", "cost": 1, "owner": "pekora", "icon": "sword",
					"target": GameTypes.TargetMode.NONE, "aoe": GameTypes.AoeShape.RANDOM_MULTI,
					"power": 7, "hits": 4,
					"desc": "적 3×3 무작위 4회 타격 (각 7 피해).",
					"line": "당근 폭풍 맛 좀 봐라!!",
				}),
				_card({
					"id": "pekora_chain_bomb", "title": "연쇄 도화선", "cost": 1, "owner": "pekora", "icon": "tnt",
					"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.ROW,
					"power": 10, "special_tag": "burn_chain", "status_type": "burn", "status_amount": 3,
					"desc": "가로 1줄 10 피해 + 화상 3. 이미 화상인 적에겐 추가 +8 폭발!",
					"line": "연쇄 폭발 스위치 ON!!",
				}),
				_card({
					"id": "pekora_shield_doll", "title": "황금 노우사기", "cost": 1, "owner": "pekora", "icon": "shield",
					"target": GameTypes.TargetMode.NONE, "block": 12, "evade": 2,
					"desc": "방어도 +12 + 회피 2스택 (완벽 회피 방어!).",
					"line": "황금 노우사기 출동!!",
				}),
			]


# ---------------------------------------------------------------------------
# ZONE 1 SPECIAL CARDS ("네온 라이브 스테이지") + SUPPORTER DIRECT CARDS
# ---------------------------------------------------------------------------
static func create_zone1_card_pool() -> Array:
	return [
		_card({
			"id": "z1_overdrive", "title": "스포트라이트 폭주", "cost": 0, "cat": GameTypes.CardCategory.ZONE, "icon": "star",
			"target": GameTypes.TargetMode.NONE, "stress_delta": 14, "energy_gain": 1, "next_atk_mult": 2.0,
			"desc": "스트레스 +14, 에너지 +1, 이번 턴 다음 공격 위력 2배!",
			"line": "조명 최대 출력!! 폭주 간다!",
		}),
		_card({
			"id": "z1_double_collab", "title": "★ 울트라 콜라보", "cost": 2, "cat": GameTypes.CardCategory.SUPPORT, "icon": "key",
			"target": GameTypes.TargetMode.NONE, "special_tag": "double_collab",
			"desc": "[황금열쇠 강화] 짝꿍 페이몬 서포터가 2연속 난입해 필살 지원을 두 번 터뜨림!",
			"line": "최강 콤비 출격!! 울트라 콜라보!!",
		}),
		_card({
			"id": "z1_cooldown", "title": "쿨다운 브레이크", "cost": 1, "cat": GameTypes.CardCategory.ZONE, "icon": "heart",
			"target": GameTypes.TargetMode.NONE, "stress_delta": -24, "block": 8, "draw_cards": 1,
			"desc": "스트레스 -24, 방어도 +8, 카드 1장 드로우.",
			"line": "잠깐 물 한 모금 마시고 가자~",
		}),
		_card({
			"id": "z1_stage_rush", "title": "무대 난입", "cost": 1, "cat": GameTypes.CardCategory.ZONE, "icon": "sword",
			"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.SINGLE,
			"power": 15, "knockback": 2, "move_to_front": true,
			"desc": "전열로 돌진 이동 + 단일 15 피해 + 2칸 넉백!",
			"line": "센터로 난입한다!!",
		}),
		_card({
			"id": "z1_rehearsal", "title": "라이브 리허설", "cost": 0, "cat": GameTypes.CardCategory.ZONE, "icon": "star",
			"target": GameTypes.TargetMode.NONE, "draw_cards": 2, "stress_delta": -8,
			"desc": "카드 2장 드로우 + 스트레스 -8.",
			"line": "리허설 완벽 체크!",
		}),
		_card({
			"id": "z1_tension_guard", "title": "텐션 배리어", "cost": 1, "cat": GameTypes.CardCategory.ZONE, "icon": "shield",
			"target": GameTypes.TargetMode.NONE, "special_tag": "stress_to_block",
			"desc": "현재 스트레스의 40%(+6)만큼 방어도를 얻고 스트레스 -15!",
			"line": "긴장감을 방패로 바꿔 주지!",
		}),
		_card({
			"id": "z1_neon_tp", "title": "네온 텔레포트", "cost": 0, "cat": GameTypes.CardCategory.ZONE, "icon": "swap",
			"target": GameTypes.TargetMode.ALLY_CELL, "special_tag": "move_to_target",
			"block": 7, "draw_cards": 1,
			"desc": "아군 3×3 원하는 칸으로 이동 + 방어도 +7 + 카드 1장 드로우.",
			"line": "순간 이동 스텝!",
		}),
		_card({
			"id": "z1_encore_blast", "title": "앙코르 스윕", "cost": 2, "cat": GameTypes.CardCategory.ZONE, "icon": "fire",
			"target": GameTypes.TargetMode.ENEMY_CELL, "aoe": GameTypes.AoeShape.ROW,
			"power": 17, "knockback": 1,
			"desc": "적 가로 1줄 전체 17 피해 + 전원 1칸 넉백!",
			"line": "앙코르 무대 피날레!!",
		}),
	]


static func create_direct_support_card(supporter: MemberData) -> CardData:
	return _card({
		"id": "sup_direct_" + supporter.id,
		"title": "[서포트] " + supporter.support_title,
		"cost": 1,
		"cat": GameTypes.CardCategory.SUPPORT,
		"owner": supporter.id,
		"icon": "key",
		"target": GameTypes.TargetMode.NONE,
		"special_tag": "support_direct",
		"desc": "[%s 확정 호출] %s" % [supporter.short_name, supporter.support_desc],
		"line": supporter.support_quote,
	})


static func create_awakening_card(member: MemberData) -> CardData:
	var p: Dictionary = member.awakening_payload
	var c := _card({
		"id": "awake_" + member.id,
		"title": "★ " + member.awakening_title,
		"cost": 0,
		"cat": GameTypes.CardCategory.AWAKENING,
		"owner": member.id,
		"icon": "star",
		"exhaust": true,
		"target": GameTypes.TargetMode.NONE,
		"aoe": int(p.get("aoe_shape", GameTypes.AoeShape.ALL_3X3)),
		"power": int(p.get("power", 0)),
		"hits": int(p.get("hits", 1)),
		"block": int(p.get("block", 0)),
		"heal": int(p.get("heal", 0)),
		"stress_delta": int(p.get("stress_delta", 0)),
		"knockback": int(p.get("knockback", 0)),
		"status_type": String(p.get("status_type", "")),
		"status_amount": int(p.get("status_amount", 0)),
		"counter": int(p.get("counter", 0)),
		"draw_cards": int(p.get("draw_cards", 0)),
		"energy_gain": int(p.get("energy_gain", 0)),
		"cleanse_affliction": bool(p.get("cleanse_affliction", false)),
		"desc": "[영웅의 기상] " + member.awakening_desc,
		"line": member.awakening_quote,
	})
	return c


static func create_accident_card(rng: RandomNumberGenerator) -> CardData:
	var roll := rng.randi_range(0, 2)
	match roll:
		0:
			return _card({
				"id": "acc_mute", "title": "마이크 뮤트", "cost": 1,
				"cat": GameTypes.CardCategory.ACCIDENT, "icon": "curse", "exhaust": true,
				"target": GameTypes.TargetMode.NONE, "special_tag": "accident_mute",
				"desc": "[사고] 1코스트로 소멸. 손패에 남으면 턴 종료 시 스트레스 +6.",
				"line": "앗! 마이크 꺼져 있었어?!",
			})
		1:
			return _card({
				"id": "acc_ponkotsu", "title": "폰코츠 실수", "cost": 0,
				"cat": GameTypes.CardCategory.ACCIDENT, "icon": "curse", "exhaust": true,
				"target": GameTypes.TargetMode.NONE, "special_tag": "accident_ponkotsu",
				"desc": "[사고] 무작위 칸 이동 + 스트레스 +8 + 1드로우 (소멸).",
				"line": "으악, 발 헛디뎠다!!",
			})
		_:
			return _card({
				"id": "acc_panic", "title": "방송 사고", "cost": 1,
				"cat": GameTypes.CardCategory.ACCIDENT, "icon": "curse", "exhaust": true,
				"target": GameTypes.TargetMode.NONE, "special_tag": "accident_panic",
				"desc": "[사고] 방어도 +6, 대신 스트레스 +10 (소멸).",
				"line": "자, 잠깐만! 진정해!",
			})


# ---------------------------------------------------------------------------
# RELICS (Hololive Goods Passives — 8 Relics!)
# ---------------------------------------------------------------------------
static func create_relic_pool() -> Array:
	return [
		_relic("carrot_charm", "당근 키링", "🥕", "매 턴 첫 번째 공격의 피해량 +5!", 85, Color(1.0, 0.62, 0.22)),
		_relic("silver_badge", "백은기사단 뱃지", "🛡", "매 전투 시작 시 방어도 +12로 시작!", 85, Color(0.76, 0.86, 0.98)),
		_relic("pirate_patch", "선장의 안대", "☠", "스트레스 100 도달 시 [영웅의 기상] 확률 25% → 55%로 대폭 상승!", 95, Color(0.95, 0.32, 0.42)),
		_relic("elf_talisman", "엘프의 호부", "🔥", "매 전투 시작 시 스트레스 -15 & HP +4 회복!", 90, Color(1.0, 0.56, 0.24)),
		_relic("stage_lens", "스포트라이트 렌즈", "★", "스포트라이트 타일 보너스 +50%로 강화 & 조명 스트레스 패널티 제거!", 100, Color(1.0, 0.85, 0.34)),
		_relic("bump_spring", "충돌 스프링", "💥", "넉백 벽/적 충돌 추가 피해 6 → 12로 2배 증가!", 90, Color(0.96, 0.48, 0.86)),
		_relic("golden_mic", "황금 마이크", "🎤", "황금열쇠·서포트 카드를 쓸 때마다 카드 1장 드로우!", 105, Color(1.0, 0.90, 0.36)),
		_relic("gen3_bracelet", "3기생 우정 팔찌", "💎", "매 전투 1턴 에너지 +1 & 무료 스텝 +1!", 110, Color(0.42, 0.90, 1.0)),
	]


# ---------------------------------------------------------------------------
# HOLOLIVE GEN 3 RANDOM EVENTS (for '?' Map Nodes)
# ---------------------------------------------------------------------------
static func create_event_pool() -> Array:
	return [
		{
			"id": "evt_pekora_slot",
			"title": "페코라의 수상한 도박 자판기",
			"body": "무대 뒤편에 반짝이는 당근 슬롯머신이 놓여 있다. \"딱 한 번만 당겨 봐, 대박 아니면 쪽박이라구!\"",
			"choices": [
				{"label": "골드 30 내고 대박 도전! (유물 1개 획득 + 스트레스 +15)", "gold": -30, "grant_relic": true, "stress": 15},
				{"label": "안전하게 정비만 하기 (HP +14, 스트레스 -12)", "heal": 14, "stress": -12},
			],
		},
		{
			"id": "evt_marine_chest",
			"title": "호쇼 해적단의 표류 보물상자",
			"body": "네온 조명 아래 낡은 보물상자가 반짝인다. 안에는 반짝이는 금화와 해적의 낡은 메모가 들어 있다.",
			"choices": [
				{"label": "보물을 몽땅 챙긴다! (골드 +65, 대신 스트레스 +12)", "gold": 65, "stress": 12},
				{"label": "황금열쇠 서포트 카드를 꺼낸다 (덱에 [★ 콜라보 찬스] 1장 추가)", "add_golden_key": true},
			],
		},
		{
			"id": "evt_flare_camp",
			"title": "백스테이지 비밀 모닥불",
			"body": "시라누이 후레아가 무대 구석에 아늑한 간이 휴식처를 마련해 두었다. 고소한 차 향기가 퍼진다.",
			"choices": [
				{"label": "따뜻하게 휴식한다 (HP +20, 스트레스 -30)", "heal": 20, "stress": -30},
				{"label": "무기를 불꽃으로 단련한다 (무작위 카드 1장 강화+)", "upgrade_random": true},
			],
		},
		{
			"id": "evt_noel_gym",
			"title": "노엘의 특훈 트레이닝 룸",
			"body": "백은기사단 단장이 무거운 덤벨을 들고 반겨 준다. \"체력이 국력! 한 세트만 하고 가!\"",
			"choices": [
				{"label": "빡센 근육 특훈! (최대 HP +10 & HP +10, 스트레스 +14)", "max_hp": 10, "heal": 10, "stress": 14},
				{"label": "가벼운 스트레칭만 (스트레스 -20, 골드 +25)", "stress": -20, "gold": 25},
			],
		},
	]


# ---------------------------------------------------------------------------
# ENEMY ENCOUNTERS FOR 7-FLOOR CLIMB
# ---------------------------------------------------------------------------
static func create_encounter(node_type: int, floor_num: int, rng: RandomNumberGenerator) -> Dictionary:
	if node_type == GameTypes.MapNodeType.BOSS:
		return {
			"title": "6층 옥상 BOSS — 폭주 홀로그램 「네온 오버로드」",
			"subtitle": "타워 옥상 최종 보스! 매 턴 떨어지는 천장 조명(18 피해)에 적을 밀어 넣어라!",
			"gold_reward": 120,
			"ally_tiles": {
				Vector2i(0, 1): GameTypes.TileType.SPOTLIGHT,
				Vector2i(1, 0): GameTypes.TileType.SPOTLIGHT,
				Vector2i(2, 2): GameTypes.TileType.HAZARD,
			},
			"enemy_tiles": {
				Vector2i(0, 0): GameTypes.TileType.HAZARD,
				Vector2i(0, 2): GameTypes.TileType.HAZARD,
				Vector2i(2, 1): GameTypes.TileType.SPOTLIGHT,
			},
			"enemies": [
				{"data": _make_neon_boss(), "pos": Vector2i(1, 1)},
				{"data": _make_fanbot(34), "pos": Vector2i(0, 0)},
				{"data": _make_anti_shadow(32), "pos": Vector2i(2, 2)},
			],
		}

	if node_type == GameTypes.MapNodeType.ELITE:
		return {
			"title": "%d층 ELITE — 무대 가디언 & 악성 쉐도우" % floor_num,
			"subtitle": "강적 처치 시 대량 골드 + 홀로라이브 유물(굿즈) 획득!",
			"gold_reward": 70,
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
				{"data": _make_stage_guardian(58 + floor_num * 3), "pos": Vector2i(0, 1)},
				{"data": _make_anti_shadow(34 + floor_num * 2), "pos": Vector2i(1, 0)},
				{"data": _make_noise_drone(34 + floor_num * 2), "pos": Vector2i(1, 2)},
			],
		}

	# Normal battles scale gently with floor_num (1..6)
	var hp_bonus := (floor_num - 1) * 4
	var variant := rng.randi_range(0, 2)
	if floor_num <= 1 or variant == 0:
		return {
			"title": "%d층 전투 — 네온 무대 팬봇 부대" % floor_num,
			"subtitle": "스포트라이트(딜 +30% / 스트레스 +5)와 빨간 '!' 예고를 활용해 싸우세요!",
			"gold_reward": 40 + floor_num * 4,
			"ally_tiles": {
				Vector2i(0, 1): GameTypes.TileType.SPOTLIGHT,
				Vector2i(1, 0): GameTypes.TileType.SPOTLIGHT,
			},
			"enemy_tiles": {
				Vector2i(0, 1): GameTypes.TileType.SPOTLIGHT,
				Vector2i(2, 2): GameTypes.TileType.HAZARD,
			},
			"enemies": [
				{"data": _make_fanbot(32 + hp_bonus), "pos": Vector2i(0, 0)},
				{"data": _make_noise_drone(30 + hp_bonus), "pos": Vector2i(1, 1)},
			] if floor_num == 1 else [
				{"data": _make_fanbot(32 + hp_bonus), "pos": Vector2i(0, 0)},
				{"data": _make_fanbot(32 + hp_bonus), "pos": Vector2i(0, 2)},
				{"data": _make_noise_drone(30 + hp_bonus), "pos": Vector2i(1, 1)},
			],
		}
	elif variant == 1:
		return {
			"title": "%d층 전투 — 노이즈 앰프 교란대" % floor_num,
			"subtitle": "스트레스 공격을 빨간 예고 보고 피해 보세요!",
			"gold_reward": 44 + floor_num * 4,
			"ally_tiles": {
				Vector2i(1, 1): GameTypes.TileType.SPOTLIGHT,
				Vector2i(2, 0): GameTypes.TileType.HAZARD,
			},
			"enemy_tiles": {
				Vector2i(2, 1): GameTypes.TileType.HAZARD,
				Vector2i(2, 2): GameTypes.TileType.HAZARD,
			},
			"enemies": [
				{"data": _make_anti_shadow(30 + hp_bonus), "pos": Vector2i(1, 0)},
				{"data": _make_noise_drone(34 + hp_bonus), "pos": Vector2i(1, 2)},
				{"data": _make_fanbot(30 + hp_bonus), "pos": Vector2i(0, 1)},
			],
		}
	else:
		return {
			"title": "%d층 전투 — 중장갑 무대 경비대" % floor_num,
			"subtitle": "가디언을 넉백해 뒤쪽 함정 타일로 밀어 넣어 보세요!",
			"gold_reward": 46 + floor_num * 4,
			"ally_tiles": {
				Vector2i(0, 2): GameTypes.TileType.SPOTLIGHT,
				Vector2i(1, 1): GameTypes.TileType.SPOTLIGHT,
			},
			"enemy_tiles": {
				Vector2i(2, 1): GameTypes.TileType.HAZARD,
				Vector2i(1, 0): GameTypes.TileType.SPOTLIGHT,
			},
			"enemies": [
				{"data": _make_stage_guardian(46 + hp_bonus), "pos": Vector2i(0, 1)},
				{"data": _make_noise_drone(30 + hp_bonus), "pos": Vector2i(2, 0)},
			],
		}


static func _make_fanbot(hp: int) -> EnemyData:
	var e := EnemyData.new()
	e.id = "fanbot"
	e.display_name = "폭주 팬봇"
	e.short_name = "팬봇"
	e.max_hp = hp
	e.accent_color = Color(0.95, 0.38, 0.45)
	e.secondary_color = Color(0.32, 0.16, 0.24)
	e.portrait_path = "res://assets/sprites/fanbot.png"
	e.patterns = [
		{"name": "응원봉 강타", "type": GameTypes.EnemyIntentType.ATTACK, "aoe_shape": GameTypes.AoeShape.SINGLE, "damage": 10, "stress": 4, "cutin_line": "삐빅! 타겟 포착!"},
		{"name": "돌진 태클", "type": GameTypes.EnemyIntentType.ATTACK, "aoe_shape": GameTypes.AoeShape.PIERCE_2, "damage": 8, "knockback": 1, "cutin_line": "밀어붙인다!!"},
	]
	return e


static func _make_noise_drone(hp: int) -> EnemyData:
	var e := EnemyData.new()
	e.id = "drone"
	e.display_name = "노이즈 드론"
	e.short_name = "드론"
	e.max_hp = hp
	e.accent_color = Color(0.75, 0.35, 0.96)
	e.secondary_color = Color(0.24, 0.14, 0.38)
	e.portrait_path = "res://assets/sprites/drone.png"
	e.patterns = [
		{"name": "하울링 방해파", "type": GameTypes.EnemyIntentType.STRESS_ATTACK, "aoe_shape": GameTypes.AoeShape.ROW, "damage": 5, "stress": 14, "cutin_line": "끼이익—! 오디오 찢어진다!"},
		{"name": "조명 레이저", "type": GameTypes.EnemyIntentType.ATTACK, "aoe_shape": GameTypes.AoeShape.SINGLE, "damage": 11, "stress": 5, "cutin_line": "과출력 레이저 발사!"},
	]
	return e


static func _make_stage_guardian(hp: int) -> EnemyData:
	var e := EnemyData.new()
	e.id = "guardian"
	e.display_name = "무대 가디언"
	e.short_name = "가디언"
	e.max_hp = hp
	e.accent_color = Color(0.95, 0.62, 0.22)
	e.secondary_color = Color(0.36, 0.22, 0.14)
	e.portrait_path = "res://assets/sprites/guardian.png"
	e.patterns = [
		{"name": "스피커 충격파", "type": GameTypes.EnemyIntentType.ATTACK, "aoe_shape": GameTypes.AoeShape.COL, "damage": 12, "knockback": 1, "cutin_line": "중저음 충격파 발동!"},
		{"name": "철벽 방음벽", "type": GameTypes.EnemyIntentType.BUFF_BLOCK, "aoe_shape": GameTypes.AoeShape.SINGLE, "block": 16, "cutin_line": "방음 배리어 전개!"},
	]
	return e


static func _make_anti_shadow(hp: int) -> EnemyData:
	var e := EnemyData.new()
	e.id = "shadow"
	e.display_name = "악성 댓글 쉐도우"
	e.short_name = "쉐도우"
	e.max_hp = hp
	e.accent_color = Color(0.62, 0.22, 0.78)
	e.secondary_color = Color(0.18, 0.08, 0.24)
	e.portrait_path = "res://assets/sprites/shadow.png"
	e.patterns = [
		{"name": "멘탈 흔들기", "type": GameTypes.EnemyIntentType.STRESS_ATTACK, "aoe_shape": GameTypes.AoeShape.CROSS, "damage": 4, "stress": 16, "cutin_line": "불안한 채팅이 밀려온다..."},
		{"name": "그림자 찌르기", "type": GameTypes.EnemyIntentType.ATTACK, "aoe_shape": GameTypes.AoeShape.SINGLE, "damage": 11, "stress": 8, "cutin_line": "빈틈 발견!"},
	]
	return e


static func _make_neon_boss() -> EnemyData:
	var e := EnemyData.new()
	e.id = "neon_boss"
	e.display_name = "네온 오버로드"
	e.short_name = "오버로드"
	e.max_hp = 128
	e.is_boss = true
	e.accent_color = Color(1.0, 0.22, 0.62)
	e.secondary_color = Color(0.28, 0.08, 0.34)
	e.portrait_path = "res://assets/sprites/neon_boss.png"
	e.patterns = [
		{"name": "메가 빔 스윕", "type": GameTypes.EnemyIntentType.ATTACK, "aoe_shape": GameTypes.AoeShape.ROW, "damage": 15, "stress": 8, "cutin_line": "가로 라인 전원 소각!!"},
		{"name": "방송 사고 폭주파", "type": GameTypes.EnemyIntentType.STRESS_ATTACK, "aoe_shape": GameTypes.AoeShape.CROSS, "damage": 8, "stress": 20, "cutin_line": "전 송출 회선 과부하!! 멘탈을 꺾어주마!"},
		{"name": "네온 노바", "type": GameTypes.EnemyIntentType.ATTACK, "aoe_shape": GameTypes.AoeShape.COL, "damage": 17, "knockback": 1, "cutin_line": "무대 붕괴 카운트다운!!"},
	]
	return e


static func _card(d: Dictionary) -> CardData:
	var c := CardData.new()
	c.id = String(d.get("id", ""))
	c.title = String(d.get("title", "카드"))
	c.cost = int(d.get("cost", 1))
	c.category = int(d.get("cat", GameTypes.CardCategory.MAIN))
	c.owner_id = String(d.get("owner", ""))
	c.icon_type = String(d.get("icon", "sword"))
	c.exhaust = bool(d.get("exhaust", false))
	c.target_mode = int(d.get("target", GameTypes.TargetMode.ENEMY_CELL))
	c.aoe_shape = int(d.get("aoe", GameTypes.AoeShape.SINGLE))
	c.cutin_line = String(d.get("line", ""))
	c.description = String(d.get("desc", ""))
	c.power = int(d.get("power", 0))
	c.hits = int(d.get("hits", 1))
	c.block = int(d.get("block", 0))
	c.heal = int(d.get("heal", 0))
	c.stress_delta = int(d.get("stress_delta", 0))
	c.knockback = int(d.get("knockback", 0))
	c.status_type = String(d.get("status_type", ""))
	c.status_amount = int(d.get("status_amount", 0))
	c.evade = int(d.get("evade", 0))
	c.counter = int(d.get("counter", 0))
	c.atk_buff = int(d.get("atk_buff", 0))
	c.next_atk_mult = float(d.get("next_atk_mult", 1.0))
	c.draw_cards = int(d.get("draw_cards", 0))
	c.energy_gain = int(d.get("energy_gain", 0))
	c.gold_gain = int(d.get("gold_gain", 0))
	c.risky_chance = float(d.get("risky_chance", 0.0))
	c.risky_stress = int(d.get("risky_stress", 0))
	c.random_hop = bool(d.get("random_hop", false))
	c.move_to_front = bool(d.get("move_to_front", false))
	c.cleanse_affliction = bool(d.get("cleanse_affliction", false))
	c.special_tag = String(d.get("special_tag", ""))
	return c


static func _relic(p_id: String, p_title: String, p_icon: String, p_desc: String, p_price: int, p_col: Color) -> RelicData:
	var r := RelicData.new()
	r.id = p_id
	r.title = p_title
	r.icon_emoji = p_icon
	r.description = p_desc
	r.price = p_price
	r.accent_color = p_col
	return r
