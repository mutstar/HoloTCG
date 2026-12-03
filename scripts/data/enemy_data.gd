class_name EnemyData
extends RefCounted

var id: String = ""
var display_name: String = ""
var short_name: String = ""
var max_hp: int = 40
var is_boss: bool = false
var accent_color: Color = Color(0.85, 0.25, 0.35)
var secondary_color: Color = Color(0.35, 0.15, 0.25)
var portrait_path: String = ""

# Array of intent dicts:
# { name, type, aoe_shape, damage, stress, block, status_type, status_amount, knockback, cutin_line }
var patterns: Array = []
