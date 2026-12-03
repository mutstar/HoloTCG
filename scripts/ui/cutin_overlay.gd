class_name CutinOverlay
extends Control

var fast_mode: bool = false

var _scrim: ColorRect
var _top_bar: ColorRect
var _bot_bar: ColorRect
var _banner: PanelContainer
var _emblem: EmblemCanvas
var _tag_label: Label
var _title_label: Label
var _quote_label: Label
var _sub_label: Label
var _flash: ColorRect


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 100


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _build_ui() -> void:
	_scrim = ColorRect.new()
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.color = Color(0.02, 0.015, 0.04, 0.80)
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scrim)

	_top_bar = ColorRect.new()
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.anchor_top = 0.0
	_top_bar.anchor_bottom = 0.0
	_top_bar.offset_left = 0.0
	_top_bar.offset_right = 0.0
	_top_bar.offset_top = 0.0
	_top_bar.offset_bottom = 92.0
	_top_bar.color = Color(0.02, 0.01, 0.03, 0.96)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_bar)

	_bot_bar = ColorRect.new()
	_bot_bar.anchor_left = 0.0
	_bot_bar.anchor_right = 1.0
	_bot_bar.anchor_top = 1.0
	_bot_bar.anchor_bottom = 1.0
	_bot_bar.offset_left = 0.0
	_bot_bar.offset_right = 0.0
	_bot_bar.offset_top = -92.0
	_bot_bar.offset_bottom = 0.0
	_bot_bar.color = Color(0.02, 0.01, 0.03, 0.96)
	_bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bot_bar)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_banner = PanelContainer.new()
	_banner.custom_minimum_size = Vector2(940, 220)
	_banner.pivot_offset = Vector2(470, 110)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_banner)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 28)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(hbox)

	_emblem = EmblemCanvas.new()
	_emblem.custom_minimum_size = Vector2(168, 168)
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_emblem)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	text_col.add_theme_constant_override("separation", 8)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(text_col)

	_tag_label = Label.new()
	_tag_label.add_theme_font_size_override("font_size", 16)
	_tag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_tag_label)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 36)
	_title_label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.04))
	_title_label.add_theme_constant_override("outline_size", 8)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_title_label)

	_quote_label = Label.new()
	_quote_label.add_theme_font_size_override("font_size", 20)
	_quote_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote_label.add_theme_color_override("font_color", Color(0.95, 0.94, 0.98))
	_quote_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_quote_label)

	_sub_label = Label.new()
	_sub_label.add_theme_font_size_override("font_size", 15)
	_sub_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	_sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_sub_label)

	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


