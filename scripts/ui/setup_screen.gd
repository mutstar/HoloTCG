class_name SetupScreen
extends Control

signal run_requested(main_member: MemberData, supporters: Array)

var roster: Array = []
var selected_main_id: String = "pekora"
var selected_supporter_ids: Array = ["noel", "flare"]

var _hero_cards: Dictionary = {}
var _sup_row: HBoxContainer
var _deck_preview_label: Label
var _start_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	roster = ContentDB.create_gen3_roster()
	_build_ui()
	_refresh_selection()


func _build_ui() -> void:
	var bg_tex := TextureRect.new()
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/bg/neon_stage_bg.png"):
		bg_tex.texture = ResourceLoader.load("res://assets/bg/neon_stage_bg.png")
	add_child(bg_tex)

	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.04, 0.03, 0.08, 0.72)
	add_child(scrim)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 44.0
	vbox.offset_right = -44.0
	vbox.offset_top = 26.0
	vbox.offset_bottom = -24.0
	vbox.add_theme_constant_override("separation", 14)
	add_child(vbox)

	# Title banner
	var title := Label.new()
	title.text = "★  HoloTCG : DARKEST STAGE  ★"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	title.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.06))
	title.add_theme_constant_override("outline_size", 7)
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "메인 3기생 1명 + 공중 부유 페이몬 서포터 2명을 편성해 [1구역: 네온 라이브 스테이지 (7층)]을 등반하세요!"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.84, 0.88, 0.98))
	vbox.add_child(subtitle)

	# Step 1: Main Hero Select
	var s1_lbl := Label.new()
	s1_lbl.text = "1. 메인 캐릭터 선택 (3×3 무대 직접 조작 · 고유 출발 덱)"
	s1_lbl.add_theme_font_size_override("font_size", 16)
	s1_lbl.add_theme_color_override("font_color", Color(0.45, 0.92, 1.0))
	vbox.add_child(s1_lbl)

	var hero_row := HBoxContainer.new()
	hero_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_row.add_theme_constant_override("separation", 18)
	vbox.add_child(hero_row)

	for m in roster:
		var member: MemberData = m
		var panel := _make_hero_card(member)
		hero_row.add_child(panel)
		_hero_cards[member.id] = panel

	# Step 2: Paimon Supporters Select
	var s2_lbl := Label.new()
	s2_lbl.text = "2. 페이몬 서포터 편성 (최대 2명 선택 — 전투 중 공중 부유 & [★ 콜라보 찬스] 황금열쇠 난입!)"
	s2_lbl.add_theme_font_size_override("font_size", 16)
	s2_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.34))
	vbox.add_child(s2_lbl)

	_sup_row = HBoxContainer.new()
	_sup_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_sup_row.add_theme_constant_override("separation", 16)
	vbox.add_child(_sup_row)

	# Step 3: Starter Deck Summary + Launch Button
	var bottom_panel := PanelContainer.new()
	bottom_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.08, 0.07, 0.15, 0.94), Color(0.46, 0.40, 0.72, 0.9), 2, 10, 18, 12))
	vbox.add_child(bottom_panel)

	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 20)
	bottom_panel.add_child(bot_row)

	_deck_preview_label = Label.new()
	_deck_preview_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deck_preview_label.add_theme_font_size_override("font_size", 14)
	_deck_preview_label.add_theme_color_override("font_color", Color(0.90, 0.92, 0.98))
	bot_row.add_child(_deck_preview_label)

	_start_btn = Button.new()
	_start_btn.text = "★ 1구역 등반 출발! ▶"
	_start_btn.custom_minimum_size = Vector2(260, 62)
	_start_btn.add_theme_font_size_override("font_size", 20)
	_start_btn.add_theme_stylebox_override("normal", UITheme.make_box(Color(0.68, 0.18, 0.44, 0.98), Color(1.0, 0.88, 0.38, 1.0), 3, 12))
	_start_btn.add_theme_stylebox_override("hover", UITheme.make_box(Color(0.84, 0.24, 0.54, 1.0), Color(1.0, 0.96, 0.65, 1.0), 4, 12))
	_start_btn.pressed.connect(_on_start_pressed)
	bot_row.add_child(_start_btn)


func _make_hero_card(member: MemberData) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(340, 326)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_select_main(member.id)
	)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)

	var spr := TextureRect.new()
	spr.custom_minimum_size = Vector2(140, 146)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(member.portrait_path):
		spr.texture = ResourceLoader.load(member.portrait_path)
	vb.add_child(spr)

	var name_lbl := Label.new()
	name_lbl.text = "%s  (HP %d)" % [member.display_name, member.max_hp]
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 18)
	name_lbl.add_theme_color_override("font_color", member.accent_color)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(name_lbl)

	var role_lbl := Label.new()
	role_lbl.text = member.role_label
	role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role_lbl.add_theme_font_size_override("font_size", 13)
	role_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	role_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(role_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = member.archetype_summary
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 13)
	desc_lbl.add_theme_color_override("font_color", Color(0.86, 0.88, 0.95))
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(desc_lbl)

	var awake_lbl := Label.new()
	awake_lbl.text = "★ 각성: " + member.awakening_title
	awake_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	awake_lbl.add_theme_font_size_override("font_size", 12)
	awake_lbl.add_theme_color_override("font_color", Color(0.75, 0.86, 1.0))
	awake_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(awake_lbl)

	return panel


