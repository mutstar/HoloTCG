class_name GameTypes
extends RefCounted

enum Side {
	ALLY,
	ENEMY,
}

enum CardCategory {
	COMMON,
	ZONE,
	SIGNATURE,
	AWAKENING,
	ACCIDENT,
}

enum CardActionType {
	BASIC_ATTACK,
	DEFEND,
	SPECIAL,
	SWITCH,
	ZONE_ENCORE_SWITCH,
	ZONE_DUET_CALL,
	ZONE_OVERDRIVE,
	ZONE_STAGE_RUSH,
	ZONE_COOLDOWN,
	ZONE_DOUBLE_CAST,
	ZONE_SPOTLIGHT_SWAP,
	ZONE_TACTICAL_DRAW,
	SIG_NOEL_CHARGE,
	SIG_MARINE_TREASURE,
	SIG_PEKORA_ROCKET,
	SIG_FLARE_SONG,
	AWAKENING,
	ACCIDENT_MUTE,
	ACCIDENT_PONKOTSU,
	ACCIDENT_PANIC,
}

enum TargetMode {
	NONE,         # Immediately executes on actor
	ENEMY_CELL,   # Pick a cell on enemy 3x3 grid
	ALLY_CELL,    # Pick a cell on ally 3x3 grid (empty or occupied)
	ALLY_UNIT,    # Pick an occupied cell on ally 3x3 grid
}

enum AoeShape {
	SINGLE,
	ROW,          # All 3 columns in the target row
	COL,          # All 3 rows in the target column
	PIERCE_2,     # Target cell + 1 cell behind it (col + 1)
	CROSS,        # Target cell + 4 orthogonal neighbors
	ALL_3X3,      # Entire 3x3 grid
	RANDOM_5,     # 5 random hits across enemy 3x3
}

enum TileType {
	NORMAL,
	SPOTLIGHT,    # +30% attack/heal power, +5 stress when acting on it
	HAZARD,       # End-of-turn 6 burn damage if standing here
}

enum ResolveState {
	NORMAL,
	AFFLICTED,    # 붕괴
	VIRTUOUS,     # 영웅의 기상
}

enum EnemyIntentType {
	ATTACK,
	STRESS_ATTACK,
	BUFF_BLOCK,
}


static func get_category_name(cat: int) -> String:
	match cat:
		CardCategory.COMMON:
			return "공통"
		CardCategory.ZONE:
			return "구역"
		CardCategory.SIGNATURE:
			return "고유"
		CardCategory.AWAKENING:
			return "각성"
		CardCategory.ACCIDENT:
			return "사고"
	return "카드"


static func get_category_color(cat: int) -> Color:
	match cat:
		CardCategory.COMMON:
			return Color(0.36, 0.62, 0.88)
		CardCategory.ZONE:
			return Color(0.88, 0.32, 0.78)
		CardCategory.SIGNATURE:
			return Color(0.95, 0.74, 0.25)
		CardCategory.AWAKENING:
			return Color(1.0, 0.88, 0.35)
		CardCategory.ACCIDENT:
			return Color(0.84, 0.2, 0.24)
	return Color(0.6, 0.6, 0.6)


static func get_aoe_name(shape: int) -> String:
	match shape:
		AoeShape.SINGLE:
			return "단일 1칸"
		AoeShape.ROW:
			return "가로 1줄"
		AoeShape.COL:
			return "세로 1열"
		AoeShape.PIERCE_2:
			return "2칸 관통"
		AoeShape.CROSS:
			return "십자(+) 5칸"
		AoeShape.ALL_3X3:
			return "전체 3×3"
		AoeShape.RANDOM_5:
			return "무작위 5회"
	return ""
