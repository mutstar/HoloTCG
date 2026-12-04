class_name StageArena
extends Control

signal cell_clicked(side: int, grid_pos: Vector2i)
signal cell_hovered(side: int, grid_pos: Vector2i, entered: bool)

const ROW_BOUNDS := [
	Vector2(210.0, 326.0),
	Vector2(334.0, 458.0),
	Vector2(466.0, 598.0),
]
const GAP_X := 10.0

var _backdrop: TextureRect
var _floor_canvas: _FloorCanvas
var _units_layer: Control
var _supporters_layer: Control
var _beam_overlay: _SpotlightBeamLayer
var _popup_layer: Control

var tile_geom: Dictionary = {}
var tile_states: Dictionary = {}
var unit_nodes: Dictionary = {}
var supporter_nodes: Dictionary = {}   # member_id -> _PaimonSupporterNode

var _hovered_key: String = ""
var _hovered_side: int = -1
var _hovered_pos: Vector2i = Vector2i(-1, -1)
var _anim_time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_layers()
	_compute_geometry()
	gui_input.connect(_on_gui_input)
	mouse_exited.connect(_on_mouse_exited)


func _process(delta: float) -> void:
	_anim_time += delta
	if _floor_canvas != null:
		_floor_canvas.anim_time = _anim_time
		_floor_canvas.queue_redraw()
	if _beam_overlay != null:
		_beam_overlay.anim_time = _anim_time
		_beam_overlay.queue_redraw()


func _build_layers() -> void:
	_backdrop = TextureRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/bg/neon_stage_bg.png"):
		_backdrop.texture = ResourceLoader.load("res://assets/bg/neon_stage_bg.png")
	add_child(_backdrop)

	_floor_canvas = _FloorCanvas.new()
	_floor_canvas.arena = self
	_floor_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_floor_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_floor_canvas)

	_units_layer = Control.new()
	_units_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_units_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_units_layer)

	_supporters_layer = Control.new()
	_supporters_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_supporters_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_supporters_layer)

	_beam_overlay = _SpotlightBeamLayer.new()
	_beam_overlay.arena = self
	_beam_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_beam_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_beam_overlay)

	_popup_layer = Control.new()
	_popup_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_popup_layer)


