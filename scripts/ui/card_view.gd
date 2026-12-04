class_name CardView
extends Control

signal card_clicked(index: int)
signal card_hovered(index: int, entered: bool)

var hand_index: int = -1
var card_data: CardData = null
var affordable: bool = true
var overwork_cast: bool = false
var is_selected: bool = false
var is_hovered: bool = false

var _frame_canvas: _OrnateFrameCanvas
var _art_rect: TextureRect
var _cost_label: Label
var _cat_label: Label
var _title_label: Label
var _desc_label: Label
var _footer_label: Label


func _init() -> void:
	custom_minimum_size = Vector2(162, 190)
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = Vector2(81, 182)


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
	# Ornate pixel-beveled gothic card frame background
	_frame_canvas = _OrnateFrameCanvas.new()
	_frame_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame_canvas)

	# Pixel-art card illustration thumbnail (REAL 3x3 sliced pixel artwork!)
	_art_rect = TextureRect.new()
	_art_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art_rect.position = Vector2(13, 27)
	_art_rect.size = Vector2(136, 70)
	_art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art_rect)

	# Cost crystal number (top-left diamond)
	_cost_label = Label.new()
	_cost_label.position = Vector2(6, 5)
	_cost_label.size = Vector2(24, 22)
	_cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cost_label.add_theme_font_size_override("font_size", 14)
	_cost_label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.04))
	_cost_label.add_theme_constant_override("outline_size", 4)
	_cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cost_label)

	# Category badge (top-right)
	_cat_label = Label.new()
	_cat_label.position = Vector2(36, 5)
	_cat_label.size = Vector2(115, 18)
	_cat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cat_label.add_theme_font_size_override("font_size", 10)
	_cat_label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.04))
	_cat_label.add_theme_constant_override("outline_size", 3)
	_cat_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cat_label)

	# Title ribbon beneath artwork
	_title_label = Label.new()
	_title_label.position = Vector2(10, 100)
	_title_label.size = Vector2(142, 20)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.clip_text = true
	_title_label.add_theme_font_size_override("font_size", 13)
	_title_label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.04))
	_title_label.add_theme_constant_override("outline_size", 4)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_label)

	# Card description box
	_desc_label = Label.new()
	_desc_label.position = Vector2(12, 122)
	_desc_label.size = Vector2(138, 48)
	_desc_label.add_theme_font_size_override("font_size", 10)
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.clip_text = true
	_desc_label.add_theme_color_override("font_color", Color(0.88, 0.90, 0.96))
	_desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_desc_label)

	# Footer tag (AoE / Overwork +20 / Instant)
	_footer_label = Label.new()
	_footer_label.position = Vector2(12, 170)
	_footer_label.size = Vector2(138, 16)
	_footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_footer_label.add_theme_font_size_override("font_size", 10)
	_footer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_footer_label)


func refresh() -> void:
	if card_data == null:
		return
	var cat_color := GameTypes.get_category_color(card_data.category)
	_cost_label.text = str(card_data.cost)
	_cat_label.text = "[%s]" % GameTypes.get_category_name(card_data.category)
	_cat_label.add_theme_color_override("font_color", cat_color)
	_title_label.text = card_data.get_display_title()
	_title_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65) if card_data.upgraded else Color(1.0, 0.96, 0.86))
	_desc_label.text = card_data.description

	# Load real pixel artwork thumbnail!
	var art_path := "res://assets/cards/%s.png" % card_data.icon_type
	if not ResourceLoader.exists(art_path):
		art_path = "res://assets/cards/star.png"
	if ResourceLoader.exists(art_path):
		_art_rect.texture = ResourceLoader.load(art_path)

	if overwork_cast:
		_footer_label.text = "⚡ 과로 +20 발동"
		_footer_label.add_theme_color_override("font_color", Color(0.94, 0.52, 1.0))
	elif card_data.exhaust:
		_footer_label.text = "소멸"
		_footer_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.42))
	elif card_data.target_mode == GameTypes.TargetMode.ENEMY_CELL:
		_footer_label.text = GameTypes.get_aoe_name(card_data.aoe_shape)
		_footer_label.add_theme_color_override("font_color", Color(0.70, 0.84, 0.98))
	else:
		_footer_label.text = "즉시 발동"
		_footer_label.add_theme_color_override("font_color", Color(0.62, 0.92, 0.80))

	_frame_canvas.category = card_data.category
	_frame_canvas.affordable = affordable
	_frame_canvas.overwork = overwork_cast
	_frame_canvas.selected = is_selected
	_frame_canvas.queue_redraw()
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


