extends Control

enum InputState {
	IDLE,
	FREE_STEP,
	CARD_SELECTED,
	TARGET_SELECT,
	BUSY,
}

var engine := BattleEngine.new()
var input_state: int = InputState.IDLE

var selected_card_idx: int = -1
var selected_actor: UnitState = null
var hovered_side: int = -1
var hovered_pos: Vector2i = Vector2i(-1, -1)

var card_views: Array = []

# UI refs
var _stage_arena: StageArena
var _wave_title_label: Label
var _turn_label: Label
var _step_label: Label
var _fast_btn: Button
var _log_drawer: PanelContainer
var _energy_label: Label
var _deck_label: Label
var _discard_label: Label
var _prompt_label: Label
var _preview_panel: PanelContainer
var _preview_title: Label
var _preview_body: Label
var _preview_warn: Label
var _log_box: RichTextLabel
var _hand_box: HBoxContainer
var _end_turn_btn: Button
var _cancel_btn: Button
var _cutin_overlay: CutinOverlay
var _modal_layer: Control
var _help_panel: Control


func _ready() -> void:
	theme = UITheme.build_korean_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_scene_ui()
	engine.start_new_run()
	_append_log("[color=#ff99dd]★ 1구역 [네온 라이브 스테이지] 원정 개시! (홀로라이브 3기생 4인)[/color]")
	_refresh_all(false)


func _unhandled_input(event: InputEvent) -> void:
	if input_state == InputState.BUSY:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_selection()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _help_panel.visible:
			_help_panel.visible = false
		else:
			_cancel_selection()