func _compute_geometry() -> void:
	tile_geom.clear()
	var y_min: float = ROW_BOUNDS[0].x
	var y_max: float = ROW_BOUNDS[2].y

	for side in [GameTypes.Side.ALLY, GameTypes.Side.ENEMY]:
		for row in range(3):
			var y_top: float = ROW_BOUNDS[row].x
			var y_bot: float = ROW_BOUNDS[row].y
			var t_top: float = (y_top - y_min) / (y_max - y_min)
			var t_bot: float = (y_bot - y_min) / (y_max - y_min)

			var ally_outer_top: float = lerpf(150.0, 74.0, t_top)
			var ally_outer_bot: float = lerpf(150.0, 74.0, t_bot)
			var ally_inner: float = 762.0

			var enemy_inner: float = 838.0
			var enemy_outer_top: float = lerpf(1450.0, 1526.0, t_top)
			var enemy_outer_bot: float = lerpf(1450.0, 1526.0, t_bot)

			for screen_col in range(3):
				var logical_col: int = (2 - screen_col) if side == GameTypes.Side.ALLY else screen_col
				var u0: float = float(screen_col) / 3.0
				var u1: float = float(screen_col + 1) / 3.0

				var x_tl: float
				var x_tr: float
				var x_bl: float
				var x_br: float
				if side == GameTypes.Side.ALLY:
					x_tl = lerpf(ally_outer_top, ally_inner, u0) + GAP_X * 0.5
					x_tr = lerpf(ally_outer_top, ally_inner, u1) - GAP_X * 0.5
					x_bl = lerpf(ally_outer_bot, ally_inner, u0) + GAP_X * 0.5
					x_br = lerpf(ally_outer_bot, ally_inner, u1) - GAP_X * 0.5
				else:
					x_tl = lerpf(enemy_inner, enemy_outer_top, u0) + GAP_X * 0.5
					x_tr = lerpf(enemy_inner, enemy_outer_top, u1) - GAP_X * 0.5
					x_bl = lerpf(enemy_inner, enemy_outer_bot, u0) + GAP_X * 0.5
					x_br = lerpf(enemy_inner, enemy_outer_bot, u1) - GAP_X * 0.5

				var quad := PackedVector2Array([
					Vector2(x_tl, y_top),
					Vector2(x_tr, y_top),
					Vector2(x_br, y_bot),
					Vector2(x_bl, y_bot),
				])
				var center := (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25
				var foot := Vector2(center.x, lerpf(y_top, y_bot, 0.56))
				var key := _cell_key(side, Vector2i(logical_col, row))
				tile_geom[key] = {
					"quad": quad,
					"center": center,
					"foot": foot,
					"width": absf(x_br - x_bl),
				}
				if not tile_states.has(key):
					tile_states[key] = {
						"side": side,
						"pos": Vector2i(logical_col, row),
						"tile_type": GameTypes.TileType.NORMAL,
						"danger": false,
						"selected": false,
						"valid": false,
						"aoe": false,
						"heal_aoe": false,
					}


static func _cell_key(side: int, pos: Vector2i) -> String:
	return "%d_%d_%d" % [side, pos.x, pos.y]


func sync_from_engine(engine: BattleEngine, animate_moves: bool = true) -> void:
	var telegraphed := engine.get_telegraphed_ally_cells()
	for side in [GameTypes.Side.ALLY, GameTypes.Side.ENEMY]:
		for col in range(3):
			for row in range(3):
				var pos := Vector2i(col, row)
				var key := _cell_key(side, pos)
				var st: Dictionary = tile_states[key]
				st["tile_type"] = engine.grid.get_tile_type(side, pos)
				st["danger"] = (side == GameTypes.Side.ALLY and telegraphed.has(pos))
				st["falling_light"] = engine.grid.has_falling_light(side, pos)
				st["occupied"] = (engine.grid.get_unit_at(side, pos) != null)

	var active_uids: Dictionary = {}
	var all_units: Array = []
	for a in engine.grid.allies:
		all_units.append(a)
	for e in engine.grid.enemies:
		all_units.append(e)

	all_units.sort_custom(func(a: UnitState, b: UnitState) -> bool:
		return a.grid_pos.y < b.grid_pos.y
	)

	var idx := 0
	for u in all_units:
		var unit: UnitState = u
		active_uids[unit.uid] = true
		var node: StageUnitNode
		if unit_nodes.has(unit.uid):
			node = unit_nodes[unit.uid]
		else:
			node = StageUnitNode.new()
			_units_layer.add_child(node)
			node.setup_unit(unit, float(idx) * 1.15)
			unit_nodes[unit.uid] = node
		node.refresh()
		var key := _cell_key(unit.side, unit.grid_pos)
		if tile_geom.has(key):
			node.place_at_foot(tile_geom[key]["foot"], animate_moves)
		node.z_index = 10 + unit.grid_pos.y * 5
		idx += 1

	for uid in unit_nodes.keys():
		if not active_uids.has(uid):
			var old_n: StageUnitNode = unit_nodes[uid]
			old_n.queue_free()
			unit_nodes.erase(uid)

	# Sync floating Paimon supporters hovering behind/above the Main Hero!
	_sync_paimon_supporters(engine, animate_moves)

	_floor_canvas.queue_redraw()
	_beam_overlay.queue_redraw()


func _sync_paimon_supporters(engine: BattleEngine, animate_moves: bool) -> void:
	if engine.hero == null:
		return
	var active_sids: Dictionary = {}
	var hero_key := _cell_key(GameTypes.Side.ALLY, engine.hero.grid_pos)
	var hero_foot: Vector2 = tile_geom[hero_key]["foot"] if tile_geom.has(hero_key) else Vector2(400, 380)

	# Single Paimon Supporter hovering cleanly behind/above hero's left shoulder!
	var offsets := [
		Vector2(-162.0, -238.0),
	]

	for i in range(engine.supporters.size()):
		var sup: MemberData = engine.supporters[i]
		active_sids[sup.id] = true
		var snode: _PaimonSupporterNode
		if supporter_nodes.has(sup.id):
			snode = supporter_nodes[sup.id]
		else:
			snode = _PaimonSupporterNode.new()
			_supporters_layer.add_child(snode)
			snode.setup_supporter(sup, float(i) * 1.9)
			supporter_nodes[sup.id] = snode

		var off: Vector2 = offsets[i % offsets.size()]
		var target := Vector2(clampf(hero_foot.x + off.x, 18.0, 640.0), clampf(hero_foot.y + off.y, 26.0, 390.0))
		snode.set_anchor_target(target, animate_moves)

	for sid in supporter_nodes.keys():
		if not active_sids.has(sid):
			var old_s: _PaimonSupporterNode = supporter_nodes[sid]
			old_s.queue_free()
			supporter_nodes.erase(sid)


func play_supporter_swoop(sup_id: String) -> void:
	if supporter_nodes.has(sup_id):
		supporter_nodes[sup_id].play_swoop()


func clear_highlights() -> void:
	for st in tile_states.values():
		st["selected"] = false
		st["valid"] = false
		st["aoe"] = false
		st["heal_aoe"] = false
	for node in unit_nodes.values():
		node.set_selected_glow(false)
	_floor_canvas.queue_redraw()


func set_cell_highlight(side: int, pos: Vector2i, selected: bool, valid: bool, aoe: bool, heal_aoe: bool = false) -> void:
	var key := _cell_key(side, pos)
	if tile_states.has(key):
		var st: Dictionary = tile_states[key]
		st["selected"] = selected
		st["valid"] = valid
		st["aoe"] = aoe
		st["heal_aoe"] = heal_aoe
	for node in unit_nodes.values():
		if node.unit != null and node.unit.side == side and node.unit.grid_pos == pos:
			node.set_selected_glow(selected)
	_floor_canvas.queue_redraw()


func play_unit_lunge(uid: String, toward_right: bool) -> void:
	if unit_nodes.has(uid):
		unit_nodes[uid].play_lunge(toward_right)


func play_unit_hit(side: int, pos: Vector2i) -> void:
	for node in unit_nodes.values():
		if node.unit != null and node.unit.is_alive() and node.unit.side == side and node.unit.grid_pos == pos:
			node.play_hit_flash()


func spawn_popup(side: int, pos: Vector2i, text: String, color: Color, offset_idx: int = 0) -> void:
	var key := _cell_key(side, pos)
	if not tile_geom.has(key):
		return
	var foot: Vector2 = tile_geom[key]["foot"]
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 21)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.04))
	lbl.add_theme_constant_override("outline_size", 6)
	lbl.z_index = 60
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_layer.add_child(lbl)
	lbl.position = Vector2(foot.x - 45.0, foot.y - 125.0 - float(offset_idx) * 24.0)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 48.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.95).set_delay(0.28)
	tw.chain().tween_callback(lbl.queue_free)


