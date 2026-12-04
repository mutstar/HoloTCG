class_name GameTypes
extends RefCounted

enum Side {
	ALLY,
	ENEMY,
}

enum CardCategory {
	MAIN,        # Main character's own deck cards
	ZONE,        # Zone-specific tactical cards
	SUPPORT,     # Golden Key & Supporter assist cards
	AWAKENING,   # Virtue 0-cost ultimate card
	ACCIDENT,    # Affliction curse card
}

enum TargetMode {
	NONE,        # Self / auto-target
	ENEMY_CELL,  # Pick target tile on Enemy 3x3
	ALLY_CELL,   # Pick move tile on Ally 3x3
}

enum AoeShape {
	SINGLE,
	ROW,         # All 3 columns in target row
	COL,         # All 3 rows in target column
	PIERCE_2,    # Target cell + 1 cell behind (col + 1)
	CROSS,       # Target cell + 4 orthogonal neighbors
	ALL_3X3,     # Entire 3x3 grid
	RANDOM_MULTI,# Multiple random enemy hits
}

enum TileType {
	NORMAL,
	SPOTLIGHT,   # +30% power/heal, +5 stress on action (unless relic negates)
	HAZARD,      # End-of-turn 6 fire damage
}

enum ResolveState {
	NORMAL,
	AFFLICTED,   # 붕괴
	VIRTUOUS,    # 영웅의 기상
}

enum EnemyIntentType {
	ATTACK,
	STRESS_ATTACK,
	BUFF_BLOCK,
}

enum MapNodeType {
	BATTLE,
	ELITE,
	SHOP,
	REST,
	EVENT,
	BOSS,
}


static func get_category_name(cat: int) -> String:
	match cat:
		CardCategory.MAIN:
			return "캐릭"
		CardCategory.ZONE:
			return "구역"
		CardCategory.SUPPORT:
			return "서포트"
		CardCategory.AWAKENING:
			return "각성"
		CardCategory.ACCIDENT:
			return "사고"
	return "카드"


static func get_category_color(cat: int) -> Color:
	match cat:
		CardCategory.MAIN:
			return Color(0.36, 0.72, 0.96)
		CardCategory.ZONE:
			return Color(0.90, 0.34, 0.80)
		CardCategory.SUPPORT:
			return Color(1.0, 0.78, 0.24)
		CardCategory.AWAKENING:
			return Color(1.0, 0.92, 0.38)
		CardCategory.ACCIDENT:
			return Color(0.88, 0.22, 0.28)
	return Color(0.65, 0.65, 0.72)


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
		AoeShape.RANDOM_MULTI:
			return "무작위 연격"
	return ""


static func get_node_type_label(nt: int) -> String:
	match nt:
		MapNodeType.BATTLE:
			return "⚔ 전투"
		MapNodeType.ELITE:
			return "💀 엘리트"
		MapNodeType.SHOP:
			return "🛒 상점"
		MapNodeType.REST:
			return "🔥 휴식"
		MapNodeType.EVENT:
			return "❓ 이벤트"
		MapNodeType.BOSS:
			return "👑 보스"
	return "?"


static func get_node_type_color(nt: int) -> Color:
	match nt:
		MapNodeType.BATTLE:
			return Color(0.42, 0.74, 0.98)
		MapNodeType.ELITE:
			return Color(0.96, 0.32, 0.44)
		MapNodeType.SHOP:
			return Color(1.0, 0.82, 0.32)
		MapNodeType.REST:
			return Color(0.38, 0.92, 0.56)
		MapNodeType.EVENT:
			return Color(0.84, 0.45, 0.98)
		MapNodeType.BOSS:
			return Color(1.0, 0.26, 0.62)
	return Color.WHITE
