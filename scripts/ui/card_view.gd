class_name CardView
extends PanelContainer

signal card_clicked(index: int)
signal card_hovered(index: int, entered: bool)

var hand_index: int = -1
var card_data: CardData = null
var affordable: bool = true
var overwork_cast: bool = false
var is_selected: bool = false
var is_hovered: bool = false

var _cost_panel: PanelContainer
var _cost_label: Label
var _cat_label: Label
var _icon_canvas: _CardIconCanvas
var _title_label: Label
var _desc_label: Label
var _footer_label: Label


func _init() -> void:
	custom_minimum_size = Vector2(158, 184)
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = Vector2(79, 176)


func _ready() -> void:
	_build_ui()
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	gui_input.connect(_on_gui_input)
	if card_data != null:
		refresh()


func setup(p_index: int, p_card: CardData, p_affordable: bool, p_selected: bool = false, p_overwork: bool = false) -> void:
	hand_index = p_index
	card_data = p_card
	affordable = p_affordable
	is_selected = p_selected
	overwork_cast = p_overwork
	if _title_label != null:
		refresh()


func _build_ui() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(header)

	_cost_panel = PanelContainer.new()
	_cost_panel.custom_minimum_size = Vector2(25, 25)
	_cost_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_cost_panel)

	_cost_label = Label.new()
	_cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cost_label.add_theme_font_size_override("font_size", 14)
	_cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cost_panel.add_child(_cost_label)

	_cat_label = Label.new()
	_cat_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cat_label.add_theme_font_size_override("font_size", 11)
	_cat_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_cat_label)

	_icon_canvas = _CardIconCanvas.new()
	_icon_canvas.custom_minimum_size = Vector2(0, 42)
	_icon_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_icon_canvas)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 13)
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_title_label)

	_desc_label = Label.new()
	_desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_desc_label.add_theme_font_size_override("font_size", 11)
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.add_theme_color_override("font_color", Color(0.85, 0.87, 0.95))
	_desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_desc_label)

	_footer_label = Label.new()
	_footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_footer_label.add_theme_font_size_override("font_size", 10)
	_footer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_footer_label)


func refresh() -> void:
	if card_data == null:
		return
	var cat_color := GameTypes.get_category_color(card_data.category)
	_cost_label.text = str(card_data.cost)
	_cat_label.text = "[%s]" % GameTypes.get_category_name(card_data.category)
	_cat_label.add_theme_color_override("font_color", cat_color)
	_title_label.text = card_data.get_display_title()
	_title_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65) if card_data.upgraded else Color.WHITE)
	_desc_label.text = card_data.description

	_icon_canvas.icon_type = card_data.icon_type
	_icon_canvas.category = card_data.category
	_icon_canvas.queue_redraw()

	if overwork_cast:
		_footer_label.text = "⚡ 과로 +20 발동"
		_footer_label.add_theme_color_override("font_color", Color(0.92, 0.50, 1.0))
	elif card_data.exhaust:
		_footer_label.text = "소멸"
		_footer_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.42))
	elif card_data.target_mode == GameTypes.TargetMode.ENEMY_CELL:
		_footer_label.text = GameTypes.get_aoe_name(card_data.aoe_shape)
		_footer_label.add_theme_color_override("font_color", Color(0.68, 0.78, 0.92))
	else:
		_footer_label.text = "즉시 발동"
		_footer_label.add_theme_color_override("font_color", Color(0.62, 0.88, 0.78))

	var cost_bg := Color(0.12, 0.50, 0.78) if affordable else Color(0.52, 0.16, 0.68)
	_cost_panel.add_theme_stylebox_override("panel", UITheme.make_box(cost_bg, Color(0.88, 0.96, 1.0), 2, 4, 2, 1))

	var bg := Color(0.10, 0.11, 0.19, 0.97)
	if card_data.category == GameTypes.CardCategory.AWAKENING:
		bg = Color(0.24, 0.17, 0.05, 0.98)
	elif card_data.category == GameTypes.CardCategory.ACCIDENT:
		bg = Color(0.24, 0.07, 0.10, 0.98)
	elif card_data.category == GameTypes.CardCategory.ZONE:
		bg = Color(0.18, 0.09, 0.22, 0.97)
	elif card_data.category == GameTypes.CardCategory.SUPPORT:
		bg = Color(0.22, 0.16, 0.06, 0.98)

	var border := cat_color
	var border_w := 2
	if is_selected:
		border = Color(1.0, 0.92, 0.34)
		border_w = 4
		bg = bg.lightened(0.08)
	elif overwork_cast:
		border = Color(0.84, 0.36, 1.0)
		border_w = 2
	modulate = Color.WHITE

	add_theme_stylebox_override("panel", UITheme.make_box(bg, border, border_w, 6, 8, 5))
	_animate_lift()