func _build_scene_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.045, 0.038, 0.075, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# 1. FULL-BLEED PERSPECTIVE 3x3 PIXEL STAGE ARENA (y: 48..668)
	_stage_arena = StageArena.new()
	_stage_arena.anchor_left = 0.0
	_stage_arena.anchor_right = 1.0
	_stage_arena.anchor_top = 0.0
	_stage_arena.anchor_bottom = 0.0
	_stage_arena.offset_left = 0.0
	_stage_arena.offset_right = 0.0
	_stage_arena.offset_top = 48.0
	_stage_arena.offset_bottom = 668.0
	_stage_arena.cell_clicked.connect(_on_cell_clicked)
	_stage_arena.cell_hovered.connect(_on_cell_hovered)
	add_child(_stage_arena)

	# 2. SLIM TOP HUD BAR (height 48px)
	var hud_panel := PanelContainer.new()
	hud_panel.anchor_left = 0.0
	hud_panel.anchor_right = 1.0
	hud_panel.offset_bottom = 48.0
	hud_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.06, 0.05, 0.11, 0.96), Color(0.32, 0.28, 0.52, 0.85), 2, 0, 16, 6))
	add_child(hud_panel)

	var hud_row := HBoxContainer.new()
	hud_row.add_theme_constant_override("separation", 12)
	hud_panel.add_child(hud_row)

	_wave_title_label = Label.new()
	_wave_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave_title_label.add_theme_font_size_override("font_size", 17)
	_wave_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
	hud_row.add_child(_wave_title_label)

	_turn_label = Label.new()
	_turn_label.add_theme_font_size_override("font_size", 15)
	_turn_label.add_theme_color_override("font_color", Color(0.96, 0.96, 1.0))
	hud_row.add_child(_turn_label)

	_step_label = Label.new()
	_step_label.add_theme_font_size_override("font_size", 14)
	_step_label.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	hud_row.add_child(_step_label)

	var log_btn := Button.new()
	log_btn.text = "전투 기록"
	log_btn.custom_minimum_size = Vector2(88, 32)
	log_btn.pressed.connect(func() -> void: _log_drawer.visible = not _log_drawer.visible)
	hud_row.add_child(log_btn)

	_fast_btn = Button.new()
	_fast_btn.text = "컷인: ON"
	_fast_btn.custom_minimum_size = Vector2(88, 32)
	_fast_btn.pressed.connect(_on_toggle_fast_mode)
	hud_row.add_child(_fast_btn)

	var help_btn := Button.new()
	help_btn.text = "규칙 (?)"
	help_btn.custom_minimum_size = Vector2(80, 32)
	help_btn.pressed.connect(func() -> void: _help_panel.visible = not _help_panel.visible)
	hud_row.add_child(help_btn)

	var restart_btn := Button.new()
	restart_btn.text = "다시 시작"
	restart_btn.custom_minimum_size = Vector2(88, 32)
	restart_btn.pressed.connect(_on_restart_run)
	hud_row.add_child(restart_btn)

	# 3. FLOATING TOP-CENTER LIVE ACTION PREVIEW BANNER (compact, never blocks stage!)
	_preview_panel = PanelContainer.new()
	_preview_panel.anchor_left = 0.5
	_preview_panel.anchor_right = 0.5
	_preview_panel.offset_left = -310.0
	_preview_panel.offset_right = 310.0
	_preview_panel.offset_top = 56.0
	_preview_panel.offset_bottom = 148.0
	_preview_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_panel.visible = false
	_preview_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.06, 0.05, 0.12, 0.92), Color(1.0, 0.82, 0.35, 0.92), 2, 8, 14, 8))
	add_child(_preview_panel)

	var prev_vbox := VBoxContainer.new()
	prev_vbox.add_theme_constant_override("separation", 3)
	prev_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_panel.add_child(prev_vbox)

	_preview_title = Label.new()
	_preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_title.add_theme_font_size_override("font_size", 16)
	_preview_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	_preview_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prev_vbox.add_child(_preview_title)

	_preview_body = Label.new()
	_preview_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_body.add_theme_font_size_override("font_size", 13)
	_preview_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_body.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
	_preview_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prev_vbox.add_child(_preview_body)

	_preview_warn = Label.new()
	_preview_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_warn.add_theme_font_size_override("font_size", 12)
	_preview_warn.add_theme_color_override("font_color", Color(1.0, 0.44, 0.54))
	_preview_warn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prev_vbox.add_child(_preview_warn)

	# Collapsible Combat Log Drawer (top-right, closed by default so stage breathes!)
	_log_drawer = PanelContainer.new()
	_log_drawer.anchor_left = 1.0
	_log_drawer.anchor_right = 1.0
	_log_drawer.offset_left = -380.0
	_log_drawer.offset_right = -14.0
	_log_drawer.offset_top = 56.0
	_log_drawer.offset_bottom = 320.0
	_log_drawer.visible = false
	_log_drawer.z_index = 40
	_log_drawer.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.05, 0.04, 0.10, 0.94), Color(0.45, 0.38, 0.72, 0.9), 2, 8, 12, 8))
	add_child(_log_drawer)

	var log_vbox := VBoxContainer.new()
	log_vbox.add_theme_constant_override("separation", 4)
	_log_drawer.add_child(log_vbox)

	var log_hdr := Label.new()
	log_hdr.text = "전투 기록 (Combat Log)"
	log_hdr.add_theme_font_size_override("font_size", 12)
	log_hdr.add_theme_color_override("font_color", Color(0.75, 0.78, 0.95))
	log_vbox.add_child(log_hdr)

	_log_box = RichTextLabel.new()
	_log_box.bbcode_enabled = true
	_log_box.scroll_following = true
	_log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_box.add_theme_font_size_override("normal_font_size", 12)
	log_vbox.add_child(_log_box)

	# 4. COMPACT ACTION PROMPT STRIP (y: 644..672)
	var prompt_panel := PanelContainer.new()
	prompt_panel.anchor_left = 0.0
	prompt_panel.anchor_right = 1.0
	prompt_panel.offset_top = 644.0
	prompt_panel.offset_bottom = 674.0
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.05, 0.04, 0.10, 0.88), Color(0.32, 0.28, 0.50, 0.75), 1, 0, 12, 3))
	add_child(prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 13)
	_prompt_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.add_child(_prompt_label)

	# 5. BOTTOM PIXEL CARD DOCK (y: 674..900, height 226px)
	var dock_panel := PanelContainer.new()
	dock_panel.anchor_left = 0.0
	dock_panel.anchor_right = 1.0
	dock_panel.anchor_top = 0.0
	dock_panel.anchor_bottom = 1.0
	dock_panel.offset_top = 674.0
	dock_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.055, 0.05, 0.11, 0.98), Color(0.36, 0.34, 0.58, 0.92), 2, 0, 20, 10))
	add_child(dock_panel)

	var dock_hbox := HBoxContainer.new()
	dock_hbox.add_theme_constant_override("separation", 18)
	dock_panel.add_child(dock_hbox)

	# Left: Cyan Pixel Energy Crystal + Deck counts
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(150, 0)
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_theme_constant_override("separation", 8)
	dock_hbox.add_child(left_col)

	var energy_panel := PanelContainer.new()
	energy_panel.custom_minimum_size = Vector2(140, 82)
	energy_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.08, 0.24, 0.42, 0.98), Color(0.38, 0.92, 1.0, 1.0), 3, 10, 8, 6))
	left_col.add_child(energy_panel)

	var e_vbox := VBoxContainer.new()
	e_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	energy_panel.add_child(e_vbox)

	var e_tag := Label.new()
	e_tag.text = "◆ 에너지"
	e_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e_tag.add_theme_font_size_override("font_size", 12)
	e_tag.add_theme_color_override("font_color", Color(0.66, 0.95, 1.0))
	e_vbox.add_child(e_tag)

	_energy_label = Label.new()
	_energy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_energy_label.add_theme_font_size_override("font_size", 30)
	_energy_label.add_theme_color_override("font_color", Color(1.0, 0.98, 0.80))
	e_vbox.add_child(_energy_label)

	_deck_label = Label.new()
	_deck_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_deck_label.add_theme_font_size_override("font_size", 13)
	_deck_label.add_theme_color_override("font_color", Color(0.75, 0.86, 1.0))
	left_col.add_child(_deck_label)

	_discard_label = Label.new()
	_discard_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_discard_label.add_theme_font_size_override("font_size", 13)
	_discard_label.add_theme_color_override("font_color", Color(0.86, 0.72, 0.96))
	left_col.add_child(_discard_label)

	# Center: Hand cards
	var hand_scroll := ScrollContainer.new()
	hand_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dock_hbox.add_child(hand_scroll)

	_hand_box = HBoxContainer.new()
	_hand_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hand_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hand_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_hand_box.add_theme_constant_override("separation", 12)
	var hand_margin := MarginContainer.new()
	hand_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hand_margin.add_theme_constant_override("margin_top", 12)
	hand_margin.add_theme_constant_override("margin_bottom", 4)
	hand_margin.add_child(_hand_box)
	hand_scroll.add_child(hand_margin)

	# Right: End Turn & Cancel
	var right_col := VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(160, 0)
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	right_col.add_theme_constant_override("separation", 10)
	dock_hbox.add_child(right_col)

	_end_turn_btn = Button.new()
	_end_turn_btn.text = "턴 종료 ▶"
	_end_turn_btn.custom_minimum_size = Vector2(152, 66)
	_end_turn_btn.add_theme_font_size_override("font_size", 19)
	_end_turn_btn.add_theme_stylebox_override("normal", UITheme.make_box(Color(0.14, 0.18, 0.30, 0.98), Color(0.72, 0.86, 1.0, 0.95), 3, 8))
	_end_turn_btn.add_theme_stylebox_override("hover", UITheme.make_box(Color(0.58, 0.16, 0.28, 1.0), Color(1.0, 0.88, 0.42, 1.0), 3, 8))
	_end_turn_btn.pressed.connect(_on_end_turn_pressed)
	right_col.add_child(_end_turn_btn)

	_cancel_btn = Button.new()
	_cancel_btn.text = "선택 취소 (우클릭)"
	_cancel_btn.custom_minimum_size = Vector2(152, 38)
	_cancel_btn.pressed.connect(_cancel_selection)
	right_col.add_child(_cancel_btn)

	# 6. OVERLAYS
	_cutin_overlay = CutinOverlay.new()
	_cutin_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_cutin_overlay)

	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.visible = false
	_modal_layer.z_index = 80
	add_child(_modal_layer)

	_build_help_modal()


