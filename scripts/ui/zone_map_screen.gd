class_name ZoneMapScreen
extends Control

signal battle_node_selected(node_id: String, node_type: int, floor_num: int)
signal new_run_requested()

var run_state: RunState = null

var _hero_icon: TextureRect
var _status_label: Label
var _gold_label: Label
var _relic_box: HBoxContainer
var _deck_btn: Button
var _map_area: Control
var _edge_canvas: _EdgeCanvas
var _node_buttons: Dictionary = {}
var _modal_layer: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func bind_run(p_run: RunState) -> void:
	run_state = p_run
	refresh_map()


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
	scrim.color = Color(0.04, 0.035, 0.08, 0.78)
	add_child(scrim)

	# Top Run HUD Bar
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_bottom = 64.0
	top_bar.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.07, 0.06, 0.13, 0.96), Color(0.42, 0.36, 0.68, 0.9), 2, 0, 16, 6))
	add_child(top_bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	top_bar.add_child(hb)

	_hero_icon = TextureRect.new()
	_hero_icon.custom_minimum_size = Vector2(44, 48)
	_hero_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hero_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(_hero_icon)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 16)
	hb.add_child(_status_label)

	_gold_label = Label.new()
	_gold_label.add_theme_font_size_override("font_size", 16)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	hb.add_child(_gold_label)

	_relic_box = HBoxContainer.new()
	_relic_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_box.add_theme_constant_override("separation", 8)
	hb.add_child(_relic_box)

	_deck_btn = Button.new()
	_deck_btn.custom_minimum_size = Vector2(138, 38)
	_deck_btn.pressed.connect(_show_deck_modal)
	hb.add_child(_deck_btn)

	var reset_btn := Button.new()
	reset_btn.text = "캐릭 다시 선택"
	reset_btn.custom_minimum_size = Vector2(124, 38)
	reset_btn.pressed.connect(func() -> void: new_run_requested.emit())
	hb.add_child(reset_btn)

	# Zone Map Title Banner
	var hdr := Label.new()
	hdr.text = "1구역: 네온 라이브 스테이지 — 7층 등반 루트를 선택하세요 (빛나는 노드를 클릭!)"
	hdr.anchor_left = 0.0
	hdr.anchor_right = 1.0
	hdr.offset_top = 78.0
	hdr.offset_bottom = 112.0
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	add_child(hdr)

	# Branching Map Area
	_map_area = Control.new()
	_map_area.anchor_left = 0.0
	_map_area.anchor_right = 1.0
	_map_area.anchor_top = 0.0
	_map_area.anchor_bottom = 1.0
	_map_area.offset_left = 60.0
	_map_area.offset_right = -60.0
	_map_area.offset_top = 128.0
	_map_area.offset_bottom = -84.0
	add_child(_map_area)

	_edge_canvas = _EdgeCanvas.new()
	_edge_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edge_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_area.add_child(_edge_canvas)

	# Legend bar at bottom
	var legend := PanelContainer.new()
	legend.anchor_left = 0.0
	legend.anchor_right = 1.0
	legend.anchor_top = 1.0
	legend.anchor_bottom = 1.0
	legend.offset_top = -62.0
	legend.offset_left = 60.0
	legend.offset_right = -60.0
	legend.offset_bottom = -14.0
	legend.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.07, 0.06, 0.13, 0.92), Color(0.32, 0.28, 0.50, 0.8), 1, 8, 16, 6))
	add_child(legend)

	var leg_lbl := Label.new()
	leg_lbl.text = "⚔ 전투: 골드+카드 파밍   |   💀 엘리트: 희귀 카드+유물   |   🛒 상점: 카드/유물 구매 · 기본 카드 제거   |   🔥 휴식: 회복 · 스트레스 진정 · 카드 강화(+)   |   ❓ 이벤트: 3기생 선택지   |   👑 보스: 구역 정복!"
	leg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	leg_lbl.add_theme_font_size_override("font_size", 13)
	leg_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	legend.add_child(leg_lbl)

	# Overlay Modal Layer (Shop, Rest, Event, Deck Viewer)
	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.visible = false
	_modal_layer.z_index = 60
	add_child(_modal_layer)


