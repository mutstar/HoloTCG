class_name MemberData
extends RefCounted

var id: String = ""
var display_name: String = ""
var short_name: String = ""
var title: String = ""
var role_label: String = ""
var max_hp: int = 60
var start_pos: Vector2i = Vector2i(0, 1)

var accent_color: Color = Color.WHITE
var secondary_color: Color = Color.GRAY
var portrait_path: String = ""

var affliction_name: String = "공황"
var affliction_quote: String = "어, 어떡하지?!"
var virtue_name: String = "아이돌 각성"
var virtue_quote: String = "지금부터가 진짜 무대야!"

# Skill specs keyed by: "basic", "defend", "special", "awakening"
# Each dictionary holds: name, desc, target_mode, aoe_shape, power, block, heal, stress_delta,
# knockback, status_type, status_amount, self_stress, risky_chance, risky_stress, guard_behind,
# evade_gain, next_atk_mult, team_atk_buff, draw_cards, energy_gain, taunt_counter, cleanse_affliction,
# random_hits, cutin_line
var skills: Dictionary = {}