func _build_help_modal() -> void:
	_help_panel = ColorRect.new()
	_help_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_help_panel.color = Color(0.02, 0.02, 0.05, 0.84)
	_help_panel.visible = false
	_help_panel.z_index = 90
	add_child(_help_panel)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_help_panel.add_child(center)

	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(720, 480)
	box.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.09, 0.08, 0.16, 0.99), Color(1.0, 0.82, 0.35), 3, 12, 24, 20))
	center.add_child(box)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	box.add_child(vbox)

	var h := Label.new()
	h.text = "📖 HoloTCG (3×3 다키스트 덱빌딩) 플레이 가이드"
	h.add_theme_font_size_override("font_size", 22)
	h.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	vbox.add_child(h)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("font_size", 15)
	body.text = (
		"1. 공통 커맨드 덱 × 멤버별 해석\n"
		+ "   • 아래 손패에서 카드를 클릭한 뒤, 아군 3기생 멤버에게 마우스를 올려 보세요.\n"
		+ "   • 같은 [평타/수비/특수행동]이라도 누구에게 사용하느냐에 따라 스킬과 공격 범위가 달라집니다.\n\n"
		+ "2. 과로(몰아주기) & 스트레스 100 판정\n"
		+ "   • 한 턴에 같은 멤버에게 카드를 몰아줄 수 있지만, 2장째(+15) · 3장째(+25) 과로 스트레스가 누적됩니다.\n"
		+ "   • 스트레스 100 도달 시 [붕괴 (사고 카드 2장 혼입)] 또는 [영웅의 기상 (0코스트 각성 카드)]가 발동합니다.\n\n"
		+ "3. 3×3 전술 & 무료 스텝\n"
		+ "   • 빨간 '!' 예고 칸은 적이 다음 턴에 공격할 위치입니다. 카드를 선택하지 않은 상태에서 아군을 클릭하면\n"
		+ "     턴당 1회 [무료 1칸 스텝/스왑]으로 위험 칸을 피하거나 스포트라이트(위력 +30%)로 이동할 수 있습니다.\n"
		+ "   • 노엘의 [수비]는 바로 뒤 칸 아군을 대신 가드하며, 넉백으로 벽/적과 충돌하면 추가 6 피해를 입힙니다."
	)
	vbox.add_child(body)

	var close_btn := Button.new()
	close_btn.text = "닫기"
	close_btn.custom_minimum_size = Vector2(140, 42)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func() -> void: _help_panel.visible = false)
	vbox.add_child(close_btn)