func refresh_map() -> void:
	if run_state == null:
		return

	if ResourceLoader.exists(run_state.main_member.portrait_path):
		_hero_icon.texture = ResourceLoader.load(run_state.main_member.portrait_path)

	var sup_names: Array = []
	for s in run_state.supporters:
		sup_names.append(s.short_name)

	_status_label.text = "%s (서포트: %s)   ♥ HP %d/%d   ⚡ 스트레스 %d/100" % [
		run_state.main_member.short_name,
		"·".join(sup_names),
		run_state.hp,
		run_state.max_hp,
		run_state.stress,
	]
	_gold_label.text = "🪙 %dG" % run_state.gold
	_deck_btn.text = "내 덱 보기 (%d장)" % run_state.master_deck.size()

	# Refresh relic strip
	for c in _relic_box.get_children():
		c.queue_free()
	if run_state.relics.is_empty():
		var none_lbl := Label.new()
		none_lbl.text = "보유 유물 없음 (엘리트·상점·이벤트에서 획득)"
		none_lbl.add_theme_font_size_override("font_size", 12)
		none_lbl.add_theme_color_override("font_color", Color(0.55, 0.56, 0.68))
		_relic_box.add_child(none_lbl)
	else:
		for r in run_state.relics:
			var relic: RelicData = r
			var pill := PanelContainer.new()
			pill.tooltip_text = "%s: %s" % [relic.title, relic.description]
			pill.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.16, 0.12, 0.24, 0.95), relic.accent_color, 2, 6, 8, 2))
			var rl := Label.new()
			rl.text = "%s %s" % [relic.icon_emoji, relic.title]
			rl.add_theme_font_size_override("font_size", 12)
			rl.add_theme_color_override("font_color", relic.accent_color)
			pill.add_child(rl)
			_relic_box.add_child(pill)

	# Rebuild node buttons & connecting lines
	for btn in _node_buttons.values():
		btn.queue_free()
	_node_buttons.clear()

	var area_w := 1480.0
	var area_h := 688.0
	var avail := run_state.get_available_next_node_ids()
	var positions: Dictionary = {}

	for nid in run_state.map_nodes.keys():
		var nd: Dictionary = run_state.map_nodes[nid]
		var px := 96.0 + float(nd["norm_x"]) * (area_w - 192.0)
		var py := 48.0 + float(nd["norm_y"]) * (area_h - 96.0)
		positions[nid] = Vector2(px, py)

	_edge_canvas.setup_edges(run_state.map_nodes, positions, run_state.current_node_id, run_state.visited_nodes, avail)

	for nid in run_state.map_nodes.keys():
		var nd: Dictionary = run_state.map_nodes[nid]
		var ntype: int = int(nd["type"])
		var is_avail: bool = (nid in avail)
		var is_visited: bool = bool(nd["visited"])
		var is_current: bool = (nid == run_state.current_node_id)

		var btn := Button.new()
		var bw := 152.0 if ntype == GameTypes.MapNodeType.BOSS else 128.0
		var bh := 76.0 if ntype == GameTypes.MapNodeType.BOSS else 64.0
		btn.size = Vector2(bw, bh)
		var center: Vector2 = positions[nid]
		btn.position = center - btn.size * 0.5
		btn.text = "%d층\n%s" % [int(nd["floor"]), GameTypes.get_node_type_label(ntype)]
		btn.add_theme_font_size_override("font_size", 14 if ntype == GameTypes.MapNodeType.BOSS else 13)

		var base_col := GameTypes.get_node_type_color(ntype)
		if is_avail:
			btn.add_theme_stylebox_override("normal", UITheme.make_box(Color(0.16, 0.13, 0.28, 0.98), Color(1.0, 0.90, 0.34), 4, 12))
			btn.add_theme_stylebox_override("hover", UITheme.make_box(Color(0.24, 0.18, 0.40, 1.0), Color(1.0, 0.98, 0.65), 4, 12))
			btn.disabled = false
		elif is_current:
			btn.add_theme_stylebox_override("disabled", UITheme.make_box(Color(0.14, 0.28, 0.24, 0.96), Color(0.42, 0.96, 0.72), 3, 12))
			btn.disabled = true
		elif is_visited:
			btn.add_theme_stylebox_override("disabled", UITheme.make_box(Color(0.08, 0.10, 0.16, 0.72), Color(0.35, 0.55, 0.65, 0.6), 2, 12))
			btn.disabled = true
		else:
			btn.add_theme_stylebox_override("disabled", UITheme.make_box(Color(0.08, 0.07, 0.14, 0.85), Color(base_col.r, base_col.g, base_col.b, 0.55), 2, 12))
			btn.disabled = true

		btn.pressed.connect(func() -> void: _on_node_clicked(nid))
		_map_area.add_child(btn)
		_node_buttons[nid] = btn


