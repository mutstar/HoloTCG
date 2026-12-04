class_name BattleScreen
extends Control

signal battle_completed(won: bool, is_boss: bool)
signal return_to_setup_requested()

enum InputState {
	IDLE,
	FREE_STEP,
	TARGET_SELECT,
	BUSY,
}

var engine := BattleEngine.new()
var input_state: int = InputState.IDLE

var selected_card_idx: int = -1
var hovered_side: int = -1
var hovered_pos: Vector2i = Vector2i(-1, -1)
var card_views: Array = []

# UI refs
var _stage_arena: StageArena
var _wave_title_label: Label
var _gold_label: Label
var _turn_label: Label
var _step_label: Label
var _relic_strip: HBoxContainer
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
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_scene_ui()


func start_encounter(run_state: RunState, node_type: int, floor_num: int) -> void:
	_modal_layer.visible = false
	_log_box.clear()
	selected_card_idx = -1
	input_state = InputState.IDLE
	var start_logs := engine.start_battle_from_run(run_state, node_type, floor_num)
	_append_log("[color=#ff99dd]━━ %s 돌입! ━━[/color]" % engine.encounter_title)
	for sl in start_logs:
		_append_log("[color=#ffd166]%s[/color]" % String(sl))
	_refresh_all(false)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or input_state == InputState.BUSY:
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

	# 1. FULL-BLEED PERSPECTIVE 3x3 PIXEL STAGE ARENA
	_stage_arena = StageArena.new()
	_stage_arena.anchor_left = 0.0
	_stage_arena.anchor_right = 1.0
	_stage_arena.offset_top = 48.0
	_stage_arena.offset_bottom = 668.0
	_stage_arena.cell_clicked.connect(_on_cell_clicked)
	_stage_arena.cell_hovered.connect(_on_cell_hovered)
	add_child(_stage_arena)

	# 2. TOP HUD BAR
	var hud_panel := PanelContainer.new()
	hud_panel.anchor_left = 0.0
	hud_panel.anchor_right = 1.0
	hud_panel.offset_bottom = 48.0
	hud_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.06, 0.05, 0.11, 0.96), Color(0.32, 0.28, 0.52, 0.85), 2, 0, 14, 6))
	add_child(hud_panel)

	var hud_row := HBoxContainer.new()
	hud_row.add_theme_constant_override("separation", 12)
	hud_panel.add_child(hud_row)

	_wave_title_label = Label.new()
	_wave_title_label.add_theme_font_size_override("font_size", 16)
	_wave_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
	hud_row.add_child(_wave_title_label)

	_relic_strip = HBoxContainer.new()
	_relic_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_strip.add_theme_constant_override("separation", 6)
	hud_row.add_child(_relic_strip)

	_gold_label = Label.new()
	_gold_label.add_theme_font_size_override("font_size", 14)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	hud_row.add_child(_gold_label)

	_turn_label = Label.new()
	_turn_label.add_theme_font_size_override("font_size", 14)
	hud_row.add_child(_turn_label)

	_step_label = Label.new()
	_step_label.add_theme_font_size_override("font_size", 14)
	_step_label.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	hud_row.add_child(_step_label)

	var log_btn := Button.new()
	log_btn.text = "전투 기록"
	log_btn.custom_minimum_size = Vector2(82, 32)
	log_btn.pressed.connect(func() -> void: _log_drawer.visible = not _log_drawer.visible)
	hud_row.add_child(log_btn)

	_fast_btn = Button.new()
	_fast_btn.text = "컷인: ON"
	_fast_btn.custom_minimum_size = Vector2(82, 32)
	_fast_btn.pressed.connect(_on_toggle_fast_mode)
	hud_row.add_child(_fast_btn)

	var help_btn := Button.new()
	help_btn.text = "규칙 (?)"
	help_btn.custom_minimum_size = Vector2(74, 32)
	help_btn.pressed.connect(func() -> void: _help_panel.visible = not _help_panel.visible)
	hud_row.add_child(help_btn)

	# 3. FLOATING TOP-CENTER ACTION PREVIEW
	_preview_panel = PanelContainer.new()
	_preview_panel.anchor_left = 0.5
	_preview_panel.anchor_right = 0.5
	_preview_panel.offset_left = -320.0
	_preview_panel.offset_right = 320.0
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
	_preview_warn.add_theme_color_override("font_color", Color(0.96, 0.46, 0.98))
	_preview_warn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prev_vbox.add_child(_preview_warn)

	# Combat log drawer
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
	log_vbox.add_child(log_hdr)

	_log_box = RichTextLabel.new()
	_log_box.bbcode_enabled = true
	_log_box.scroll_following = true
	_log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_box.add_theme_font_size_override("normal_font_size", 12)
	log_vbox.add_child(_log_box)

	# 4. ACTION PROMPT STRIP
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
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.add_child(_prompt_label)

	# 5. BOTTOM PIXEL CARD DOCK
	var dock_panel := PanelContainer.new()
	dock_panel.anchor_left = 0.0
	dock_panel.anchor_right = 1.0
	dock_panel.anchor_bottom = 1.0
	dock_panel.offset_top = 674.0
	dock_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.055, 0.05, 0.11, 0.98), Color(0.36, 0.34, 0.58, 0.92), 2, 0, 20, 8))
	add_child(dock_panel)

	var dock_hbox := HBoxContainer.new()
	dock_hbox.add_theme_constant_override("separation", 18)
	dock_panel.add_child(dock_hbox)

	# Energy & Deck counters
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

	# Hand cards
	var hand_scroll := ScrollContainer.new()
	hand_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dock_hbox.add_child(hand_scroll)

	var hand_margin := MarginContainer.new()
	hand_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hand_margin.add_theme_constant_override("margin_top", 12)
	hand_margin.add_theme_constant_override("margin_bottom", 4)
	hand_scroll.add_child(hand_margin)

	_hand_box = HBoxContainer.new()
	_hand_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hand_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hand_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_hand_box.add_theme_constant_override("separation", 12)
	hand_margin.add_child(_hand_box)

	# End Turn & Cancel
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
	box.custom_minimum_size = Vector2(740, 470)
	box.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.09, 0.08, 0.16, 0.99), Color(1.0, 0.82, 0.35), 3, 12, 24, 20))
	center.add_child(box)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	box.add_child(vbox)

	var h := Label.new()
	h.text = "📖 HoloTCG — 1인 메인 × 페이몬 서포터 전투 가이드"
	h.add_theme_font_size_override("font_size", 22)
	h.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	vbox.add_child(h)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("font_size", 15)
	body.text = (
		"1. 초고속 2클릭 카드 전투\n"
		+ "   • 즉시 발동 카드(수비·버프·황금열쇠)는 클릭 한 번으로 바로 발동됩니다.\n"
		+ "   • 공격/이동 카드는 클릭 후 적/아군 3×3 타일을 클릭하면 범위 하이라이트와 함께 발동됩니다.\n\n"
		+ "2. 짝꿍 페이몬 서포터 & 황금열쇠 [★ 콜라보 찬스]\n"
		+ "   • 편성한 짝꿍 서포터 1명이 공중에 둥둥 따라다니며, 황금열쇠 카드를 쓰면 필살 지원 + 무작위 룰렛 대박 효과!\n\n"
		+ "3. 과로 캐스팅 (Overwork Cast) & 스트레스 100 판정\n"
		+ "   • 에너지가 부족해도 보라색 [⚡ 과로 +20] 카드를 클릭해 스트레스 +20을 대가로 강제 발동할 수 있습니다!\n"
		+ "   • 스트레스 100 도달 시 [붕괴 (사고 카드 2장)] 또는 [영웅의 기상 (0코스트 초필살 각성 카드!)] 발동!\n\n"
		+ "4. 3×3 전술 이동\n"
		+ "   • 카드를 선택하지 않은 상태에서 내 캐릭터를 클릭하면 턴당 1회 [무료 1칸 스텝]으로 빨간 '!' 공격을 피하거나 스포트라이트(위력 +30%)에 올라탈 수 있습니다."
	)
	vbox.add_child(body)

	var close_btn := Button.new()
	close_btn.text = "닫기"
	close_btn.custom_minimum_size = Vector2(140, 42)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func() -> void: _help_panel.visible = false)
	vbox.add_child(close_btn)