func _refresh_all(animate_moves: bool = true) -> void:
	_wave_title_label.text = "1구역: 네온 라이브 스테이지   |   %s" % engine.wave_title
	_turn_label.text = "턴 %d" % engine.turn_number
	_step_label.text = "무료 스텝: %d/1" % engine.free_steps_left
	_step_label.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0) if engine.free_steps_left > 0 else Color(0.45, 0.45, 0.56))

	_energy_label.text = "%d / %d" % [engine.energy, engine.max_energy]
	_deck_label.text = "뽑을 덱: %d장" % engine.draw_pile.size()
	_discard_label.text = "버림더미: %d장" % engine.discard_pile.size()

	_stage_arena.sync_from_engine(engine, animate_moves)
	_refresh_hand()
	_refresh_highlights_and_preview()

	var locked := (input_state == InputState.BUSY or engine.battle_over)
	_end_turn_btn.disabled = locked
	_cancel_btn.disabled = locked or (input_state == InputState.IDLE)


func _refresh_hand() -> void:
	for child in _hand_box.get_children():
		child.queue_free()
	card_views.clear()

	for i in range(engine.hand.size()):
		var c: CardData = engine.hand[i]
		var cv := CardView.new()
		cv.setup(i, c, c.cost <= engine.energy and not engine.battle_over, i == selected_card_idx)
		cv.card_clicked.connect(_on_card_clicked)
		cv.card_hovered.connect(_on_card_hovered)
		_hand_box.add_child(cv)
		card_views.append(cv)