func _on_node_clicked(node_id: String) -> void:
	var nd: Dictionary = run_state.map_nodes[node_id]
	var ntype: int = int(nd["type"])
	var fnum: int = int(nd["floor"])

	match ntype:
		GameTypes.MapNodeType.BATTLE, GameTypes.MapNodeType.ELITE, GameTypes.MapNodeType.BOSS:
			battle_node_selected.emit(node_id, ntype, fnum)
		GameTypes.MapNodeType.SHOP:
			_open_shop_modal(node_id)
		GameTypes.MapNodeType.REST:
			_open_rest_modal(node_id)
		GameTypes.MapNodeType.EVENT:
			_open_event_modal(node_id)


# ---------------------------------------------------------------------------
# SHOP MODAL (Buy Character/Zone/Support Cards & Relics + Remove Card!)
# ---------------------------------------------------------------------------
func _open_shop_modal(node_id: String) -> void:
	var inv := run_state.generate_shop_inventory()
	_render_shop(node_id, inv)


func _render_shop(node_id: String, inv: Dictionary) -> void:
	var vbox := _prepare_modal(960, 610, Color(1.0, 0.82, 0.34))

	var top := HBoxContainer.new()
	vbox.add_child(top)
	var title := Label.new()
	title.text = "🛒 백스테이지 상점 — 보유 골드: %dG" % run_state.gold
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
	top.add_child(title)

	var leave_btn := Button.new()
	leave_btn.text = "상점 나가기 →"
	leave_btn.custom_minimum_size = Vector2(150, 40)
	leave_btn.pressed.connect(func() -> void:
		_modal_layer.visible = false
		run_state.mark_node_completed(node_id)
		refresh_map()
	)
	top.add_child(leave_btn)

	# Cards row
	var c_lbl := Label.new()
	c_lbl.text = "판매 카드 (클릭해서 구매)"
	c_lbl.add_theme_font_size_override("font_size", 14)
	c_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
	vbox.add_child(c_lbl)

	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 18)
	vbox.add_child(cards_row)

	var sale_cards: Array = inv["cards"]
	for i in range(sale_cards.size()):
		var entry: Dictionary = sale_cards[i]
		var col_box := VBoxContainer.new()
		col_box.alignment = BoxContainer.ALIGNMENT_CENTER
		col_box.add_theme_constant_override("separation", 6)
		cards_row.add_child(col_box)

		var c: CardData = entry["card"]
		var cv := CardView.new()
		cv.setup(i, c, true, false)
		if bool(entry["sold"]):
			cv.modulate = Color(0.4, 0.4, 0.45, 0.6)
		col_box.add_child(cv)

		var buy_btn := Button.new()
		var price: int = int(entry["price"])
		buy_btn.text = "구매 완료" if bool(entry["sold"]) else "🪙 %dG 구매" % price
		buy_btn.disabled = bool(entry["sold"]) or run_state.gold < price
		buy_btn.pressed.connect(func() -> void:
			run_state.gold -= price
			entry["sold"] = true
			run_state.master_deck.append(c.duplicate_card())
			refresh_map()
			_render_shop(node_id, inv)
		)
		col_box.add_child(buy_btn)

	# Relics & Card Removal row
	var bot_row := HBoxContainer.new()
	bot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_row.add_theme_constant_override("separation", 16)
	vbox.add_child(bot_row)

	for r_entry in inv["relics"]:
		var relic: RelicData = r_entry["relic"]
		var price: int = int(r_entry["price"])
		var r_btn := Button.new()
		r_btn.custom_minimum_size = Vector2(280, 74)
		r_btn.text = "%s %s (%s)\n%s" % [
			relic.icon_emoji,
			relic.title,
			"품절" if bool(r_entry["sold"]) else "%dG" % price,
			relic.description,
		]
		r_btn.disabled = bool(r_entry["sold"]) or run_state.gold < price
		r_btn.pressed.connect(func() -> void:
			run_state.gold -= price
			r_entry["sold"] = true
			run_state.add_relic(relic)
			refresh_map()
			_render_shop(node_id, inv)
		)
		bot_row.add_child(r_btn)

	var rem_price: int = int(inv["remove_price"])
	var rem_btn := Button.new()
	rem_btn.custom_minimum_size = Vector2(260, 74)
	rem_btn.text = "🗑 덱에서 카드 1장 제거 (%s)\n필요 없는 기본 카드를 덜어내 덱 압축!" % ("사용 완료" if bool(inv["removed_used"]) else "%dG" % rem_price)
	rem_btn.disabled = bool(inv["removed_used"]) or run_state.gold < rem_price or run_state.master_deck.size() <= 5
	rem_btn.pressed.connect(func() -> void:
		_open_card_picker("제거할 카드 1장을 선택하세요 (🪙 %dG)" % rem_price, false, func(idx: int) -> void:
			if idx >= 0 and idx < run_state.master_deck.size():
				run_state.gold -= rem_price
				run_state.master_deck.remove_at(idx)
				inv["removed_used"] = true
			refresh_map()
			_render_shop(node_id, inv)
		)
	)
	bot_row.add_child(rem_btn)