func _refresh_all(animate_moves: bool = true) -> void:
	_wave_title_label.text = engine.encounter_title
	_gold_label.text = "🪙 %dG" % (engine.run_state.gold if engine.run_state != null else 0)
	_turn_label.text = "턴 %d" % engine.turn_number
	_step_label.text = "스텝: %d/1" % engine.free_steps_left
	_step_label.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0) if engine.free_steps_left > 0 else Color(0.45, 0.45, 0.56))

	_energy_label.text = "%d / %d" % [engine.energy, engine.max_energy]
	_deck_label.text = "뽑을 덱: %d장" % engine.draw_pile.size()
	_discard_label.text = "버림더미: %d장" % engine.discard_pile.size()

	# Relic mini icons in top HUD
	for c in _relic_strip.get_children():
		c.queue_free()
	if engine.run_state != null:
		for r in engine.run_state.relics:
			var relic: RelicData = r
			var rl := Label.new()
			rl.text = "%s" % relic.icon_emoji
			rl.tooltip_text = "%s: %s" % [relic.title, relic.description]
			rl.add_theme_font_size_override("font_size", 16)
			_relic_strip.add_child(rl)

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
		var can_pay := (c.cost <= engine.energy)
		var overwork := (not can_pay and not engine.battle_over)
		var cv := CardView.new()
		cv.setup(i, c, can_pay, i == selected_card_idx, overwork)
		cv.card_clicked.connect(_on_card_clicked)
		cv.card_hovered.connect(_on_card_hovered)
		_hand_box.add_child(cv)
		card_views.append(cv)