func _animate_lift() -> void:
	var target_scale := Vector2(1.08, 1.08) if (is_selected or is_hovered) else Vector2.ONE
	var tw := create_tween()
	tw.tween_property(self, "scale", target_scale, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	z_index = 20 if is_selected else (12 if is_hovered else 0)


func _on_mouse_entered() -> void:
	is_hovered = true
	_animate_lift()
	card_hovered.emit(hand_index, true)


func _on_mouse_exited() -> void:
	is_hovered = false
	_animate_lift()
	card_hovered.emit(hand_index, false)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		card_clicked.emit(hand_index)


class _CardIconCanvas extends Control:
	var icon_type: String = "sword"
	var category: int = GameTypes.CardCategory.MAIN

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var cx := w * 0.5
		var cy := h * 0.5
		draw_rect(Rect2(2, 2, w - 4, h - 4), Color(0.05, 0.05, 0.10, 0.9), true)
		draw_rect(Rect2(2, 2, w - 4, h - 4), Color(1, 1, 1, 0.12), false, 1.5)

		match icon_type:
			"sword":
				for i in range(-3, 4):
					draw_rect(Rect2(cx + i * 4.5 - 2.5, cy - i * 4.5 - 2.5, 5, 5), Color(0.86, 0.92, 0.98), true)
				draw_rect(Rect2(cx - 14, cy + 5, 12, 4), Color(0.95, 0.78, 0.28), true)
				draw_rect(Rect2(cx - 17, cy + 10, 5, 5), Color(0.65, 0.42, 0.20), true)
			"shield":
				var sh := PackedVector2Array([
					Vector2(cx - 13, cy - 14), Vector2(cx + 13, cy - 14),
					Vector2(cx + 12, cy + 3), Vector2(cx, cy + 16), Vector2(cx - 12, cy + 3)
				])
				draw_colored_polygon(sh, Color(0.65, 0.78, 0.94))
				draw_polyline(sh + PackedVector2Array([sh[0]]), Color(0.22, 0.34, 0.52), 2.2, false)
				draw_rect(Rect2(cx - 2, cy - 9, 4, 19), Color(0.22, 0.34, 0.52), true)
				draw_rect(Rect2(cx - 8, cy - 3, 16, 4), Color(0.22, 0.34, 0.52), true)
			"swap":
				draw_rect(Rect2(cx - 15, cy - 9, 20, 5), Color(0.25, 0.92, 0.48), true)
				draw_colored_polygon(PackedVector2Array([Vector2(cx + 5, cy - 13), Vector2(cx + 16, cy - 6.5), Vector2(cx + 5, cy)]), Color(0.35, 1.0, 0.56))
				draw_rect(Rect2(cx - 5, cy + 4, 20, 5), Color(0.25, 0.92, 0.48), true)
				draw_colored_polygon(PackedVector2Array([Vector2(cx - 5, cy), Vector2(cx - 16, cy + 6.5), Vector2(cx - 5, cy + 13)]), Color(0.35, 1.0, 0.56))
			"key":
				# Gleaming Golden Key emblem!
				var gold := Color(1.0, 0.86, 0.26)
				draw_arc(Vector2(cx - 11, cy), 8.5, 0.0, TAU, 20, gold, 4.0, false)
				draw_rect(Rect2(cx - 3, cy - 2.5, 22, 5), gold, true)
				draw_rect(Rect2(cx + 9, cy + 2, 4, 7), gold, true)
				draw_rect(Rect2(cx + 15, cy + 2, 4, 9), gold, true)
			"fire":
				var flame := PackedVector2Array([
					Vector2(cx, cy - 16), Vector2(cx + 12, cy + 2),
					Vector2(cx + 7, cy + 15), Vector2(cx, cy + 17),
					Vector2(cx - 7, cy + 15), Vector2(cx - 12, cy + 2)
				])
				draw_colored_polygon(flame, Color(1.0, 0.44, 0.14))
				draw_circle(Vector2(cx, cy + 5), 6.0, Color(1.0, 0.92, 0.45))
			"heart":
				var col := Color(0.38, 0.94, 0.58)
				draw_circle(Vector2(cx - 6, cy - 4), 7.5, col)
				draw_circle(Vector2(cx + 6, cy - 4), 7.5, col)
				draw_colored_polygon(PackedVector2Array([Vector2(cx - 13, cy - 1), Vector2(cx + 13, cy - 1), Vector2(cx, cy + 15)]), col)
			"curse":
				draw_line(Vector2(cx - 12, cy - 12), Vector2(cx + 12, cy + 12), Color(1.0, 0.24, 0.30), 5.0)
				draw_line(Vector2(cx + 12, cy - 12), Vector2(cx - 12, cy + 12), Color(1.0, 0.24, 0.30), 5.0)
			_:
				var col_outer := Color(1.0, 0.90, 0.28) if category == GameTypes.CardCategory.AWAKENING else Color(1.0, 0.52, 0.20)
				var pts := PackedVector2Array()
				for i in range(12):
					var ang := float(i) * TAU / 12.0
					var rad := 17.0 if (i % 2 == 0) else 8.0
					pts.append(Vector2(cx + cos(ang) * rad, cy + sin(ang) * rad))
				draw_colored_polygon(pts, col_outer)
				draw_circle(Vector2(cx, cy), 6.0, Color(1.0, 0.96, 0.65))
