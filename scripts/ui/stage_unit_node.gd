class_name StageUnitNode
extends Control

var unit: UnitState = null
var base_foot_pos: Vector2 = Vector2.ZERO
var bob_phase: float = 0.0
var is_selected_actor: bool = false

var _shadow_node: Control
var _sprite_rect: TextureRect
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
	size = Vector2(180, 220)


func _ready() -> void:
	_build_ui()


func _process(delta: float) -> void:
	if _sprite_rect == null or unit == null or not unit.is_alive():
		return
	bob_phase += delta * 3.2
	var bob_y := sin(bob_phase) * 2.6
	_sprite_rect.position.y = _get_sprite_base_y() + bob_y


func _get_sprite_base_y() -> float:
	return 146.0 - _sprite_rect.size.y


func _build_ui() -> void:
	# Soft floor shadow oval
	_shadow_node = _FloorShadow.new()
	_shadow_node.position = Vector2(45, 134)
	_shadow_node.size = Vector2(90, 22)
	_shadow_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shadow_node)

	# Crisp pixel-art character sprite
	_sprite_rect = TextureRect.new()
	_sprite_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite_rect.size = Vector2(144, 148)
	_sprite_rect.position = Vector2(18, -2)
	_sprite_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sprite_rect)

	# Enemy intent pill floating above sprite head
	_intent_panel = PanelContainer.new()
	_intent_panel.visible = false
	_intent_panel.position = Vector2(16, -24)
	_intent_panel.custom_minimum_size = Vector2(148, 22)
	_intent_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intent_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.24, 0.06, 0.12, 0.94), Color(1.0, 0.36, 0.48, 0.95), 2, 4, 6, 2))
	add_child(_intent_panel)

	_intent_label = Label.new()
	_intent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intent_label.add_theme_font_size_override("font_size", 11)
	_intent_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.72))
	_intent_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intent_panel.add_child(_intent_label)

	# Compact HUD directly beneath boots (matching Concept 2!)
	_hud_box = VBoxContainer.new()
	_hud_box.position = Vector2(18, 146)
	_hud_box.size = Vector2(144, 70)
	_hud_box.add_theme_constant_override("separation", 2)
	_hud_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_box)

	_name_row = HBoxContainer.new()
	_name_row.add_theme_constant_override("separation", 4)
	_name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_box.add_child(_name_row)

	_name_label = Label.new()
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_label.add_theme_font_size_override("font_size", 12)
	_name_label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	_name_label.add_theme_constant_override("outline_size", 4)
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_row.add_child(_name_label)

	_block_label = Label.new()
	_block_label.add_theme_font_size_override("font_size", 11)
	_block_label.add_theme_color_override("font_color", Color(0.42, 0.92, 1.0))
	_block_label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	_block_label.add_theme_constant_override("outline_size", 4)
	_block_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_row.add_child(_block_label)

	# HP bar
	var hp_wrap := Control.new()
	hp_wrap.custom_minimum_size = Vector2(144, 13)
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

	# Darkest Dungeon 10-pip Stress Bar (allies)
	_stress_row = HBoxContainer.new()
	_stress_row.add_theme_constant_override("separation", 2)
	_stress_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_box.add_child(_stress_row)

	_stress_pips.clear()
	for _i in range(10):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(0, 6)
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
	_status_label.add_theme_font_size_override("font_size", 10)
	_status_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.55))
	_status_label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	_status_label.add_theme_constant_override("outline_size", 3)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_box.add_child(_status_label)


func setup_unit(p_unit: UnitState, phase_offset: float = 0.0) -> void:
	unit = p_unit
	bob_phase = phase_offset
	if _sprite_rect == null:
		return

	var path := unit.get_portrait_path()
	if path != "" and ResourceLoader.exists(path):
		var tex := ResourceLoader.load(path)
		if tex is Texture2D:
			_sprite_rect.texture = tex

	# Size tuning per unit type (clean spacing between rows!)
	var sprite_h := 124.0
	var sprite_w := 128.0
	if unit.side == GameTypes.Side.ENEMY and unit.enemy_data != null:
		if unit.enemy_data.is_boss:
			sprite_h = 158.0
			sprite_w = 158.0
		elif unit.enemy_data.id == "fanbot":
			sprite_h = 100.0
			sprite_w = 114.0
		elif unit.enemy_data.id == "drone" or unit.enemy_data.id == "shadow":
			sprite_h = 112.0
			sprite_w = 136.0
		else:
			sprite_h = 134.0
			sprite_w = 138.0
	_sprite_rect.size = Vector2(sprite_w, sprite_h)
	_sprite_rect.position = Vector2((size.x - sprite_w) * 0.5, 144.0 - sprite_h)
	_intent_panel.position.y = _sprite_rect.position.y - 24.0

	# HP bar colors (green for allies like Concept 2, crimson for enemies)
	var fill_col := Color(0.24, 0.86, 0.42) if unit.side == GameTypes.Side.ALLY else Color(0.90, 0.22, 0.28)
	_hp_bar.add_theme_stylebox_override("background", UITheme.make_box(Color(0.08, 0.06, 0.12, 0.95), Color(0.02, 0.02, 0.04), 2, 2, 0, 0))
	_hp_bar.add_theme_stylebox_override("fill", UITheme.make_box(fill_col, Color.TRANSPARENT, 0, 2, 0, 0))

	refresh()


func place_at_foot(foot_pos: Vector2, animate: bool = false) -> void:
	base_foot_pos = foot_pos
	var target_pos := Vector2(foot_pos.x - size.x * 0.5, foot_pos.y - 146.0)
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
		if unit.actions_this_turn > 0:
			tags.append("행동×%d" % unit.actions_this_turn)
		if unit.guarding_behind:
			tags.append("가드")
		if unit.counter_dmg > 0:
			tags.append("반격")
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
	if _sprite_rect != null:
		_sprite_rect.modulate = Color(1.18, 1.15, 0.92, 1.0) if selected else Color.WHITE


func play_lunge(toward_right: bool) -> void:
	var dx := 28.0 if toward_right else -28.0
	var base_x := _sprite_rect.position.x
	var tw := create_tween()
	tw.tween_property(_sprite_rect, "position:x", base_x + dx, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sprite_rect, "position:x", base_x, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func play_hit_flash() -> void:
	var tw := create_tween()
	_sprite_rect.modulate = Color(2.0, 0.6, 0.6, 1.0)
	tw.tween_property(_sprite_rect, "modulate", Color.WHITE, 0.22)


class _FloorShadow extends Control:
	func _draw() -> void:
		var cx := size.x * 0.5
		var cy := size.y * 0.5
		draw_set_transform(Vector2(cx, cy), 0.0, Vector2(1.0, 0.34))
		draw_circle(Vector2.ZERO, size.x * 0.48, Color(0.01, 0.01, 0.03, 0.62))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