func play_action_cutin(cutin: Dictionary) -> void:
	if cutin.is_empty() or fast_mode:
		return
	var accent: Color = cutin.get("accent_color", Color(0.5, 0.85, 1.0))
	var secondary: Color = cutin.get("secondary_color", Color(0.2, 0.2, 0.35))
	var actor_uid: String = String(cutin.get("actor_uid", ""))
	var ent_id := actor_uid.replace("ally_", "")
	if ent_id.begins_with("enemy_"):
		var parts := ent_id.split("_")
		ent_id = parts[1] if parts.size() >= 2 else "fanbot"
		if ent_id == "neon" and parts.size() >= 3:
			ent_id = "neon_boss"

	_emblem.setup(ent_id, accent, secondary, String(cutin.get("portrait_path", "")), int(cutin.get("side", 0)) == GameTypes.Side.ENEMY)

	var is_awake := bool(cutin.get("is_awakening", false))
	var is_enemy := int(cutin.get("side", 0)) == GameTypes.Side.ENEMY
	_tag_label.text = "★★★ 영웅의 기상 — 초필살 각성 ★★★" if is_awake else ("ENEMY ACTION" if is_enemy else "HOLOLIVE FANTASY · ACTION")
	_tag_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35) if is_awake else accent)
	_title_label.text = String(cutin.get("skill_name", "액션"))
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if is_awake else Color.WHITE)
	_quote_label.text = "“%s”" % String(cutin.get("line", "")) if String(cutin.get("line", "")) != "" else ""
	_sub_label.text = ""

	var bg := Color(0.16, 0.12, 0.05, 0.96) if is_awake else (Color(0.18, 0.05, 0.09, 0.95) if is_enemy else Color(0.08, 0.07, 0.15, 0.95))
	_banner.add_theme_stylebox_override("panel", UITheme.make_box(bg, accent, 4, 14, 28, 18))

	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate = Color(1, 1, 1, 0)
	_banner.scale = Vector2(0.84, 0.84)
	_flash.color = Color(accent.r, accent.g, accent.b, 0.35 if is_awake else 0.16)

	var dur := 0.56 if is_awake else 0.38
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.09)
	tw.tween_property(_banner, "scale", Vector2(1.04, 1.04), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_flash, "color:a", 0.0, 0.24)
	await tw.finished

	await get_tree().create_timer(dur).timeout

	var out_tw := create_tween()
	out_tw.set_parallel(true)
	out_tw.tween_property(self, "modulate:a", 0.0, 0.11)
	out_tw.tween_property(_banner, "scale", Vector2(1.12, 1.12), 0.11)
	await out_tw.finished

	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func play_resolve_cutin(resolve_data: Dictionary) -> void:
	var unit: UnitState = resolve_data["unit"]
	var is_virtue: bool = bool(resolve_data["is_virtue"])
	var title: String = String(resolve_data["title"])
	var quote: String = String(resolve_data["quote"])
	var added: Array = resolve_data.get("added_cards", [])

	_emblem.setup(unit.member_data.id, unit.get_accent_color(), unit.get_secondary_color(), unit.get_portrait_path(), false)

	# Phase 1: Darkest Dungeon suspense beat
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate = Color(1, 1, 1, 0)
	_banner.scale = Vector2(0.92, 0.92)
	_tag_label.text = "RESOLVE TEST · 멘탈 한계 100 도달"
	_tag_label.add_theme_color_override("font_color", Color(0.85, 0.65, 1.0))
	_title_label.text = "%s의 의지가 시험받는다..." % unit.display_name
	_title_label.add_theme_color_override("font_color", Color(0.92, 0.90, 0.98))
	_quote_label.text = ""
	_sub_label.text = "붕괴인가, 영웅의 기상인가..."
	_banner.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.05, 0.04, 0.09, 0.98), Color(0.65, 0.45, 0.95), 3, 14, 28, 18))

	var tw1 := create_tween()
	tw1.set_parallel(true)
	tw1.tween_property(self, "modulate:a", 1.0, 0.18)
	tw1.tween_property(_banner, "scale", Vector2(1.0, 1.0), 0.50).set_trans(Tween.TRANS_SINE)
	await tw1.finished
	await get_tree().create_timer(0.32 if not fast_mode else 0.12).timeout

	# Phase 2: Dramatic Reveal!
	if is_virtue:
		var gold := Color(1.0, 0.88, 0.30)
		_tag_label.text = "★★★ 영웅의 기상 (VIRTUE) ★★★"
		_tag_label.add_theme_color_override("font_color", gold)
		_title_label.text = "%s — 「%s」!" % [unit.short_name, title]
		_title_label.add_theme_color_override("font_color", gold)
		_quote_label.text = "“%s”" % quote
		_sub_label.text = "스트레스 -40 · 공통 카드 강화 · 손패에 [%s] 추가!" % (", ".join(added))
		_banner.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.20, 0.15, 0.04, 0.98), gold, 5, 14, 28, 18))
		_flash.color = Color(1.0, 0.92, 0.45, 0.65)
	else:
		var crim := Color(0.96, 0.20, 0.28)
		_tag_label.text = "✖ 붕괴 (AFFLICTION) ✖"
		_tag_label.add_theme_color_override("font_color", crim)
		_title_label.text = "%s — 「%s」!" % [unit.short_name, title]
		_title_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.58))
		_quote_label.text = "“%s”" % quote
		_sub_label.text = "버림더미에 사고 카드 혼입: [%s]" % (", ".join(added))
		_banner.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.18, 0.03, 0.06, 0.98), crim, 5, 14, 28, 18))
		_flash.color = Color(0.95, 0.12, 0.20, 0.55)

	_banner.scale = Vector2(1.16, 1.16)
	var tw2 := create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(_banner, "scale", Vector2(1.0, 1.0), 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw2.tween_property(_flash, "color:a", 0.0, 0.45)
	await tw2.finished

	await get_tree().create_timer(1.15 if not fast_mode else 0.45).timeout

	var tw3 := create_tween()
	tw3.tween_property(self, "modulate:a", 0.0, 0.18)
	await tw3.finished

	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
