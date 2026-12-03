class_name UnitState
extends RefCounted

var uid: String = ""
var side: int = GameTypes.Side.ALLY
var grid_pos: Vector2i = Vector2i.ZERO

var member_data: MemberData = null
var enemy_data: EnemyData = null

var display_name: String = ""
var short_name: String = ""
var max_hp: int = 50
var hp: int = 50
var block: int = 0

var stress: int = 0
var max_stress: int = 100
var resolve_state: int = GameTypes.ResolveState.NORMAL
var resolve_label: String = ""

var actions_this_turn: int = 0

# Status effects
var evade: int = 0
var burn: int = 0
var bleed: int = 0
var atk_buff: int = 0
var atk_buff_turns: int = 0
var next_atk_mult: float = 1.0
var counter_dmg: int = 0
var guarding_behind: bool = false

# Enemy AI state
var pattern_index: int = 0
var current_intent: Dictionary = {}
var intent_target_cell: Vector2i = Vector2i.ZERO
var intent_affected_cells: Array = []


static func from_member(data: MemberData) -> UnitState:
	var u := UnitState.new()
	u.uid = "ally_" + data.id
	u.side = GameTypes.Side.ALLY
	u.member_data = data
	u.display_name = data.display_name
	u.short_name = data.short_name
	u.max_hp = data.max_hp
	u.hp = data.max_hp
	u.grid_pos = data.start_pos
	return u


static func from_enemy(data: EnemyData, idx: int, pos: Vector2i) -> UnitState:
	var u := UnitState.new()
	u.uid = "enemy_%s_%d" % [data.id, idx]
	u.side = GameTypes.Side.ENEMY
	u.enemy_data = data
	u.display_name = data.display_name
	u.short_name = data.short_name
	u.max_hp = data.max_hp
	u.hp = data.max_hp
	u.grid_pos = pos
	return u


func is_alive() -> bool:
	return hp > 0


func get_accent_color() -> Color:
	if member_data != null:
		return member_data.accent_color
	if enemy_data != null:
		return enemy_data.accent_color
	return Color.WHITE


func get_secondary_color() -> Color:
	if member_data != null:
		return member_data.secondary_color
	if enemy_data != null:
		return enemy_data.secondary_color
	return Color.GRAY


func get_portrait_path() -> String:
	if member_data != null:
		return member_data.portrait_path
	if enemy_data != null:
		return enemy_data.portrait_path
	return ""


func get_overwork_stress_for_next_action() -> int:
	if actions_this_turn <= 0:
		return 0
	if actions_this_turn == 1:
		return 15
	return 25


func start_turn_reset() -> void:
	actions_this_turn = 0
	block = 0
	guarding_behind = false
	counter_dmg = 0
	if atk_buff_turns > 0:
		atk_buff_turns -= 1
		if atk_buff_turns <= 0:
			atk_buff = 0


func add_atk_buff(amount: int, turns: int) -> void:
	atk_buff = maxi(atk_buff, amount)
	atk_buff_turns = maxi(atk_buff_turns, turns)