func _refresh_highlights_and_preview() -> void:
	_stage_arena.clear_highlights()
	if engine.hero == null:
		return

	match input_state:
		InputState.IDLE:
			_prompt_label.text = "카드를 클릭해 사용하거나, 캐릭터 클릭 [무료 스텝]으로 빨간 '!' · 💡 천장 조명 낙하(18 피해)를 피하고 적을 밀어 넣으세요!"
			_preview_panel.visible = false
			if hovered_side == GameTypes.Side.ALLY or hovered_side == GameTypes.Side.ENEMY:
				if engine.grid.has_falling_light(hovered_side, hovered_pos):
					_preview_panel.visible = true
					_preview_title.text = "💡 [구역 기믹] 천장 조명 낙하 예고!"
					_preview_body.text = "턴 종료 시(적 행동 전!) 이 칸에 조명이 추락해 서 있는 유닛(아군·적 무관)에게 18 피해!"
					_preview_warn.text = "아군 칸이면 스텝으로 회피! 적군 칸이면 넉백으로 적을 밀어 넣어 일격 처치!"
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
						_preview_warn.text = "빨간 '!' 예고 타일을 무료 스텝이나 이동 카드로 벗어나면 회피!"
						if engine.grid.has_falling_light(GameTypes.Side.ENEMY, hovered_pos):
							_preview_warn.text += "   |   💡 천장 조명 낙하 예정(18 피해)!"

		InputState.FREE_STEP:
			_prompt_label.text = "[무료 1칸 스텝] 이동할 인접 아군 칸을 클릭하세요. (우클릭 취소)"
			_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, engine.hero.grid_pos, true, false, false)
			for col in range(3):
				for row in range(3):
					var pos := Vector2i(col, row)
					if engine.can_free_step(pos):
						_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, pos, false, true, false)
			_preview_panel.visible = true
			_preview_title.text = "%s — 무료 1칸 스텝" % engine.hero.display_name
			_preview_body.text = "상하좌우 인접 칸으로 무료 이동 (턴당 1회)"
			_preview_warn.text = ""

		InputState.TARGET_SELECT:
			if selected_card_idx < 0 or selected_card_idx >= engine.hand.size():
				return
			var card: CardData = engine.hand[selected_card_idx]
			var prev := engine.preview_card(card)
			_show_card_preview(card, prev)

			_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, engine.hero.grid_pos, true, false, false)

			if card.target_mode == GameTypes.TargetMode.ENEMY_CELL:
				_prompt_label.text = "[%s] 공격할 적 3×3 타일을 클릭하세요! (우클릭 취소)" % card.get_display_title()
				for col in range(3):
					for row in range(3):
						_stage_arena.set_cell_highlight(GameTypes.Side.ENEMY, Vector2i(col, row), false, true, false)
				if hovered_side == GameTypes.Side.ENEMY and GridSystem.is_valid_cell(hovered_pos):
					for c in GridSystem.get_aoe_cells(hovered_pos, card.aoe_shape):
						_stage_arena.set_cell_highlight(GameTypes.Side.ENEMY, c, false, false, true, false)
			elif card.target_mode == GameTypes.TargetMode.ALLY_CELL:
				_prompt_label.text = "[%s] 이동할 아군 3×3 타일을 클릭하세요! (우클릭 취소)" % card.get_display_title()
				for col in range(3):
					for row in range(3):
						var pos := Vector2i(col, row)
						var is_sel: bool = (pos == engine.hero.grid_pos)
						_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, pos, is_sel, true, false)
				if hovered_side == GameTypes.Side.ALLY and GridSystem.is_valid_cell(hovered_pos):
					_stage_arena.set_cell_highlight(GameTypes.Side.ALLY, hovered_pos, hovered_pos == engine.hero.grid_pos, false, true, true)


