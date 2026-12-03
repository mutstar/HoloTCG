class_name CardView
extends PanelContainer

signal card_clicked(index: int)
signal card_hovered(index: int, entered: bool)

var hand_index: int = -1
var card_data: CardData = null
var affordable: bool = true
var is_selected: bool = false
var is_hovered: bool = false

var _cost_panel: PanelContainer
var _cost_label: Label
var _cat_label: Label
var _icon_canvas: _CardIconCanvas
var _title_label: Label
var _desc_label: Label


func _init() -> void:
	custom_minimum_size = Vector2(158, 180)
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = Vector2(79, 174)


func _ready() -> void:
	_build_ui()
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	gui_input.connect(_on_gui_input)
	if card_data != null:
		refresh()


func setup(p_index: int, p_card: CardData, p_affordable: bool, p_selected: bool = false) -> void:
	hand_index = p_index
	card_data = p_card
	affordable = p_affordable
	is_selected = p_selected
	if _title_label != null:
		refresh()


func _build_ui() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(header)

	_cost_panel = PanelContainer.new()
	_cost_panel.custom_minimum_size = Vector2(26, 26)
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

	# Pixel-art symbolic card art frame (inspired by Concept 2!)
	_icon_canvas = _CardIconCanvas.new()
	_icon_canvas.custom_minimum_size = Vector2(0, 44)
	_icon_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_icon_canvas)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 14)
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_title_label)

	_desc_label = Label.new()
	_desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_desc_label.add_theme_font_size_override("font_size", 11)
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.add_theme_color_override("font_color", Color(0.84, 0.86, 0.94))
	_desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_desc_label)