# ---------------------------------------------------------------------------
# REST MODAL (Heal / Calm Stress / Upgrade Card +)
# ---------------------------------------------------------------------------
func _open_rest_modal(node_id: String) -> void:
	var vbox := _prepare_modal(780, 420, Color(0.38, 0.94, 0.58))

	var title := Label.new()
	title.text = "🔥 휴식처 — 백스테이지 모닥불"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.45, 0.96, 0.62))
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "현재 상태: ♥ HP %d / %d  ·  ⚡ 스트레스 %d / 100\n다음 전투를 대비해 1가지 행동을 선택하세요." % [run_state.hp, run_state.max_hp, run_state.stress]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	vbox.add_child(sub)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	vbox.add_child(row)

	var heal_amt := int(round(float(run_state.max_hp) * 0.35))
	var b1 := Button.new()
	b1.custom_minimum_size = Vector2(220, 128)
	b1.text = "♥ 휴식하기\n\nHP +%d 회복\n(최대 체력의 35%%)" % heal_amt
	b1.pressed.connect(func() -> void:
		run_state.hp = mini(run_state.max_hp, run_state.hp + heal_amt)
		_modal_layer.visible = false
		run_state.mark_node_completed(node_id)
		refresh_map()
	)
	row.add_child(b1)

	var b2 := Button.new()
	b2.custom_minimum_size = Vector2(220, 128)
	b2.text = "☕ 멘탈 진정\n\n스트레스 -45 대폭 감소!\n(붕괴 예방)"
	b2.pressed.connect(func() -> void:
		run_state.stress = maxi(0, run_state.stress - 45)
		_modal_layer.visible = false
		run_state.mark_node_completed(node_id)
		refresh_map()
	)
	row.add_child(b2)

	var b3 := Button.new()
	b3.custom_minimum_size = Vector2(220, 128)
	b3.text = "⚒ 카드 강화 (+)\n\n덱의 카드 1장을 선택해\n위력/효과 영구 강화!"
	b3.pressed.connect(func() -> void:
		_open_card_picker("강화(+)할 카드를 1장 선택하세요", true, func(idx: int) -> void:
			if idx >= 0 and idx < run_state.master_deck.size():
				run_state.master_deck[idx].apply_upgrade()
				_modal_layer.visible = false
				run_state.mark_node_completed(node_id)
				refresh_map()
			else:
				_open_rest_modal(node_id)
		)
	)
	row.add_child(b3)


# ---------------------------------------------------------------------------
# HOLOLIVE GEN 3 RANDOM EVENT MODAL
# ---------------------------------------------------------------------------
func _open_event_modal(node_id: String) -> void:
	var events := ContentDB.create_event_pool()
	var ev: Dictionary = events[run_state.rng.randi_range(0, events.size() - 1)]

	var vbox := _prepare_modal(740, 390, Color(0.84, 0.45, 0.98))

	var title := Label.new()
	title.text = "❓ 이벤트 — " + String(ev["title"])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.92, 0.65, 1.0))
	vbox.add_child(title)

	var body := Label.new()
	body.text = String(ev["body"])
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 16)
	vbox.add_child(body)

	for ch in ev["choices"]:
		var choice: Dictionary = ch
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(620, 56)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.text = String(choice["label"])
		var g_cost := int(choice.get("gold", 0))
		if g_cost < 0 and run_state.gold < absi(g_cost):
			btn.disabled = true
			btn.text += " (골드 부족)"
		btn.pressed.connect(func() -> void:
			_apply_event_choice(choice)
			_modal_layer.visible = false
			run_state.mark_node_completed(node_id)
			refresh_map()
		)
		vbox.add_child(btn)


