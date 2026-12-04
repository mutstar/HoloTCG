class_name StageUnitNode
extends Control

var unit: UnitState = null
var base_foot_pos: Vector2 = Vector2.ZERO
var bob_phase: float = 0.0
var is_selected_actor: bool = false

var _shadow_node: Control
var _sprite_rect: TextureRect
var _tex_idle: Texture2D = null
var _tex_idle2: Texture2D = null
var _tex_attack: Texture2D = null
var _tex_hit: Texture2D = null
var _tex_skill: Texture2D = null
var _action_busy: bool = false
var _base_sprite_pos: Vector2 = Vector2.ZERO

# Native Godot 4 3D (.glb) Character Viewport (auto-enabled when res://assets/models/<id>.glb exists!)
var _vp_container: SubViewportContainer = null
var _vp_3d: SubViewport = null
var _model_pivot: Node3D = null
var _anim_3d: AnimationPlayer = null
var _using_3d: bool = false
var _base_yaw_deg: float = 52.0

var _intent_panel: PanelContainer
var _intent_label: Label
var _hud_box: VBoxContainer
var _name_row: HBoxContainer
var _name_label: Label
var _block_label: Label
var _hp_bar: ProgressBar
var _hp_text: Label
var _stress_row: HBoxContainer
var _stress_pips: Array = []
var _stress_text: Label
var _status_label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(226, 286)


func _ready() -> void:
	_build_ui()


func _process(delta: float) -> void:
	if unit == null or not unit.is_alive():
		return
	bob_phase += delta * 3.4

	if _using_3d and _model_pivot != null:
		if not _action_busy:
			_model_pivot.rotation_degrees.y = _base_yaw_deg + sin(bob_phase * 0.55) * 6.5
			var s_y := 1.0 + sin(bob_phase) * 0.022
			_model_pivot.scale = Vector3(1.0, s_y, 1.0)
		return

	if _sprite_rect == null or _action_busy:
		return

	# Grounded feet-planted breathing (squash & stretch + gentle stance sway — NOT stiff floating!)
	var breath := sin(bob_phase)
	var sway := sin(bob_phase * 0.5)
	_sprite_rect.position = _base_sprite_pos
	_sprite_rect.scale = Vector2(1.0 - breath * 0.022, 1.0 + breath * 0.032)
	_sprite_rect.rotation = sway * 0.018

	# Optional 2-frame idle breathing texture swap if <id>_idle2.png exists!
	if _tex_idle2 != null and _tex_idle != null:
		_sprite_rect.texture = _tex_idle2 if breath > 0.35 else _tex_idle