func _show_card_preview(card: CardData, prev: Dictionary) -> void:
	_preview_panel.visible = true
	var r_txt := ("  [%s]" % GameTypes.get_aoe_name(card.aoe_shape)) if card.target_mode == GameTypes.TargetMode.ENEMY_CELL else ""
	_preview_title.text = "[%s]%s" % [card.get_display_title(), r_txt]
	_preview_body.text = card.description

	var warns: Array = []
	if bool(prev["is_overwork"]):
		warns.append("⚡ 과로 캐스팅: 에너지 부족 → 스트레스 +%d 대가로 강제 발동!" % int(prev["overwork_stress"]))
	if bool(prev["spotlight_active"]):
		if bool(prev["spotlight_no_penalty"]):
			warns.append("★ 스포트라이트 렌즈: 위력 +50% (스트레스 패널티 없음!)")
		else:
			warns.append("★ 스포트라이트: 위력 +30% (행동 시 스트레스 +5)")
	if bool(prev["virtue_boost"]):
		warns.append("★ 영웅의 기상: 캐릭터 카드 위력/방어 +35%!")
	_preview_warn.text = "  |  ".join(warns)


func _on_card_clicked(idx: int) -> void:
	if input_state == InputState.BUSY or engine.battle_over:
		return
	if idx < 0 or idx >= engine.hand.size():
		return
	if selected_card_idx == idx:
		_cancel_selection()
		return
	var card: CardData = engine.hand[idx]
	if card.target_mode == GameTypes.TargetMode.NONE:
		# Instant 1-click cast for self/buff/Golden Key/all-enemy cards!
		_execute_player_card(idx, Vector2i(1, 1))
	else:
		selected_card_idx = idx
		input_state = InputState.TARGET_SELECT
		_refresh_hand()
		_refresh_highlights_and_preview()


func _on_card_hovered(idx: int, entered: bool) -> void:
	if input_state == InputState.IDLE:
		if entered and idx >= 0 and idx < engine.hand.size():
			var c: CardData = engine.hand[idx]
			_show_card_preview(c, engine.preview_card(c))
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
			if side == GameTypes.Side.ALLY and engine.free_steps_left > 0 and engine.hero != null and pos == engine.hero.grid_pos:
				input_state = InputState.FREE_STEP
				_refresh_highlights_and_preview()
		InputState.FREE_STEP:
			if side == GameTypes.Side.ALLY and engine.can_free_step(pos):
				var res := engine.execute_free_step(pos)
				if res["ok"]:
					_append_log("[color=#77e8ff]%s[/color]" % String(res["log"]))
					_stage_arena.sync_from_engine(engine, true)
					_spawn_popups(res["popups"])
			_cancel_selection()
		InputState.TARGET_SELECT:
			if selected_card_idx < 0 or selected_card_idx >= engine.hand.size():
				_cancel_selection()
				return
			var card: CardData = engine.hand[selected_card_idx]
			if card.target_mode == GameTypes.TargetMode.ENEMY_CELL and side == GameTypes.Side.ENEMY:
				_execute_player_card(selected_card_idx, pos)
			elif card.target_mode == GameTypes.TargetMode.ALLY_CELL and side == GameTypes.Side.ALLY:
				_execute_player_card(selected_card_idx, pos)