class _OrnateFrameCanvas extends Control:
	var category: int = GameTypes.CardCategory.MAIN
	var affordable: bool = true
	var overwork: bool = false
	var selected: bool = false

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var cat_col := GameTypes.get_category_color(category)

		var bg_outer := Color(0.08, 0.08, 0.15, 0.98)
		var trim := cat_col
		if category == GameTypes.CardCategory.SUPPORT or category == GameTypes.CardCategory.AWAKENING:
			bg_outer = Color(0.18, 0.13, 0.05, 0.99)
			trim = Color(1.0, 0.84, 0.28)
		elif category == GameTypes.CardCategory.ZONE:
			bg_outer = Color(0.15, 0.08, 0.19, 0.98)
		elif category == GameTypes.CardCategory.ACCIDENT:
			bg_outer = Color(0.19, 0.06, 0.09, 0.98)

		if selected:
			trim = Color(1.0, 0.94, 0.36)
			bg_outer = bg_outer.lightened(0.08)
		elif overwork:
			trim = Color(0.86, 0.38, 1.0)

		# 1. Pixel drop shadow + main card body
		draw_rect(Rect2(3, 4, w - 3, h - 3), Color(0.01, 0.01, 0.03, 0.72), true)
		draw_rect(Rect2(0, 0, w - 2, h - 2), bg_outer, true)

		# 2. Double gothic pixel metal border
		var bw := 3.5 if selected else 2.5
		draw_rect(Rect2(1, 1, w - 4, h - 4), trim, false, bw)
		draw_rect(Rect2(5, 5, w - 12, h - 12), Color(trim.r, trim.g, trim.b, 0.35), false, 1.0)

		# 3. Four ornate pixel corner brackets/rivets
		var rivet_col := Color(1.0, 0.92, 0.56) if (selected or category == GameTypes.CardCategory.SUPPORT) else trim.lightened(0.25)
		for pt in [Vector2(4, 4), Vector2(w - 10, 4), Vector2(4, h - 10), Vector2(w - 10, h - 10)]:
			draw_rect(Rect2(pt.x, pt.y, 4, 4), rivet_col, true)

		# 4. Artwork ornate inner frame (around 13, 27, 136x70)
		draw_rect(Rect2(11, 25, 140, 74), Color(0.02, 0.02, 0.04, 1.0), true)
		draw_rect(Rect2(11, 25, 140, 74), trim.lightened(0.15), false, 2.0)

		# 5. Title plaque strip & lower parchment/dark description well
		draw_rect(Rect2(8, 99, w - 18, 21), Color(0.04, 0.04, 0.09, 0.92), true)
		draw_line(Vector2(10, 120), Vector2(w - 12, 120), Color(trim.r, trim.g, trim.b, 0.65), 1.5)
		draw_rect(Rect2(9, 121, w - 20, 62), Color(0.05, 0.05, 0.10, 0.84), true)

		# 6. Top-left pixel Mana Crystal Diamond (cleanly framed inside card corner)
		var gem_col := Color(0.14, 0.56, 0.88) if affordable else Color(0.58, 0.16, 0.78)
		var cx := 18.0
		var cy := 16.0
		var dia := PackedVector2Array([
			Vector2(cx, cy - 11), Vector2(cx + 11, cy),
			Vector2(cx, cy + 11), Vector2(cx - 11, cy),
		])
		draw_colored_polygon(dia, gem_col)
		draw_polyline(dia + PackedVector2Array([dia[0]]), Color(0.88, 0.98, 1.0), 1.8, false)