func _refresh_highlights_and_preview() -> void:
	_stage_arena.clear_highlights()

	match input_state:
		InputState.IDLE:
			_prompt_label.text = "카드를 선택해 3기생 멤버에게 할당하거나, 아군을 클릭해 [무료 1칸 스텝]으로 빨간 '!' 위험 칸을 피하세요."
			_preview_panel.visible = false
			if hovered_side == GameTypes.Side.ENEMY:
				var e := engine.grid.get_unit_at(GameTypes.Side.ENEMY, hovered_pos)
				if e != null:
					for tc in e.intent_affected_cells:
						_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, tc, false, false, true, false)
					if not e.current_intent.is_empty():
						var pat := e.current_intent
						_preview_panel.visible = true
						_preview_title.text = "%s — 예고: %s" % [e.display_name, String(pat.get("name", ""))]
						_preview_body.text = "피해 %d · 스트레스 %d · 범위: %s" % [
							int(pat.get("damage", 0)),
							int(pat.get("stress", 0)),
							GameTypes.get_aoe_name(int(pat.get("aoe_shape", 0))),
						]
						_preview_warn.text = "빨간 예고 타일을 스위치나 무료 스텝으로 벗어나면 회피할 수 있습니다!"

		InputState.FREE_STEP:
			_prompt_label.text = "[무료 1칸 스텝] %s이(가) 이동/자리 교대할 인접 칸을 클릭하세요. (우클릭 취소)" % selected_actor.short_name
			_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, selected_actor.grid_pos, true, false, false)
			for col in range(3):
				for row in range(3):
					var pos := Vector2i(col, row)
					if engine.can_free_step(selected_actor, pos):
						_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, pos, false, true, false)
			_preview_panel.visible = true
			_preview_title.text = "%s — 무료 1칸 스텝" % selected_actor.display_name
			_preview_body.text = "상하좌우 인접 칸으로 무료 이동 또는 아군과 자리 교대 (턴당 1회)"
			_preview_warn.text = ""

		InputState.CARD_SELECTED:
			var card: CardData = engine.hand[selected_card_idx]
			_prompt_label.text = "[%s] 카드를 사용할 아군 멤버를 클릭하세요! (마우스를 올리면 멤버별 해석 미리보기)" % card.title
			for a in engine.grid.get_alive_units(GameTypes.Side.ALLY):
				var p := engine.preview_card_for_member(card, a)
				if p["can_play"]:
					_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, a.grid_pos, false, true, false)

			if hovered_side == GameTypes.Side.ALLY:
				var actor := engine.grid.get_unit_at(GameTypes.Side.ALLY, hovered_pos)
				if actor != null:
					_show_member_preview(card, actor)
					return
			_preview_panel.visible = true
			_preview_title.text = "[%s] (코스트 %d)" % [card.title, card.cost]
			_preview_body.text = card.description
			_preview_warn.text = "아군 3기생 멤버에게 마우스를 올려 해석 효과를 확인하세요."

		InputState.TARGET_SELECT:
			var card: CardData = engine.hand[selected_card_idx]
			var preview := engine.preview_card_for_member(card, selected_actor)
			_show_member_preview(card, selected_actor)
			var t_mode := int(preview["target_mode"])
			var aoe := int(preview["aoe_shape"])
			var is_heal_mode := (t_mode == GameTypes.TargetMode.ALLY_CELL or t_mode == GameTypes.TargetMode.ALLY_UNIT)

			_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, selected_actor.grid_pos, true, false, false)

			if t_mode == GameTypes.TargetMode.ENEMY_CELL:
				_prompt_label.text = "[%s] 공격할 적 3×3 타일을 클릭하세요! (우클릭 취소)" % String(preview["skill_name"])
				for col in range(3):
					for row in range(3):
						_stage_arena.set_cell_highlight(GameTypes.Side.ENEMY, Vector2i(col, row), false, true, false)
				if hovered_side == GameTypes.Side.ENEMY and GridSystem.is_valid_cell(hovered_pos):
					for c in GridSystem.get_aoe_cells(hovered_pos, aoe):
						_stage_arena.set_cell_highlight(GameTypes.Side.ENEMY, c, false, false, true, false)
			elif t_mode == GameTypes.TargetMode.ALLY_CELL:
				_prompt_label.text = "[%s] 대상 아군 3×3 타일을 클릭하세요! (우클릭 취소)" % String(preview["skill_name"])
				for col in range(3):
					for row in range(3):
						var pos := Vector2i(col, row)
						var is_sel: bool = (pos == selected_actor.grid_pos)
						_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, pos, is_sel, true, false)
				if hovered_side == GameTypes.Side.ALLY and GridSystem.is_valid_cell(hovered_pos):
					for c in GridSystem.get_aoe_cells(hovered_pos, aoe):
						var c_sel: bool = (c == selected_actor.grid_pos)
						_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, c, c_sel, false, true, is_heal_mode)
			elif t_mode == GameTypes.TargetMode.ALLY_UNIT:
				_prompt_label.text = "[%s] 대상 아군 멤버를 클릭하세요! (우클릭 취소)" % String(preview["skill_name"])
				for a in engine.grid.get_alive_units(GameTypes.Side.ALLY):
					_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, a.grid_pos, a == selected_actor, true, false)
				if hovered_side == GameTypes.Side.ALLY and engine.grid.get_unit_at(GameTypes.Side.ALLY, hovered_pos) != null:
					_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, hovered_pos, hovered_pos == selected_actor.grid_pos, false, true, true)


func _show_member_preview(card: CardData, actor: UnitState) -> void:
	var p := engine.preview_card_for_member(card, actor)
	_preview_panel.visible = true
	var range_tag := ""
	if int(p["target_mode"]) != GameTypes.TargetMode.NONE:
		range_tag = "  [%s]" % GameTypes.get_aoe_name(int(p["aoe_shape"]))
	_preview_title.text = String(p["skill_name"]) + range_tag
	_preview_body.text = String(p["summary"])

	var warns: Array = []
	if not p["can_play"]:
		warns.append("✖ 사용 불가: " + String(p["reason"]))
	if int(p["overwork_stress"]) > 0:
		warns.append("⚠ 과로 경고: 이번 턴 %d번째 행동 → 스트레스 +%d!" % [actor.actions_this_turn + 1, int(p["overwork_stress"])])
	if bool(p["spotlight_active"]):
		warns.append("★ 스포트라이트 보너스: 위력 +30% (행동 시 스트레스 +5)")
	if bool(p["virtue_boost"]) and card.category == GameTypes.CardCategory.COMMON:
		warns.append("★ 영웅의 기상 강화: 공통 카드 효과 +35%!")
	_preview_warn.text = "  |  ".join(warns)