func _hit_test(local_pos: Vector2) -> Dictionary:
	for key in tile_geom.keys():
		var quad: PackedVector2Array = tile_geom[key]["quad"]
		if Geometry2D.is_point_in_polygon(local_pos, quad):
			var st: Dictionary = tile_states[key]
			return {"hit": true, "key": key, "side": int(st["side"]), "pos": st["pos"]}
	return {"hit": false}


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hit := _hit_test(event.position)
		if hit["hit"]:
			if _hovered_key != String(hit["key"]):
				if _hovered_key != "":
					cell_hovered.emit(_hovered_side, _hovered_pos, false)
				_hovered_key = String(hit["key"])
				_hovered_side = int(hit["side"])
				_hovered_pos = hit["pos"]
				cell_hovered.emit(_hovered_side, _hovered_pos, true)
				_floor_canvas.queue_redraw()
		else:
			if _hovered_key != "":
				cell_hovered.emit(_hovered_side, _hovered_pos, false)
				_hovered_key = ""
				_hovered_side = -1
				_hovered_pos = Vector2i(-1, -1)
				_floor_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := _hit_test(event.position)
		if hit["hit"]:
			cell_clicked.emit(int(hit["side"]), hit["pos"])


func _on_mouse_exited() -> void:
	if _hovered_key != "":
		cell_hovered.emit(_hovered_side, _hovered_pos, false)
		_hovered_key = ""
		_hovered_side = -1
		_hovered_pos = Vector2i(-1, -1)
		_floor_canvas.queue_redraw()