func _apply_event_choice(choice: Dictionary) -> void:
	if choice.has("gold"):
		run_state.gold = maxi(0, run_state.gold + int(choice["gold"]))
	if choice.has("max_hp"):
		run_state.max_hp += int(choice["max_hp"])
	if choice.has("heal"):
		run_state.hp = mini(run_state.max_hp, run_state.hp + int(choice["heal"]))
	if choice.has("stress"):
		run_state.stress = clampi(run_state.stress + int(choice["stress"]), 0, 99)
	if bool(choice.get("grant_relic", false)):
		run_state.grant_random_relic()
	if bool(choice.get("add_golden_key", false)):
		run_state.master_deck.append(ContentDB.create_golden_key_card())
	if bool(choice.get("upgrade_random", false)):
		var upgradables: Array = []
		for c in run_state.master_deck:
			if c.can_upgrade():
				upgradables.append(c)
		if not upgradables.is_empty():
			upgradables[run_state.rng.randi_range(0, upgradables.size() - 1)].apply_upgrade()


# ---------------------------------------------------------------------------
# DECK VIEWER & CARD PICKER (for Upgrade / Shop Remove)
# ---------------------------------------------------------------------------
func _show_deck_modal() -> void:
	_open_card_picker("내 현재 덱 (%d장)" % run_state.master_deck.size(), false, func(_idx: int) -> void:
		_modal_layer.visible = false
	, true)


func _open_card_picker(header_text: String, only_upgradable: bool, callback: Callable, view_only: bool = false) -> void:
	var vbox := _prepare_modal(1040, 620, Color(0.45, 0.85, 1.0))

	var top := HBoxContainer.new()
	vbox.add_child(top)
	var lbl := Label.new()
	lbl.text = header_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	top.add_child(lbl)

	var close_btn := Button.new()
	close_btn.text = "닫기" if view_only else "취소"
	close_btn.custom_minimum_size = Vector2(100, 36)
	close_btn.pressed.connect(func() -> void:
		if view_only:
			_modal_layer.visible = false
		else:
			callback.call(-1)
	)
	top.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)

	for i in range(run_state.master_deck.size()):
		var c: CardData = run_state.master_deck[i]
		if only_upgradable and not c.can_upgrade():
			continue
		var cv := CardView.new()
		cv.setup(i, c, true, false)
		if not view_only:
			var captured_idx := i
			cv.card_clicked.connect(func(_ci: int) -> void:
				callback.call(captured_idx)
			)
		grid.add_child(cv)


func _prepare_modal(w: float, h: float, border_col: Color) -> VBoxContainer:
	for c in _modal_layer.get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.015, 0.04, 0.85)
	_modal_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(w, h)
	panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.08, 0.07, 0.15, 0.99), border_col, 3, 14, 24, 20))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	_modal_layer.visible = true
	return vbox


class _EdgeCanvas extends Control:
	var nodes: Dictionary = {}
	var positions: Dictionary = {}
	var current_id: String = ""
	var visited: Array = []
	var avail: Array = []

	func setup_edges(p_nodes: Dictionary, p_pos: Dictionary, p_cur: String, p_vis: Array, p_avail: Array) -> void:
		nodes = p_nodes
		positions = p_pos
		current_id = p_cur
		visited = p_vis
		avail = p_avail
		queue_redraw()

	func _draw() -> void:
		for nid in nodes.keys():
			var nd: Dictionary = nodes[nid]
			if not positions.has(nid):
				continue
			var p1: Vector2 = positions[nid]
			for nxt in nd.get("next", []):
				var nxt_id := String(nxt)
				if not positions.has(nxt_id):
					continue
				var p2: Vector2 = positions[nxt_id]
				var col := Color(0.35, 0.32, 0.54, 0.55)
				var w := 3.0
				if nid == current_id and nxt_id in avail:
					col = Color(1.0, 0.88, 0.34, 0.95)
					w = 5.0
				elif nid in visited and nxt_id in visited:
					col = Color(0.42, 0.92, 0.82, 0.85)
					w = 4.0
				draw_line(p1, p2, col, w, true)