func _execute_player_card(card_idx: int, target_cell: Vector2i) -> void:
	input_state = InputState.BUSY
	_end_turn_btn.disabled = true
	_cancel_btn.disabled = true
	_preview_panel.visible = false

	var hero_uid := engine.hero.uid
	var res := engine.play_card(card_idx, target_cell)
	selected_card_idx = -1

	if not res["ok"]:
		input_state = InputState.IDLE
		_refresh_all()
		return

	if not res["cutin"].is_empty():
		await _cutin_overlay.play_action_cutin(res["cutin"])

	for sid in res["supporter_swoops"]:
		_stage_arena.play_supporter_swoop(String(sid))
	if res["supporter_swoops"].is_empty():
		_stage_arena.play_unit_lunge(hero_uid, true)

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
	_preview_panel.visible = false
	_refresh_all()

	var report := engine.end_player_turn()
	if not report["end_popups"].is_empty():
		_spawn_popups(report["end_popups"])

	# Into the Breach Falling Stage Light environment impact!
	if not report["env_popups"].is_empty():
		if float(report["env_shake"]) > 0.0:
			_shake_stage(float(report["env_shake"]))
		_stage_arena.sync_from_engine(engine, true)
		_spawn_popups(report["env_popups"])
		for line in report["env_logs"]:
			_append_log("[color=#ffd166]%s[/color]" % String(line))
		await get_tree().create_timer(0.45 if not _cutin_overlay.fast_mode else 0.14).timeout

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
		await get_tree().create_timer(0.20 if not _cutin_overlay.fast_mode else 0.07).timeout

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
	dim.color = Color(0.02, 0.015, 0.04, 0.85)
	_modal_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780, 460)
	var border_col := Color(1.0, 0.86, 0.35) if engine.battle_won else Color(0.95, 0.25, 0.32)
	panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.08, 0.07, 0.15, 0.99), border_col, 3, 12, 26, 22))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	if not engine.battle_won:
		var title := Label.new()
		title.text = "✖ 등반 실패 — %s 쓰러짐" % engine.hero.display_name
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 28)
		title.add_theme_color_override("font_color", Color(1.0, 0.42, 0.46))
		vbox.add_child(title)

		var sub := Label.new()
		sub.text = "도달 층수: %d층 / 10층  ·  최종 덱: %d장  ·  보유 유물: %d개" % [
			engine.floor_num,
			engine.run_state.master_deck.size(),
			engine.run_state.relics.size(),
		]
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 16)
		vbox.add_child(sub)

		var retry_btn := Button.new()
		retry_btn.text = "캐릭터 편성 화면으로"
		retry_btn.custom_minimum_size = Vector2(220, 48)
		retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		retry_btn.pressed.connect(func() -> void:
			_modal_layer.visible = false
			return_to_setup_requested.emit()
		)
		vbox.add_child(retry_btn)

	elif engine.node_type == GameTypes.MapNodeType.BOSS:
		var title := Label.new()
		title.text = "★★★ 1구역 [네온 라이브 스테이지] 완전 정복!! ★★★"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 26)
		title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.38))
		vbox.add_child(title)

		var sub := Label.new()
		sub.text = "%s & 페이몬 서포터 팀이 최종 보스 [네온 오버로드]를 격파했습니다!\n최종 덱: %d장  ·  유물: %d개  ·  남은 HP: %d/%d" % [
			engine.hero.display_name,
			engine.run_state.master_deck.size(),
			engine.run_state.relics.size(),
			engine.run_state.hp,
			engine.run_state.max_hp,
		]
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 16)
		vbox.add_child(sub)

		var again_btn := Button.new()
		again_btn.text = "다른 3기생 캐릭터로 새 등반!"
		again_btn.custom_minimum_size = Vector2(260, 52)
		again_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		again_btn.pressed.connect(func() -> void:
			_modal_layer.visible = false
			return_to_setup_requested.emit()
		)
		vbox.add_child(again_btn)

	else:
		var elite_relic: RelicData = null
		if engine.node_type == GameTypes.MapNodeType.ELITE:
			elite_relic = engine.run_state.grant_random_relic()

		var title := Label.new()
		title.text = "★ 전투 승리! (+🪙 %dG 획득)" % engine.gold_reward
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 24)
		title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
		vbox.add_child(title)

		var sub_txt := "내 캐릭터 카드 · 1구역 특수 카드 · 서포트 카드 중 1장을 덱에 추가하거나 건너뛰세요."
		if elite_relic != null:
			sub_txt = "★ 엘리트 보상 유물 획득: [%s %s] — %s\n" % [elite_relic.icon_emoji, elite_relic.title, elite_relic.description] + sub_txt

		var sub := Label.new()
		sub.text = sub_txt
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.add_theme_font_size_override("font_size", 14)
		sub.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98))
		vbox.add_child(sub)

		var cards_row := HBoxContainer.new()
		cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
		cards_row.add_theme_constant_override("separation", 20)
		vbox.add_child(cards_row)

		var choices := engine.run_state.generate_card_rewards(3)
		for i in range(choices.size()):
			var c: CardData = choices[i]
			var cv := CardView.new()
			cv.setup(i, c, true, false)
			cv.card_clicked.connect(func(_idx: int) -> void:
				engine.run_state.master_deck.append(c.duplicate_card())
				_modal_layer.visible = false
				battle_completed.emit(true, false)
			)
			cards_row.add_child(cv)

		var skip_btn := Button.new()
		skip_btn.text = "카드 보상 건너뛰기 (Skip) → 등반 맵으로"
		skip_btn.custom_minimum_size = Vector2(310, 44)
		skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		skip_btn.pressed.connect(func() -> void:
			_modal_layer.visible = false
			battle_completed.emit(true, false)
		)
		vbox.add_child(skip_btn)

	_modal_layer.visible = true


func _on_toggle_fast_mode() -> void:
	_cutin_overlay.fast_mode = not _cutin_overlay.fast_mode
	_fast_btn.text = "컷인: OFF" if _cutin_overlay.fast_mode else "컷인: ON"


func _cancel_selection() -> void:
	selected_card_idx = -1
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