func _on_card_clicked(idx: int) -> void:
	if input_state == InputState.BUSY or engine.battle_over:
		return
	if idx < 0 or idx >= engine.hand.size():
		return
	var card: CardData = engine.hand[idx]
	if card.cost > engine.energy:
		_prompt_label.text = "에너지가 부족합니다! (필요: %d, 보유: %d)" % [card.cost, engine.energy]
		return
	if selected_card_idx == idx:
		_cancel_selection()
		return
	selected_card_idx = idx
	selected_actor = null
	input_state = InputState.CARD_SELECTED
	_refresh_hand()
	_refresh_highlights_and_preview()


func _on_card_hovered(idx: int, entered: bool) -> void:
	if input_state == InputState.IDLE:
		if entered and idx >= 0 and idx < engine.hand.size():
			var c: CardData = engine.hand[idx]
			_preview_panel.visible = true
			_preview_title.text = "[%s] (코스트 %d)" % [c.title, c.cost]
			_preview_body.text = c.description
			_preview_warn.text = "클릭 후 3기생 멤버에게 할당하면 고유 모션과 스킬이 발동됩니다."
		elif not entered:
			_preview_panel.visible = false


func _on_cell_hovered(side: int, pos: Vector2i, entered: bool) -> void:
	if entered:
		hovered_side = side
		hovered_pos = pos
	elif hovered_side == side and hovered_pos == pos:
		hovered_side = -1
		hovered_pos = Vector2i(-1, -1)
	if input_state != InputState.BUSY:
		_refresh_highlights_and_preview()


func _on_cell_clicked(side: int, pos: Vector2i) -> void:
	if input_state == InputState.BUSY or engine.battle_over:
		return

	match input_state:
		InputState.IDLE:
			if side == GameTypes.Side.ALLY and engine.free_steps_left > 0:
				var ally := engine.grid.get_unit_at(GameTypes.Side.ALLY, pos)
				if ally != null:
					selected_actor = ally
					input_state = InputState.FREE_STEP
					_refresh_highlights_and_preview()

		InputState.FREE_STEP:
			if side == GameTypes.Side.ALLY and engine.can_free_step(selected_actor, pos):
				var res := engine.execute_free_step(selected_actor, pos)
				if res["ok"]:
					_append_log("[color=#77e8ff]%s[/color]" % String(res["log"]))
					_stage_arena.sync_from_engine(engine, true)
					_spawn_popups(res["popups"])
				_cancel_selection()
			else:
				_cancel_selection()

		InputState.CARD_SELECTED:
			if side != GameTypes.Side.ALLY:
				return
			var actor := engine.grid.get_unit_at(GameTypes.Side.ALLY, pos)
			if actor == null:
				return
			var card: CardData = engine.hand[selected_card_idx]
			var preview := engine.preview_card_for_member(card, actor)
			if not preview["can_play"]:
				_prompt_label.text = "사용 불가: " + String(preview["reason"])
				return
			selected_actor = actor
			if int(preview["target_mode"]) == GameTypes.TargetMode.NONE:
				_execute_player_card(selected_card_idx, selected_actor, actor.grid_pos)
			else:
				input_state = InputState.TARGET_SELECT
				_refresh_highlights_and_preview()

		InputState.TARGET_SELECT:
			var card: CardData = engine.hand[selected_card_idx]
			var preview := engine.preview_card_for_member(card, selected_actor)
			var t_mode := int(preview["target_mode"])

			if t_mode == GameTypes.TargetMode.ENEMY_CELL:
				if side == GameTypes.Side.ENEMY:
					_execute_player_card(selected_card_idx, selected_actor, pos)
				elif side == GameTypes.Side.ALLY:
					var other := engine.grid.get_unit_at(GameTypes.Side.ALLY, pos)
					if other != null:
						selected_actor = other
						var np := engine.preview_card_for_member(card, selected_actor)
						if int(np["target_mode"]) == GameTypes.TargetMode.NONE:
							_execute_player_card(selected_card_idx, selected_actor, selected_actor.grid_pos)
						else:
							_refresh_highlights_and_preview()
			elif t_mode == GameTypes.TargetMode.ALLY_CELL:
				if side == GameTypes.Side.ALLY:
					_execute_player_card(selected_card_idx, selected_actor, pos)
			elif t_mode == GameTypes.TargetMode.ALLY_UNIT:
				if side == GameTypes.Side.ALLY and engine.grid.get_unit_at(GameTypes.Side.ALLY, pos) != null:
					_execute_player_card(selected_card_idx, selected_actor, pos)