func _build_ui() -> void:
	_shadow_node = _FloorShadow.new()
	_shadow_node.position = Vector2(53, 200)
	_shadow_node.size = Vector2(120, 26)
	_shadow_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shadow_node)

	_sprite_rect = TextureRect.new()
	_sprite_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite_rect.size = Vector2(210, 206)
	_sprite_rect.position = Vector2(8, 10)
	_sprite_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sprite_rect)

	_intent_panel = PanelContainer.new()
	_intent_panel.visible = false
	_intent_panel.position = Vector2(37, -14)
	_intent_panel.custom_minimum_size = Vector2(152, 22)
	_intent_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intent_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.24, 0.06, 0.12, 0.94), Color(1.0, 0.36, 0.48, 0.95), 2, 4, 6, 2))
	add_child(_intent_panel)

	_intent_label = Label.new()
	_intent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intent_label.add_theme_font_size_override("font_size", 11)
	_intent_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.72))
	_intent_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intent_panel.add_child(_intent_label)

	_hud_box = VBoxContainer.new()
	_hud_box.position = Vector2(36, 214)
	_hud_box.size = Vector2(154, 70)
	_hud_box.add_theme_constant_override("separation", 2)
	_hud_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_box)

	_name_row = HBoxContainer.new()
	_name_row.add_theme_constant_override("separation", 4)
	_name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_box.add_child(_name_row)

	_name_label = Label.new()
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_label.add_theme_font_size_override("font_size", 13)
	_name_label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	_name_label.add_theme_constant_override("outline_size", 4)
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_row.add_child(_name_label)

	_block_label = Label.new()
	_block_label.add_theme_font_size_override("font_size", 12)
	_block_label.add_theme_color_override("font_color", Color(0.42, 0.92, 1.0))
	_block_label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	_block_label.add_theme_constant_override("outline_size", 4)
	_block_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_row.add_child(_block_label)

	var hp_wrap := Control.new()
	hp_wrap.custom_minimum_size = Vector2(148, 14)
	hp_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_box.add_child(hp_wrap)

	_hp_bar = ProgressBar.new()
	_hp_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_bar.show_percentage = false
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_wrap.add_child(_hp_bar)

	_hp_text = Label.new()
	_hp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_text.add_theme_font_size_override("font_size", 10)
	_hp_text.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04))
	_hp_text.add_theme_constant_override("outline_size", 3)
	_hp_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_wrap.add_child(_hp_text)

	_stress_row = HBoxContainer.new()
	_stress_row.add_theme_constant_override("separation", 2)
	_stress_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_box.add_child(_stress_row)

	_stress_pips.clear()
	for _i in range(10):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(0, 7)
		pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip.color = Color(0.14, 0.12, 0.20)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stress_row.add_child(pip)
		_stress_pips.append(pip)

	_stress_text = Label.new()
	_stress_text.add_theme_font_size_override("font_size", 10)
	_stress_text.add_theme_color_override("font_color", Color(0.86, 0.68, 1.0))
	_stress_text.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	_stress_text.add_theme_constant_override("outline_size", 3)
	_stress_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stress_row.add_child(_stress_text)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 11)
	_status_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.55))
	_status_label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	_status_label.add_theme_constant_override("outline_size", 3)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_box.add_child(_status_label)


func _load_optional_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var t := ResourceLoader.load(path)
		if t is Texture2D:
			return t
	return null


func setup_unit(p_unit: UnitState, phase_offset: float = 0.0) -> void:
	unit = p_unit
	bob_phase = phase_offset
	if _sprite_rect == null:
		return

	var char_id := ""
	if unit.side == GameTypes.Side.ALLY and unit.member_data != null:
		char_id = unit.member_data.id
	elif unit.side == GameTypes.Side.ENEMY and unit.enemy_data != null:
		char_id = unit.enemy_data.id

	# Main hero stands big, bold, and heroic (Darkest Dungeon / Disgaea visual stature!)
	var sprite_h := 200.0
	var sprite_w := 210.0
	if unit.side == GameTypes.Side.ALLY and unit.member_data != null:
		if char_id == "pekora":
			sprite_h = 220.0
			sprite_w = 212.0
		elif char_id == "marine":
			sprite_h = 210.0
			sprite_w = 216.0
	elif unit.side == GameTypes.Side.ENEMY and unit.enemy_data != null:
		if unit.enemy_data.is_boss:
			sprite_h = 222.0
			sprite_w = 222.0
		elif char_id == "fanbot":
			sprite_h = 142.0
			sprite_w = 156.0
		elif char_id == "drone" or char_id == "shadow":
			sprite_h = 148.0
			sprite_w = 172.0
		else:
			sprite_h = 184.0
			sprite_w = 190.0

	_sprite_rect.size = Vector2(sprite_w, sprite_h)
	_base_sprite_pos = Vector2((size.x - sprite_w) * 0.5, 216.0 - sprite_h)
	_sprite_rect.position = _base_sprite_pos
	_sprite_rect.pivot_offset = Vector2(sprite_w * 0.5, sprite_h)
	_intent_panel.position.y = _base_sprite_pos.y - 24.0

	# Check for native 3D .glb model first (res://assets/models/<id>.glb)!
	_using_3d = false
	var glb_path := "res://assets/models/%s.glb" % char_id
	if char_id != "" and ResourceLoader.exists(glb_path):
		_using_3d = _setup_3d_model(glb_path, sprite_w, sprite_h, unit.side == GameTypes.Side.ALLY)

	if _using_3d:
		_sprite_rect.visible = false
	else:
		_sprite_rect.visible = true
		var path := unit.get_portrait_path()
		_tex_idle = _load_optional_tex(path)
		_sprite_rect.texture = _tex_idle
		if char_id != "":
			_tex_idle2 = _load_optional_tex("res://assets/sprites/anim/%s_idle2.png" % char_id)
			_tex_attack = _load_optional_tex("res://assets/sprites/anim/%s_attack.png" % char_id)
			_tex_hit = _load_optional_tex("res://assets/sprites/anim/%s_hit.png" % char_id)
			_tex_skill = _load_optional_tex("res://assets/sprites/anim/%s_skill.png" % char_id)

	var fill_col := Color(0.24, 0.86, 0.42) if unit.side == GameTypes.Side.ALLY else Color(0.90, 0.22, 0.28)
	_hp_bar.add_theme_stylebox_override("background", UITheme.make_box(Color(0.08, 0.06, 0.12, 0.95), Color(0.02, 0.02, 0.04), 2, 2, 0, 0))
	_hp_bar.add_theme_stylebox_override("fill", UITheme.make_box(fill_col, Color.TRANSPARENT, 0, 2, 0, 0))

	refresh()


