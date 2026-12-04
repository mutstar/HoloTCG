class_name MemberData
extends RefCounted

var id: String = ""
var display_name: String = ""
var short_name: String = ""
var title: String = ""
var role_label: String = ""
var archetype_summary: String = ""
var max_hp: int = 80
var start_pos: Vector2i = Vector2i(0, 1)

var accent_color: Color = Color.WHITE
var secondary_color: Color = Color.GRAY
var portrait_path: String = ""

var affliction_name: String = "공황"
var affliction_quote: String = "어, 어떡하지?!"
var virtue_name: String = "아이돌 각성"
var virtue_quote: String = "지금부터가 진짜 무대야!"

# Supporter assist profile (when selected as floating Paimon supporter!)
var support_title: String = ""
var support_desc: String = ""
var support_quote: String = ""
var support_payload: Dictionary = {}

# Awakening ultimate payload (0-cost golden card granted on Virtue)
var awakening_title: String = ""
var awakening_desc: String = ""
var awakening_quote: String = ""
var awakening_payload: Dictionary = {}