class _PaimonSupporterNode extends Control:
	var supporter: MemberData = null
	var anchor_pos: Vector2 = Vector2.ZERO
	var phase: float = 0.0
	var _sprite: TextureRect
	var _tag: Label
	var _swooping: bool = false

	func _init() -> void:
		size = Vector2(138, 152)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 35

	func _ready() -> void:
		_sprite = TextureRect.new()
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_sprite.size = Vector2(118, 122)
		_sprite.position = Vector2(10, 4)
		_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_sprite)

		_tag = Label.new()
		_tag.position = Vector2(0, 128)
		_tag.size = Vector2(138, 22)
		_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tag.add_theme_font_size_override("font_size", 12)
		_tag.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.05))
		_tag.add_theme_constant_override("outline_size", 4)
		_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_tag)

	func setup_supporter(p_sup: MemberData, p_phase: float) -> void:
		supporter = p_sup
		phase = p_phase
		if ResourceLoader.exists(supporter.portrait_path):
			_sprite.texture = ResourceLoader.load(supporter.portrait_path)
		_tag.text = "★ " + supporter.short_name
		_tag.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
		queue_redraw()

	func set_anchor_target(pos: Vector2, animate: bool) -> void:
		anchor_pos = pos
		if animate:
			var tw := create_tween()
			tw.tween_property(self, "position", anchor_pos, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		else:
			position = anchor_pos

	func play_swoop() -> void:
		_swooping = true
		var tw := create_tween()
		tw.tween_property(self, "position", anchor_pos + Vector2(210.0, 20.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector2(1.28, 1.28), 0.12)
		tw.tween_property(self, "scale", Vector2.ONE, 0.16)
		tw.tween_property(self, "position", anchor_pos, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func() -> void: _swooping = false)

	func _process(delta: float) -> void:
		phase += delta * 2.6
		if not _swooping and _sprite != null:
			_sprite.position.x = 9.0 + cos(phase * 0.7) * 5.0
			_sprite.position.y = 4.0 + sin(phase * 1.4) * 7.5
		queue_redraw()

	func _draw() -> void:
		# Soft golden fairy aura behind floating Paimon supporter!
		var glow_pos := Vector2(69.0 + cos(phase * 0.7) * 5.0, 68.0 + sin(phase * 1.4) * 7.5)
		var pulse := 0.5 + 0.5 * sin(phase * 2.0)
		draw_circle(glow_pos, 48.0 + pulse * 5.0, Color(1.0, 0.86, 0.35, 0.16 + 0.06 * pulse))
		draw_arc(glow_pos, 51.0 + pulse * 4.0, 0.0, TAU, 28, Color(1.0, 0.90, 0.45, 0.35), 1.8, true)


class _FloorCanvas extends Control:
	var arena: StageArena = null
	var anim_time: float = 0.0

	func _draw() -> void:
		if arena == null:
			return
		var pulse := 0.5 + 0.5 * sin(anim_time * 4.8)

		for key in arena.tile_geom.keys():
			var geom: Dictionary = arena.tile_geom[key]
			var st: Dictionary = arena.tile_states[key]
			var quad: PackedVector2Array = geom["quad"]
			var center: Vector2 = geom["center"]
			var side: int = int(st["side"])
			var ttype: int = int(st["tile_type"])

			var fill := Color(0.06, 0.11, 0.22, 0.72) if side == GameTypes.Side.ALLY else Color(0.16, 0.07, 0.18, 0.72)
			var border := Color(0.24, 0.78, 0.96, 0.88) if side == GameTypes.Side.ALLY else Color(0.76, 0.24, 0.62, 0.85)
			var bw := 2.5

			if ttype == GameTypes.TileType.SPOTLIGHT:
				fill = Color(0.32, 0.22, 0.14, 0.82)
				border = Color(1.0, 0.85, 0.35, 1.0)
				bw = 3.5
			elif ttype == GameTypes.TileType.HAZARD:
				fill = Color(0.28, 0.10, 0.06, 0.82)
				border = Color(1.0, 0.45, 0.16, 0.95)
				bw = 3.0

			if bool(st.get("falling_light", false)):
				fill = fill.lerp(Color(0.58, 0.36, 0.06, 0.88), 0.42 + 0.16 * pulse)
				border = Color(1.0, 0.84, 0.22, 1.0)
				bw = 4.0

			if bool(st["danger"]):
				fill = fill.lerp(Color(0.52, 0.07, 0.14, 0.88), 0.42 + 0.18 * pulse)
				border = Color(1.0, 0.22, 0.30, 0.92 + 0.08 * pulse)
				bw = 4.0

			if bool(st["valid"]):
				fill = fill.lerp(Color(0.14, 0.36, 0.52, 0.85), 0.35)
				border = Color(0.45, 0.96, 1.0, 1.0)
				bw = 3.5

			if bool(st["selected"]):
				fill = fill.lerp(Color(0.34, 0.30, 0.12, 0.90), 0.45)
				border = Color(1.0, 0.90, 0.32, 1.0)
				bw = 4.5

			if bool(st["aoe"]):
				if bool(st["heal_aoe"]):
					fill = Color(0.14, 0.58, 0.34, 0.78)
					border = Color(0.45, 1.0, 0.65, 1.0)
				else:
					fill = Color(0.76, 0.30, 0.10, 0.78)
					border = Color(1.0, 0.80, 0.24, 1.0)
				bw = 4.5

			if key == arena._hovered_key:
				fill = fill.lightened(0.12)

			draw_colored_polygon(quad, fill)
			# High-tech LED concert stage panel detailing (inner bevel + sub-seams + corner brackets!)
			var inner_quad := PackedVector2Array([
				quad[0].lerp(center, 0.10),
				quad[1].lerp(center, 0.10),
				quad[2].lerp(center, 0.10),
				quad[3].lerp(center, 0.10),
			])
			draw_colored_polygon(inner_quad, fill.lightened(0.06))
			var inner_loop := PackedVector2Array([inner_quad[0], inner_quad[1], inner_quad[2], inner_quad[3], inner_quad[0]])
			draw_polyline(inner_loop, Color(border.r, border.g, border.b, 0.35), 1.2, false)
			# Subtle stage panel cross-seams
			var m_top := (inner_quad[0] + inner_quad[1]) * 0.5
			var m_bot := (inner_quad[2] + inner_quad[3]) * 0.5
			var m_left := (inner_quad[0] + inner_quad[3]) * 0.5
			var m_right := (inner_quad[1] + inner_quad[2]) * 0.5
			draw_line(m_top, m_bot, Color(border.r, border.g, border.b, 0.16), 1.0)
			draw_line(m_left, m_right, Color(border.r, border.g, border.b, 0.16), 1.0)
			# Glowing outer border + bright corner rivets
			var loop := PackedVector2Array([quad[0], quad[1], quad[2], quad[3], quad[0]])
			draw_polyline(loop, border, bw, false)
			var corner_col := border.lightened(0.32)
			for ci in range(4):
				var p_cur: Vector2 = quad[ci]
				var p_next: Vector2 = quad[(ci + 1) % 4]
				var p_prev: Vector2 = quad[(ci + 3) % 4]
				draw_line(p_cur, p_cur.lerp(p_next, 0.16), corner_col, bw + 1.0)
				draw_line(p_cur, p_cur.lerp(p_prev, 0.16), corner_col, bw + 1.0)

			if ttype == GameTypes.TileType.SPOTLIGHT:
				draw_set_transform(center, 0.0, Vector2(1.0, 0.42))
				draw_circle(Vector2.ZERO, float(geom["width"]) * 0.36, Color(1.0, 0.92, 0.45, 0.28 + 0.08 * pulse))
				draw_circle(Vector2.ZERO, float(geom["width"]) * 0.22, Color(1.0, 0.98, 0.78, 0.38))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

			if ttype == GameTypes.TileType.HAZARD:
				var f1 := sin(anim_time * 9.0 + center.x) * 4.0
				var f2 := cos(anim_time * 11.0 + center.y) * 4.0
				_draw_pixel_flame(center + Vector2(-24, 6 + f1 * 0.4), 1.0)
				_draw_pixel_flame(center + Vector2(18, 2 + f2 * 0.4), 0.85)
				_draw_pixel_flame(center + Vector2(-2, 16 - f1 * 0.3), 0.75)

			if bool(st["danger"]) and not bool(st.get("occupied", false)):
				var exc_col := Color(1.0, 0.28, 0.34, 0.78 + 0.22 * pulse)
				draw_rect(Rect2(center.x - 5, center.y - 26, 10, 30), exc_col, true)
				draw_rect(Rect2(center.x - 5, center.y + 10, 10, 10), exc_col, true)

			# Into the Breach style target reticle for Falling Overhead Stage Light!
			if bool(st.get("falling_light", false)):
				var ret_col := Color(1.0, 0.88, 0.22, 0.82 + 0.18 * pulse)
				draw_set_transform(center, 0.0, Vector2(1.0, 0.48))
				draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 24, ret_col, 3.0, false)
				draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 20, Color(1.0, 0.48, 0.14, 0.9), 2.5, false)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				draw_line(center + Vector2(-42, 0), center + Vector2(42, 0), ret_col, 2.0)
				draw_line(center + Vector2(0, -20), center + Vector2(0, 20), ret_col, 2.0)

	func _draw_pixel_flame(pos: Vector2, sc: float) -> void:
		draw_rect(Rect2(pos.x - 10 * sc, pos.y - 8 * sc, 20 * sc, 16 * sc), Color(1.0, 0.36, 0.10, 0.85), true)
		draw_rect(Rect2(pos.x - 6 * sc, pos.y - 18 * sc, 12 * sc, 14 * sc), Color(1.0, 0.65, 0.14, 0.90), true)
		draw_rect(Rect2(pos.x - 3 * sc, pos.y - 12 * sc, 6 * sc, 10 * sc), Color(1.0, 0.95, 0.55, 0.95), true)