func _setup_3d_model(glb_path: String, w: float, h: float, face_right: bool) -> bool:
	var packed := ResourceLoader.load(glb_path)
	if not (packed is PackedScene):
		return false
	var model_inst := (packed as PackedScene).instantiate()
	if not (model_inst is Node3D):
		return false

	if _vp_container != null:
		_vp_container.queue_free()

	_vp_container = SubViewportContainer.new()
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp_container.size = Vector2(w + 24.0, h + 24.0)
	_vp_container.position = Vector2((size.x - (w + 24.0)) * 0.5, 224.0 - (h + 24.0))
	add_child(_vp_container)
	move_child(_vp_container, 1)

	_vp_3d = SubViewport.new()
	_vp_3d.own_world_3d = true
	_vp_3d.transparent_bg = true
	_vp_3d.msaa_3d = Viewport.MSAA_4X
	_vp_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_vp_3d)

	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.92, 0.90, 1.0)
	env.ambient_light_energy = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	_vp_3d.add_child(we)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-34.0, 28.0 if face_right else -28.0, 0.0)
	key_light.light_energy = 1.35
	_vp_3d.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(-18.0, -145.0, 0.0)
	rim_light.light_color = Color(0.75, 0.88, 1.0)
	rim_light.light_energy = 0.75
	_vp_3d.add_child(rim_light)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.08, 3.25)
	cam.fov = 34.0
	cam.look_at(Vector3(0.0, 0.95, 0.0), Vector3.UP)
	_vp_3d.add_child(cam)

	_model_pivot = Node3D.new()
	_base_yaw_deg = 44.0 if face_right else -44.0
	_model_pivot.rotation_degrees.y = _base_yaw_deg
	_vp_3d.add_child(_model_pivot)

	var holder := Node3D.new()
	_model_pivot.add_child(holder)
	holder.add_child(model_inst)

	# Auto-fit arbitrary GLB mesh scale & ground feet at y = 0
	var bounds := _compute_merged_aabb(model_inst)
	if bounds.size.y > 0.001:
		var norm_scale := 1.88 / bounds.size.y
		holder.scale = Vector3.ONE * norm_scale
		holder.position = Vector3(
			-(bounds.position.x + bounds.size.x * 0.5) * norm_scale,
			-bounds.position.y * norm_scale,
			-(bounds.position.z + bounds.size.z * 0.5) * norm_scale
		)

	_anim_3d = _find_animation_player(model_inst)
	_play_3d_anim_matching("idle")
	return true


func _compute_merged_aabb(node: Node) -> AABB:
	var result := AABB()
	var has_any := false
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node
		if mi.mesh != null:
			result = mi.get_aabb()
			has_any = true
	for child in node.get_children():
		var sub := _compute_merged_aabb(child)
		if sub.size.length_squared() > 0.0001:
			if has_any:
				result = result.merge(sub)
			else:
				result = sub
				has_any = true
	return result


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