func _execute_player_card(card_idx: int, actor: UnitState, target_cell: Vector2i) -> void:
	input_state = InputState.BUSY
	_end_turn_btn.disabled = true
	_cancel_btn.disabled = true
	_preview_panel.visible = false

	var actor_uid := actor.uid
	var res := engine.play_card(card_idx, actor, target_cell)
	selected_card_idx = -1
	selected_actor = null

	if not res["ok"]:
		input_state = InputState.IDLE
		_refresh_all()
		return

	if not res["cutin"].is_empty():
		await _cutin_overlay.play_action_cutin(res["cutin"])

	_stage_arena.play_unit_lunge(actor_uid, true)
	if float(res["shake"]) > 0.0:
		_shake_stage(float(res["shake"]))
	_refresh_all(true)
	_spawn_popups(res["popups"])
	for p in res["popups"]:
		if int(p["side"]) == GameTypes.Side.ENEMY and String(p["text"]).begins_with("-"):
			_stage_arena.play_unit_hit(GameTypes.Side.ENEMY, p["pos"])
	for line in res["log_lines"]:
		_append_log(String(line))

	for r_data in res["resolves"]:
		await _cutin_overlay.play_resolve_cutin(r_data)
		_refresh_all(true)

	input_state = InputState.IDLE
	_refresh_all(true)

	if engine.battle_over:
		await get_tree().create_timer(0.45).timeout
		_show_post_battle_modal()


func _on_end_turn_pressed() -> void:
	if input_state == InputState.BUSY or engine.battle_over:
		return
	input_state = InputState.BUSY
	selected_card_idx = -1
	selected_actor = null
	_preview_panel.visible = false
	_refresh_all()

	var report := engine.end_player_turn()

	if not report["end_popups"].is_empty():
		_spawn_popups(report["end_popups"])
	for line in report["end_logs"]:
		_append_log("[color=#ff8899]%s[/color]" % String(line))
	for r_data in report["end_resolves"]:
		await _cutin_overlay.play_resolve_cutin(r_data)
		_refresh_all(true)

	for act in report["enemy_actions"]:
		if not act["cutin"].is_empty():
			await _cutin_overlay.play_action_cutin(act["cutin"])
			_stage_arena.play_unit_lunge(String(act["cutin"].get("actor_uid", "")), false)
		if float(act["shake"]) > 0.0:
			_shake_stage(float(act["shake"]))
		_stage_arena.sync_from_engine(engine, true)
		_spawn_popups(act["popups"])
		for p in act["popups"]:
			if int(p["side"]) == GameTypes.Side.ALLY and String(p["text"]).begins_with("-"):
				_stage_arena.play_unit_hit(GameTypes.Side.ALLY, p["pos"])
		for line in act["log_lines"]:
			_append_log("[color=#ff99aa]%s[/color]" % String(line))
		for r_data in act["resolves"]:
			await _cutin_overlay.play_resolve_cutin(r_data)
		await get_tree().create_timer(0.22 if not _cutin_overlay.fast_mode else 0.08).timeout

	if not report["dot_popups"].is_empty():
		_spawn_popups(report["dot_popups"])

	input_state = InputState.IDLE
	_refresh_all(true)

	if engine.battle_over:
		await get_tree().create_timer(0.45).timeout
		_show_post_battle_modal()