class _SpotlightBeamLayer extends Control:
	var arena: StageArena = null
	var anim_time: float = 0.0

	func _draw() -> void:
		if arena == null:
			return
		var pulse := 0.5 + 0.5 * sin(anim_time * 3.0)
		for key in arena.tile_geom.keys():
			var st: Dictionary = arena.tile_states[key]
			var geom: Dictionary = arena.tile_geom[key]
			var center: Vector2 = geom["center"]

			# 1. Roaming Spotlight volumetric overhead beam
			if int(st["tile_type"]) == GameTypes.TileType.SPOTLIGHT:
				var half_w := float(geom["width"]) * 0.34
				var top_w := half_w * 0.52
				var outer := PackedVector2Array([
					Vector2(center.x - top_w, 0.0),
					Vector2(center.x + top_w, 0.0),
					Vector2(center.x + half_w, center.y + 12.0),
					Vector2(center.x - half_w, center.y + 12.0),
				])
				draw_colored_polygon(outer, Color(1.0, 0.32, 0.78, 0.11 + 0.03 * pulse))
				var inner := PackedVector2Array([
					Vector2(center.x - top_w * 0.55, 0.0),
					Vector2(center.x + top_w * 0.55, 0.0),
					Vector2(center.x + half_w * 0.55, center.y + 8.0),
					Vector2(center.x - half_w * 0.55, center.y + 8.0),
				])
				draw_colored_polygon(inner, Color(1.0, 0.92, 0.48, 0.14 + 0.04 * pulse))

			# 2. Into the Breach style dangling overhead stage light rig about to crash!
			if bool(st.get("falling_light", false)):
				var sway := sin(anim_time * 7.5 + center.x) * 7.0
				var rig_y := 64.0
				var rig_pos := Vector2(center.x + sway, rig_y)
				# Sparking snapping cable from ceiling
				draw_line(Vector2(center.x, 0.0), rig_pos, Color(0.65, 0.68, 0.78, 0.85), 2.0)
				# Metallic pixel stage spotlight canister + instant Into-the-Breach '18 피해' badge!
				draw_rect(Rect2(rig_pos.x - 18, rig_pos.y - 10, 36, 20), Color(0.24, 0.22, 0.32), true)
				draw_rect(Rect2(rig_pos.x - 18, rig_pos.y - 10, 36, 20), Color(1.0, 0.84, 0.24), false, 2.5)
				draw_rect(Rect2(rig_pos.x - 12, rig_pos.y + 8, 24, 7), Color(1.0, 0.95, 0.45), true)
				var is_ally_light: bool = (int(st["side"]) == GameTypes.Side.ALLY)
				var badge_x := (rig_pos.x - 88.0) if is_ally_light else (rig_pos.x + 22.0)
				var badge_rect := Rect2(badge_x, rig_pos.y - 11, 66, 22)
				draw_rect(badge_rect, Color(0.10, 0.08, 0.16, 0.92), true)
				draw_rect(badge_rect, Color(1.0, 0.84, 0.24, 0.95), false, 2.0)
				var fnt: Font = get_theme_default_font()
				if fnt != null:
					draw_string(fnt, Vector2(badge_rect.position.x + 6, badge_rect.position.y + 15), "💡18피해", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.92, 0.42))
				# Dashed amber trajectory line + downward falling warning chevrons!
				var drop_phase := fmod(anim_time * 90.0, 34.0)
				for k in range(3):
					var cy := rig_y + 28.0 + float(k) * 44.0 + drop_phase * 0.6
					if cy < center.y - 26.0:
						var chev := PackedVector2Array([
							Vector2(center.x - 11, cy),
							Vector2(center.x + 11, cy),
							Vector2(center.x, cy + 12),
						])
						draw_colored_polygon(chev, Color(1.0, 0.78, 0.18, 0.75))