func refresh() -> void:
	if card_data == null:
		return
	var cat_color := GameTypes.get_category_color(card_data.category)
	_cost_label.text = str(card_data.cost)
	_cat_label.text = "[%s]" % GameTypes.get_category_name(card_data.category)
	_cat_label.add_theme_color_override("font_color", cat_color)
	_title_label.text = card_data.title
	_desc_label.text = card_data.description
	_icon_canvas.action_type = card_data.action_type
	_icon_canvas.category = card_data.category
	_icon_canvas.queue_redraw()

	var cost_bg := Color(0.12, 0.50, 0.78) if affordable else Color(0.45, 0.12, 0.16)
	_cost_panel.add_theme_stylebox_override("panel", UITheme.make_box(cost_bg, Color(0.85, 0.98, 1.0), 2, 4, 2, 1))

	var bg := Color(0.10, 0.11, 0.19, 0.97)
	if card_data.category == GameTypes.CardCategory.AWAKENING:
		bg = Color(0.24, 0.17, 0.05, 0.98)
	elif card_data.category == GameTypes.CardCategory.ACCIDENT:
		bg = Color(0.24, 0.07, 0.10, 0.98)
	elif card_data.category == GameTypes.CardCategory.ZONE:
		bg = Color(0.18, 0.09, 0.22, 0.97)
	elif card_data.category == GameTypes.CardCategory.SIGNATURE:
		bg = Color(0.20, 0.15, 0.08, 0.97)

	var border := cat_color
	var border_w := 2
	if is_selected:
		border = Color(1.0, 0.92, 0.34)
		border_w = 4
		bg = bg.lightened(0.08)
	elif not affordable:
		border = Color(0.28, 0.26, 0.34)
		modulate = Color(0.65, 0.65, 0.70, 1.0)
	else:
		modulate = Color.WHITE

	add_theme_stylebox_override("panel", UITheme.make_box(bg, border, border_w, 6, 8, 6))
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
	var action_type: int = GameTypes.CardActionType.BASIC_ATTACK
	var category: int = GameTypes.CardCategory.COMMON

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var cx := w * 0.5
		var cy := h * 0.5
		# Pixel-framed art box
		draw_rect(Rect2(2, 2, w - 4, h - 4), Color(0.05, 0.05, 0.10, 0.9), true)
		draw_rect(Rect2(2, 2, w - 4, h - 4), Color(1, 1, 1, 0.12), false, 1.5)

		match action_type:
			GameTypes.CardActionType.BASIC_ATTACK, GameTypes.CardActionType.ZONE_DOUBLE_CAST, GameTypes.CardActionType.ZONE_STAGE_RUSH, GameTypes.CardActionType.SIG_NOEL_CHARGE:
				# Crisp pixel sword
				for i in range(-3, 4):
					draw_rect(Rect2(cx + i * 5 - 3, cy - i * 5 - 3, 6, 6), Color(0.84, 0.90, 0.98), true)
				draw_rect(Rect2(cx - 16, cy + 6, 14, 5), Color(0.95, 0.78, 0.28), true)
				draw_rect(Rect2(cx - 19, cy + 12, 6, 6), Color(0.65, 0.42, 0.20), true)

			GameTypes.CardActionType.DEFEND, GameTypes.CardActionType.ZONE_COOLDOWN:
				# Crisp pixel kite shield
				var sh := PackedVector2Array([
					Vector2(cx - 15, cy - 16), Vector2(cx + 15, cy - 16),
					Vector2(cx + 14, cy + 4), Vector2(cx, cy + 19), Vector2(cx - 14, cy + 4)
				])
				draw_colored_polygon(sh, Color(0.65, 0.78, 0.92))
				draw_polyline(sh + PackedVector2Array([sh[0]]), Color(0.22, 0.34, 0.52), 2.5, false)
				draw_rect(Rect2(cx - 2, cy - 10, 4, 22), Color(0.22, 0.34, 0.52), true)
				draw_rect(Rect2(cx - 9, cy - 3, 18, 4), Color(0.22, 0.34, 0.52), true)

			GameTypes.CardActionType.SWITCH, GameTypes.CardActionType.ZONE_SPOTLIGHT_SWAP:
				# Green swap arrows (matching Concept 2!)
				draw_rect(Rect2(cx - 16, cy - 10, 22, 6), Color(0.25, 0.92, 0.48), true)
				draw_colored_polygon(PackedVector2Array([Vector2(cx + 6, cy - 15), Vector2(cx + 18, cy - 7), Vector2(cx + 6, cy + 1)]), Color(0.35, 1.0, 0.56))
				draw_rect(Rect2(cx - 6, cy + 5, 22, 6), Color(0.25, 0.92, 0.48), true)
				draw_colored_polygon(PackedVector2Array([Vector2(cx - 6, cy), Vector2(cx - 18, cy + 8), Vector2(cx - 6, cy + 16)]), Color(0.35, 1.0, 0.56))

			GameTypes.CardActionType.ACCIDENT_MUTE, GameTypes.CardActionType.ACCIDENT_PONKOTSU, GameTypes.CardActionType.ACCIDENT_PANIC:
				# Crimson hazard X
				draw_line(Vector2(cx - 14, cy - 14), Vector2(cx + 14, cy + 14), Color(1.0, 0.25, 0.32), 6.0)
				draw_line(Vector2(cx + 14, cy - 14), Vector2(cx - 14, cy + 14), Color(1.0, 0.25, 0.32), 6.0)

			_:
				# Bright orange-gold starburst explosion (matching Concept 2 Special card!)
				var col_outer := Color(1.0, 0.88, 0.28) if category == GameTypes.CardCategory.AWAKENING else Color(1.0, 0.48, 0.16)
				var pts := PackedVector2Array()
				for i in range(12):
					var ang := float(i) * TAU / 12.0
					var rad := 20.0 if (i % 2 == 0) else 9.0
					pts.append(Vector2(cx + cos(ang) * rad, cy + sin(ang) * rad))
				draw_colored_polygon(pts, col_outer)
				draw_circle(Vector2(cx, cy), 7.0, Color(1.0, 0.96, 0.65))