func _select_main(member_id: String) -> void:
	selected_main_id = member_id
	selected_supporter_ids.erase(member_id)
	for m in roster:
		if selected_supporter_ids.size() >= 2:
			break
		if m.id != selected_main_id and m.id not in selected_supporter_ids:
			selected_supporter_ids.append(m.id)
	_refresh_selection()


func _toggle_supporter(sup_id: String) -> void:
	if sup_id in selected_supporter_ids:
		if selected_supporter_ids.size() > 1:
			selected_supporter_ids.erase(sup_id)
	else:
		if selected_supporter_ids.size() >= 2:
			selected_supporter_ids.pop_front()
		selected_supporter_ids.append(sup_id)
	_refresh_selection()


func _refresh_selection() -> void:
	for m in roster:
		var member: MemberData = m
		var panel: PanelContainer = _hero_cards[member.id]
		var is_sel := (member.id == selected_main_id)
		var bg := Color(0.16, 0.14, 0.28, 0.96) if is_sel else Color(0.08, 0.07, 0.14, 0.88)
		var border := Color(1.0, 0.88, 0.32) if is_sel else Color(0.30, 0.28, 0.44)
		panel.add_theme_stylebox_override("panel", UITheme.make_box(bg, border, 4 if is_sel else 2, 12, 14, 12))

	# Rebuild supporter selector cards (remaining 3 members)
	for child in _sup_row.get_children():
		child.queue_free()

	for m in roster:
		var sup: MemberData = m
		if sup.id == selected_main_id:
			continue
		var picked := (sup.id in selected_supporter_ids)
		var sp := PanelContainer.new()
		sp.custom_minimum_size = Vector2(460, 114)
		sp.mouse_filter = Control.MOUSE_FILTER_STOP
		var bg := Color(0.20, 0.15, 0.08, 0.96) if picked else Color(0.08, 0.07, 0.14, 0.86)
		var border := Color(1.0, 0.82, 0.28) if picked else Color(0.30, 0.28, 0.44)
		sp.add_theme_stylebox_override("panel", UITheme.make_box(bg, border, 3 if picked else 2, 10, 12, 8))
		sp.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_toggle_supporter(sup.id)
		)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp.add_child(hb)

		var spr := TextureRect.new()
		spr.custom_minimum_size = Vector2(78, 84)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(sup.portrait_path):
			spr.texture = ResourceLoader.load(sup.portrait_path)
		hb.add_child(spr)

		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", 3)
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(tv)

		var t1 := Label.new()
		t1.text = "%s %s — %s" % ["[편성됨 ★]" if picked else "[대기]", sup.short_name, sup.support_title]
		t1.add_theme_font_size_override("font_size", 15)
		t1.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42) if picked else Color(0.75, 0.78, 0.88))
		t1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(t1)

		var t2 := Label.new()
		t2.text = sup.support_desc
		t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t2.add_theme_font_size_override("font_size", 12)
		t2.add_theme_color_override("font_color", Color(0.86, 0.88, 0.95))
		t2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(t2)

		_sup_row.add_child(sp)

	# Update starter deck summary
	var main_m := ContentDB.get_member_by_id(selected_main_id)
	var deck := ContentDB.create_starting_deck_for(selected_main_id)
	var counts: Dictionary = {}
	for c in deck:
		counts[c.title] = int(counts.get(c.title, 0)) + 1
	var parts: Array = []
	for k in counts.keys():
		parts.append("%s ×%d" % [String(k), int(counts[k])])
	var sup_names: Array = []
	for sid in selected_supporter_ids:
		sup_names.append(ContentDB.get_member_by_id(String(sid)).short_name)

	_deck_preview_label.text = (
		"메인: %s  |  페이몬 서포터: %s  |  구역: 1구역 네온 라이브 스테이지 (7층)\n출발 덱 (%d장): %s"
		% [main_m.display_name, " · ".join(sup_names), deck.size(), " / ".join(parts)]
	)


func _on_start_pressed() -> void:
	var main_m := ContentDB.get_member_by_id(selected_main_id)
	var sups: Array = []
	for sid in selected_supporter_ids:
		sups.append(ContentDB.get_member_by_id(String(sid)))
	run_requested.emit(main_m, sups)