func _show_post_battle_modal() -> void:
	for child in _modal_layer.get_children():
		child.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.015, 0.04, 0.84)
	_modal_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 440)
	var border_col := Color(1.0, 0.86, 0.35) if engine.battle_won else Color(0.95, 0.25, 0.32)
	panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.08, 0.07, 0.15, 0.99), border_col, 3, 12, 26, 22))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	if not engine.battle_won:
		var title := Label.new()
		title.text = "✖ 원정 실패 — 3기생 파티 전멸"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 28)
		title.add_theme_color_override("font_color", Color(1.0, 0.42, 0.46))
		vbox.add_child(title)

		var sub := Label.new()
		sub.text = "도달 스테이지: STAGE %d / %d  ·  덱 매수: %d장\n스포트라이트 위치와 노엘의 후열 가드, 후레아의 모닥불을 활용해 다시 도전해 보세요!" % [engine.current_wave, engine.max_waves, engine.master_deck.size()]
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 15)
		vbox.add_child(sub)

		var retry_btn := Button.new()
		retry_btn.text = "새 원정 시작"
		retry_btn.custom_minimum_size = Vector2(200, 48)
		retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		retry_btn.pressed.connect(_on_restart_run)
		vbox.add_child(retry_btn)

	elif engine.run_won:
		var title := Label.new()
		title.text = "★★★ 1구역 [네온 라이브 스테이지] 완전 정복!! ★★★"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 26)
		title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.38))
		vbox.add_child(title)

		var sub := Label.new()
		sub.text = "홀로라이브 3기생이 폭주 홀로그램 [네온 오버로드]를 격파했습니다!\n최종 덱: %d장  ·  생존 멤버: %d / 4명" % [engine.master_deck.size(), engine.grid.get_alive_units(GameTypes.Side.ALLY).size()]
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 16)
		vbox.add_child(sub)

		var again_btn := Button.new()
		again_btn.text = "다시 한 판 플레이!"
		again_btn.custom_minimum_size = Vector2(220, 50)
		again_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		again_btn.pressed.connect(_on_restart_run)
		vbox.add_child(again_btn)

	else:
		var title := Label.new()
		title.text = "★ STAGE %d 클리어! — 전리품 카드 선택" % engine.current_wave
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 24)
		title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
		vbox.add_child(title)

		var sub := Label.new()
		sub.text = "1구역 특수 카드 & 3기생 고유 카드 중 1장을 덱에 추가하거나 건너뛸 수 있습니다.\n(전투 휴식: 생존 멤버 전원 HP +16, 스트레스 -18)"
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 14)
		sub.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
		vbox.add_child(sub)

		var cards_row := HBoxContainer.new()
		cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
		cards_row.add_theme_constant_override("separation", 20)
		vbox.add_child(cards_row)

		var choices := engine.generate_reward_choices()
		for i in range(choices.size()):
			var c: CardData = choices[i]
			var cv := CardView.new()
			cv.setup(i, c, true, false)
			cv.card_clicked.connect(func(_idx: int) -> void:
				engine.add_reward_card(c)
				_append_log("[color=#ffd166]★ 전리품 획득: [%s] 덱에 추가![/color]" % c.title)
				_advance_to_next_wave()
			)
			cards_row.add_child(cv)

		var skip_btn := Button.new()
		skip_btn.text = "카드 보상 건너뛰기 (Skip) → 다음 스테이지"
		skip_btn.custom_minimum_size = Vector2(300, 44)
		skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		skip_btn.pressed.connect(func() -> void:
			_append_log("[color=#aaaaaa]전리품 카드를 건너뛰었습니다.[/color]")
			_advance_to_next_wave()
		)
		vbox.add_child(skip_btn)

	_modal_layer.visible = true


func _advance_to_next_wave() -> void:
	_modal_layer.visible = false
	engine.heal_between_waves()
	engine.start_wave(engine.current_wave + 1)
	input_state = InputState.IDLE
	selected_card_idx = -1
	selected_actor = null
	_append_log("[color=#ff99dd]━━ %s 돌입! ━━[/color]" % engine.wave_title)
	_refresh_all(false)


func _on_restart_run() -> void:
	_modal_layer.visible = false
	_log_box.clear()
	engine.start_new_run()
	input_state = InputState.IDLE
	selected_card_idx = -1
	selected_actor = null
	_append_log("[color=#ff99dd]★ 새 원정 시작! (홀로라이브 3기생 — 1구역 네온 라이브 스테이지)[/color]")
	_refresh_all(false)


func _on_toggle_fast_mode() -> void:
	_cutin_overlay.fast_mode = not _cutin_overlay.fast_mode
	_fast_btn.text = "컷인: OFF" if _cutin_overlay.fast_mode else "컷인: ON"


func _cancel_selection() -> void:
	selected_card_idx = -1
	selected_actor = null
	input_state = InputState.IDLE
	_refresh_hand()
	_refresh_highlights_and_preview()


func _spawn_popups(popups: Array) -> void:
	var counts: Dictionary = {}
	for p in popups:
		var side: int = int(p["side"])
		var pos: Vector2i = p["pos"]
		var key := "%d_%d_%d" % [side, pos.x, pos.y]
		var idx: int = counts.get(key, 0)
		counts[key] = idx + 1
		_stage_arena.spawn_popup(side, pos, String(p["text"]), p["color"], idx)


func _shake_stage(intensity: float) -> void:
	var base := _stage_arena.position
	var tw := create_tween()
	for _i in range(4):
		var offset := Vector2(randf_range(-intensity, intensity), randf_range(-intensity * 0.6, intensity * 0.6))
		tw.tween_property(_stage_arena, "position", base + offset, 0.035)
	tw.tween_property(_stage_arena, "position", base, 0.04)


func _append_log(bbcode_line: String) -> void:
	if _log_box != null:
		_log_box.append_text(bbcode_line + "\n")