func _play_3d_anim_matching(keyword: String) -> void:
	if _anim_3d == null:
		return
	var names: PackedStringArray = _anim_3d.get_animation_list()
	for anim_name in names:
		if String(anim_name).to_lower().contains(keyword):
			_anim_3d.play(anim_name)
			return
	if keyword == "idle" and names.size() > 0:
		_anim_3d.play(names[0])


func place_at_foot(foot_pos: Vector2, animate: bool = false) -> void:
	base_foot_pos = foot_pos
	var target_pos := Vector2(foot_pos.x - size.x * 0.5, foot_pos.y - 216.0)
	if animate and position.distance_to(target_pos) > 2.0:
		var tw := create_tween()
		tw.tween_property(self, "position", target_pos, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		position = target_pos


func refresh() -> void:
	if unit == null or _name_label == null:
		return
	visible = unit.is_alive()
	if not visible:
		return

	_name_label.text = unit.short_name
	_name_label.add_theme_color_override("font_color", unit.get_accent_color())
	_block_label.text = ("🛡%d" % unit.block) if unit.block > 0 else ""

	_hp_bar.max_value = unit.max_hp
	_hp_bar.value = unit.hp
	_hp_text.text = "%d / %d" % [unit.hp, unit.max_hp]

	var tags: Array = []
	if unit.side == GameTypes.Side.ALLY:
		_intent_panel.visible = false
		_stress_row.visible = true
		var filled := int(floor(float(unit.stress) / 10.0))
		for i in range(10):
			var pip: ColorRect = _stress_pips[i]
			if i < filled:
				if unit.resolve_state == GameTypes.ResolveState.VIRTUOUS:
					pip.color = Color(1.0, 0.88, 0.30)
				elif unit.stress >= 70 or unit.resolve_state == GameTypes.ResolveState.AFFLICTED:
					pip.color = Color(0.96, 0.22, 0.48)
				else:
					pip.color = Color(0.76, 0.45, 0.98)
			else:
				pip.color = Color(0.14, 0.12, 0.22)
		_stress_text.text = str(unit.stress)

		if unit.resolve_state == GameTypes.ResolveState.VIRTUOUS:
			tags.append("★" + unit.resolve_label)
		elif unit.resolve_state == GameTypes.ResolveState.AFFLICTED:
			tags.append("✖" + unit.resolve_label)
		if unit.counter_dmg > 0:
			tags.append("반격%d" % unit.counter_dmg)
		if unit.evade > 0:
			tags.append("회피%d" % unit.evade)
		if unit.atk_buff > 0:
			tags.append("공+%d" % unit.atk_buff)
		if unit.next_atk_mult > 1.0:
			tags.append("×%.1f" % unit.next_atk_mult)
	else:
		_stress_row.visible = false
		_intent_panel.visible = not unit.current_intent.is_empty()
		if not unit.current_intent.is_empty():
			var pat := unit.current_intent
			var shape_txt := GameTypes.get_aoe_name(int(pat.get("aoe_shape", 0)))
			match int(pat["type"]):
				GameTypes.EnemyIntentType.BUFF_BLOCK:
					_intent_label.text = "🛡 방어 +%d" % int(pat.get("block", 0))
				GameTypes.EnemyIntentType.STRESS_ATTACK:
					_intent_label.text = "⚡%d 공%d · %s" % [int(pat.get("stress", 0)), int(pat.get("damage", 0)), shape_txt]
				_:
					_intent_label.text = "⚔%d · %s" % [int(pat.get("damage", 0)), shape_txt]
		if unit.burn > 0:
			tags.append("🔥화상%d" % unit.burn)
		if unit.bleed > 0:
			tags.append("🩸출혈%d" % unit.bleed)

	_status_label.text = " · ".join(tags)


func set_selected_glow(selected: bool) -> void:
	is_selected_actor = selected
	var target_col := Color(1.18, 1.15, 0.92, 1.0) if selected else Color.WHITE
	if _using_3d and _vp_container != null:
		_vp_container.modulate = target_col
	elif _sprite_rect != null:
		_sprite_rect.modulate = target_col


func play_lunge(toward_right: bool, use_skill_pose: bool = false) -> void:
	var dir := 1.0 if toward_right else -1.0
	_action_busy = true

	if _using_3d and _vp_container != null:
		_play_3d_anim_matching("attack")
		var bx := _vp_container.position.x
		var tw3 := create_tween()
		tw3.tween_property(_vp_container, "position:x", bx + 42.0 * dir, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw3.tween_property(_vp_container, "position:x", bx, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw3.tween_callback(func() -> void:
			_action_busy = false
			_play_3d_anim_matching("idle")
		)
		return

	var action_tex: Texture2D = (_tex_skill if use_skill_pose and _tex_skill != null else _tex_attack)
	var tw := create_tween()
	# 1. Crouch anticipation windup
	tw.set_parallel(true)
	tw.tween_property(_sprite_rect, "scale", Vector2(1.12, 0.88), 0.06)
	tw.tween_property(_sprite_rect, "rotation", -0.07 * dir, 0.06)
	tw.tween_property(_sprite_rect, "position:x", _base_sprite_pos.x - 10.0 * dir, 0.06)
	# 2. Explosive forward lunge + strike pose!
	tw.chain().tween_callback(func() -> void:
		if action_tex != null:
			_sprite_rect.texture = action_tex
	)
	tw.set_parallel(true)
	tw.tween_property(_sprite_rect, "position:x", _base_sprite_pos.x + 48.0 * dir, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sprite_rect, "scale", Vector2(1.14, 0.94), 0.09)
	tw.tween_property(_sprite_rect, "rotation", 0.10 * dir, 0.09)
	# 3. Hold brief impact beat, then recover smoothly to idle
	tw.chain().tween_interval(0.14)
	tw.chain().set_parallel(true)
	tw.tween_property(_sprite_rect, "position:x", _base_sprite_pos.x, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_sprite_rect, "scale", Vector2.ONE, 0.15)
	tw.tween_property(_sprite_rect, "rotation", 0.0, 0.15)
	tw.chain().tween_callback(func() -> void:
		if _tex_idle != null:
			_sprite_rect.texture = _tex_idle
		_action_busy = false
	)


func play_hit_flash() -> void:
	var dir := -1.0 if (unit != null and unit.side == GameTypes.Side.ALLY) else 1.0
	_action_busy = true

	if _using_3d and _vp_container != null:
		_play_3d_anim_matching("hit")
		_vp_container.modulate = Color(2.0, 0.55, 0.55, 1.0)
		var tw3 := create_tween()
		tw3.tween_property(_vp_container, "modulate", Color.WHITE, 0.26)
		tw3.tween_callback(func() -> void:
			_action_busy = false
			_play_3d_anim_matching("idle")
		)
		return

	if _tex_hit != null:
		_sprite_rect.texture = _tex_hit
	_sprite_rect.modulate = Color(2.1, 0.58, 0.58, 1.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_sprite_rect, "position:x", _base_sprite_pos.x + 22.0 * dir, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sprite_rect, "scale", Vector2(0.86, 1.12), 0.07)
	tw.tween_property(_sprite_rect, "rotation", 0.14 * dir, 0.07)
	tw.chain().set_parallel(true)
	tw.tween_property(_sprite_rect, "position:x", _base_sprite_pos.x, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sprite_rect, "scale", Vector2.ONE, 0.22)
	tw.tween_property(_sprite_rect, "rotation", 0.0, 0.22)
	tw.tween_property(_sprite_rect, "modulate", Color.WHITE, 0.24)
	tw.chain().tween_callback(func() -> void:
		if _tex_idle != null:
			_sprite_rect.texture = _tex_idle
		_action_busy = false
	)


class _FloorShadow extends Control:
	func _draw() -> void:
		var cx := size.x * 0.5
		var cy := size.y * 0.5
		draw_set_transform(Vector2(cx, cy), 0.0, Vector2(1.0, 0.34))
		draw_circle(Vector2.ZERO, size.x * 0.48, Color(0.01, 0.01, 0.03, 0.62))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
