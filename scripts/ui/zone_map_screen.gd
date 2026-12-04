class_name ZoneMapScreen
extends Control

signal battle_node_selected(node_id: String, node_type: int, floor_num: int)
signal new_run_requested()

const ROOM_W := 268.0
const ROOM_H := 112.0
const TOWER_LEFT := 172.0    # Left margin for 1F..10F elevation ruler; 172 + 5*268 = 1512
const TOWER_BOTTOM := 1270.0 # 150px rooftop sky headroom + 10 floors * 112px = 1270
const CANVAS_W := 1580.0
const CANVAS_H := 1340.0     # 1270 + 70px obsidian courtyard base

var run_state: RunState = null

var _hero_icon: TextureRect
var _status_label: Label
var _gold_label: Label
var _alert_label: Label
var _relic_box: HBoxContainer
var _deck_btn: Button
var _tower_scroll: ScrollContainer
var _tower_area: Control
var _tower_canvas: _ProceduralTowerCanvas
var _hero_marker: _TowerHeroMarker
var _focus_hero_btn: Button
var _room_widgets: Dictionary = {}
var _modal_layer: Control
var _scroll_tween: Tween = null
var _scroll_request_id: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func bind_run(p_run: RunState) -> void:
	run_state = p_run
	refresh_map(false)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.025, 0.06, 1.0)
	add_child(bg)

	# 1. TOP RUN HUD BAR (58px)
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_bottom = 58.0
	top_bar.z_index = 20
	top_bar.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.06, 0.05, 0.12, 0.97), Color(0.45, 0.38, 0.72, 0.92), 2, 0, 14, 5))
	add_child(top_bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	top_bar.add_child(hb)

	_hero_icon = TextureRect.new()
	_hero_icon.custom_minimum_size = Vector2(40, 44)
	_hero_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hero_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(_hero_icon)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 15)
	hb.add_child(_status_label)

	_gold_label = Label.new()
	_gold_label.add_theme_font_size_override("font_size", 15)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	hb.add_child(_gold_label)

	_alert_label = Label.new()
	_alert_label.add_theme_font_size_override("font_size", 13)
	hb.add_child(_alert_label)

	_relic_box = HBoxContainer.new()
	_relic_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_box.add_theme_constant_override("separation", 6)
	hb.add_child(_relic_box)

	_deck_btn = Button.new()
	_deck_btn.custom_minimum_size = Vector2(132, 36)
	_deck_btn.pressed.connect(_show_deck_modal)
	hb.add_child(_deck_btn)

	var reset_btn := Button.new()
	reset_btn.text = "캐릭 다시 선택"
	reset_btn.custom_minimum_size = Vector2(118, 36)
	reset_btn.pressed.connect(func() -> void: new_run_requested.emit())
	hb.add_child(reset_btn)

	# 2. SCROLLABLE PROCEDURAL 10-STORY TOWER CUTAWAY AREA (y: 58..854, viewport 796px)
	_tower_scroll = ScrollContainer.new()
	_tower_scroll.anchor_left = 0.0
	_tower_scroll.anchor_right = 1.0
	_tower_scroll.anchor_top = 0.0
	_tower_scroll.anchor_bottom = 1.0
	_tower_scroll.offset_top = 58.0
	_tower_scroll.offset_bottom = -46.0
	_tower_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tower_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(_tower_scroll)

	_tower_area = Control.new()
	_tower_area.custom_minimum_size = Vector2(CANVAS_W, CANVAS_H)
	_tower_area.size = Vector2(CANVAS_W, CANVAS_H)
	_tower_scroll.add_child(_tower_area)

	_tower_canvas = _ProceduralTowerCanvas.new()
	_tower_canvas.custom_minimum_size = Vector2(CANVAS_W, CANVAS_H)
	_tower_canvas.size = Vector2(CANVAS_W, CANVAS_H)
	_tower_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tower_area.add_child(_tower_canvas)

	_hero_marker = _TowerHeroMarker.new()
	_hero_marker.z_index = 25
	_tower_area.add_child(_hero_marker)

	# 3. BOTTOM GUIDE BAR (46px) with quick camera scroll controls
	var legend := PanelContainer.new()
	legend.anchor_left = 0.0
	legend.anchor_right = 1.0
	legend.anchor_top = 1.0
	legend.anchor_bottom = 1.0
	legend.offset_top = -46.0
	legend.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.05, 0.04, 0.10, 0.96), Color(0.36, 0.30, 0.56, 0.85), 2, 0, 14, 4))
	add_child(legend)

	var leg_hb := HBoxContainer.new()
	leg_hb.add_theme_constant_override("separation", 10)
	legend.add_child(leg_hb)

	var leg_lbl := Label.new()
	leg_lbl.text = "🏰 10층 절차적 고딕 콘서트 타워: 마우스 휠로 전 층 탐색! 좌/우 복도 · 위/아래 계단으로 10층 옥상 👑 보스까지 등반하세요!"
	leg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leg_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	leg_lbl.add_theme_font_size_override("font_size", 13)
	leg_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.98))
	leg_hb.add_child(leg_lbl)

	var roof_btn := Button.new()
	roof_btn.text = "▲ 10층 옥상 보기"
	roof_btn.custom_minimum_size = Vector2(138, 32)
	roof_btn.add_theme_font_size_override("font_size", 12)
	roof_btn.pressed.connect(func() -> void: scroll_to_top(true))
	leg_hb.add_child(roof_btn)

	_focus_hero_btn = Button.new()
	_focus_hero_btn.text = "📍 현재 층 (1층)"
	_focus_hero_btn.custom_minimum_size = Vector2(136, 32)
	_focus_hero_btn.add_theme_font_size_override("font_size", 12)
	_focus_hero_btn.pressed.connect(func() -> void: scroll_to_current_room(true))
	leg_hb.add_child(_focus_hero_btn)

	# 4. MODAL LAYER
	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.visible = false
	_modal_layer.z_index = 60
	add_child(_modal_layer)


static func get_room_rect(floor_num: int, col: int) -> Rect2:
	var x := TOWER_LEFT + float(col) * ROOM_W
	var y := TOWER_BOTTOM - float(floor_num) * ROOM_H
	return Rect2(x, y, ROOM_W, ROOM_H)


func refresh_map(animate_hero: bool = true) -> void:
	if run_state == null:
		return

	if ResourceLoader.exists(run_state.main_member.portrait_path):
		_hero_icon.texture = ResourceLoader.load(run_state.main_member.portrait_path)

	var sup := run_state.get_supporter()
	var sup_txt := sup.short_name if sup != null else "없음"
	_status_label.text = "%s × 짝꿍 %s   ♥ HP %d/%d   ⚡ 스트레스 %d/100" % [
		run_state.main_member.short_name,
		sup_txt,
		run_state.hp,
		run_state.max_hp,
		run_state.stress,
	]
	_gold_label.text = "🪙 %dG" % run_state.gold
	if run_state.alert_level > 0:
		_alert_label.text = "⚠ 타워 경보 Lv.%d (적 HP +%d)" % [run_state.alert_level, run_state.alert_level * 4]
		_alert_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.42))
	else:
		_alert_label.text = "탐험 %d방 (경보 안전)" % run_state.rooms_explored
		_alert_label.add_theme_color_override("font_color", Color(0.55, 0.92, 0.78))

	_deck_btn.text = "내 덱 보기 (%d장)" % run_state.master_deck.size()

	for c in _relic_box.get_children():
		c.queue_free()
	for r in run_state.relics:
		var relic: RelicData = r
		var pill := PanelContainer.new()
		pill.tooltip_text = "%s: %s" % [relic.title, relic.description]
		pill.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.16, 0.12, 0.24, 0.95), relic.accent_color, 2, 6, 7, 2))
		var rl := Label.new()
		rl.text = "%s %s" % [relic.icon_emoji, relic.title]
		rl.add_theme_font_size_override("font_size", 11)
		rl.add_theme_color_override("font_color", relic.accent_color)
		pill.add_child(rl)
		_relic_box.add_child(pill)

	for w in _room_widgets.values():
		w.queue_free()
	_room_widgets.clear()

	var cur_node: Dictionary = run_state.map_nodes[run_state.current_node_id]
	var cur_floor: int = int(cur_node["floor"])
	var cur_col: int = int(cur_node["col"])
	var avail := run_state.get_available_next_node_ids()
	var rects: Dictionary = {}

	for nid_v in run_state.map_nodes.keys():
		var nid := String(nid_v)
		var nd: Dictionary = run_state.map_nodes[nid]
		rects[nid] = get_room_rect(int(nd["floor"]), int(nd["col"]))

	_tower_canvas.setup_tower(run_state.map_nodes, rects, run_state.current_node_id, avail)

	for nid_v in run_state.map_nodes.keys():
		var nid := String(nid_v)
		var nd: Dictionary = run_state.map_nodes[nid]
		var fnum: int = int(nd["floor"])
		var col: int = int(nd["col"])
		var ntype: int = int(nd["type"])
		var is_cur: bool = (nid == run_state.current_node_id)
		var is_avail: bool = (nid in avail)
		var is_cleared: bool = bool(nd["cleared"])
		var is_start: bool = bool(nd["is_start"])

		var r: Rect2 = rects[nid]
		var btn := Button.new()
		var bw := 152.0
		var bh := 48.0
		btn.size = Vector2(bw, bh)
		btn.position = Vector2(r.position.x + r.size.x - bw - 14.0, r.position.y + r.size.y * 0.5 - bh * 0.5 + 4.0)

		var dir_prefix := ""
		if is_avail:
			if fnum > cur_floor:
				dir_prefix = "▲ "
			elif fnum < cur_floor:
				dir_prefix = "▼ "
			elif col < cur_col:
				dir_prefix = "◀ "
			elif col > cur_col:
				dir_prefix = "▶ "

		var room_label := "🚪 로비" if is_start else GameTypes.get_node_type_label(ntype)
		if is_cur:
			btn.text = "● 현재 방\n%s" % room_label
		elif is_cleared:
			btn.text = "%s%s\n✓ 통과" % [dir_prefix, room_label]
		else:
			btn.text = "%s%d층 %s" % [dir_prefix, fnum, room_label]

		btn.add_theme_font_size_override("font_size", 12)
		var accent := Color(0.55, 0.90, 1.0) if is_start else GameTypes.get_node_type_color(ntype)

		if is_cur:
			btn.add_theme_stylebox_override("disabled", UITheme.make_box(Color(0.08, 0.24, 0.22, 0.90), Color(0.42, 0.98, 0.72), 3, 6))
			btn.add_theme_color_override("font_disabled_color", Color(0.88, 1.0, 0.94))
			btn.disabled = true
		elif is_avail:
			var bg_col := Color(0.09, 0.14, 0.22, 0.88) if is_cleared else Color(0.18, 0.11, 0.28, 0.94)
			var brd_col := Color(0.50, 0.94, 0.88) if is_cleared else Color(1.0, 0.90, 0.34)
			btn.add_theme_stylebox_override("normal", UITheme.make_box(bg_col, brd_col, 3, 6))
			btn.add_theme_stylebox_override("hover", UITheme.make_box(bg_col.lightened(0.15), Color(1.0, 0.98, 0.72), 4, 6))
			btn.disabled = false
		else:
			btn.add_theme_stylebox_override("disabled", UITheme.make_box(Color(0.07, 0.06, 0.14, 0.84), Color(accent.r, accent.g, accent.b, 0.68), 2, 6))
			btn.add_theme_color_override("font_disabled_color", Color(0.76, 0.78, 0.88))
			btn.disabled = true

		btn.pressed.connect(func() -> void: _on_room_clicked(nid))
		_tower_area.add_child(btn)
		_room_widgets[nid] = btn

	_hero_marker.setup_duo(run_state.main_member, sup)
	var cur_r: Rect2 = rects[run_state.current_node_id]
	_hero_marker.move_to_room(Vector2(cur_r.position.x + 56.0, cur_r.position.y + cur_r.size.y * 0.52), animate_hero)

	if _focus_hero_btn != null:
		_focus_hero_btn.text = "📍 현재 층 (%d층)" % cur_floor
	scroll_to_current_room(animate_hero)


func scroll_to_top(animate: bool = true) -> void:
	_set_scroll_target(0, animate)


func scroll_to_current_room(animate: bool = true) -> void:
	if run_state == null or not run_state.map_nodes.has(run_state.current_node_id):
		return
	var cur_nd: Dictionary = run_state.map_nodes[run_state.current_node_id]
	var r: Rect2 = get_room_rect(int(cur_nd["floor"]), int(cur_nd["col"]))
	var view_h := _tower_scroll.size.y if _tower_scroll.size.y > 100.0 else 796.0
	var max_scroll := maxi(0, int(CANVAS_H - view_h))
	var target_y := clampi(int(r.position.y + r.size.y * 0.5 - view_h * 0.54), 0, max_scroll)
	_set_scroll_target(target_y, animate)


func _set_scroll_target(target_y: int, animate: bool) -> void:
	if _tower_scroll == null:
		return
	_scroll_request_id += 1
	var req_id := _scroll_request_id
	if _scroll_tween != null and _scroll_tween.is_running():
		_scroll_tween.kill()
	if animate:
		_scroll_tween = create_tween()
		_scroll_tween.tween_property(_tower_scroll, "scroll_vertical", target_y, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_tower_scroll.scroll_vertical = target_y
		_apply_scroll_after_layout(target_y, req_id)


func _apply_scroll_after_layout(target_y: int, req_id: int) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if req_id == _scroll_request_id and _tower_scroll != null:
		_tower_scroll.scroll_vertical = target_y


func _on_room_clicked(node_id: String) -> void:
	var nd: Dictionary = run_state.map_nodes[node_id]
	if bool(nd["cleared"]):
		run_state.move_to_cleared_room(node_id)
		refresh_map(true)
		return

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
# SHOP / REST / EVENT / DECK MODALS
# ---------------------------------------------------------------------------
func _open_shop_modal(node_id: String) -> void:
	var inv := run_state.generate_shop_inventory()
	_render_shop(node_id, inv)


func _render_shop(node_id: String, inv: Dictionary) -> void:
	var vbox := _prepare_modal(980, 620, Color(1.0, 0.82, 0.34))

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
		refresh_map(true)
	)
	top.add_child(leave_btn)

	var c_lbl := Label.new()
	c_lbl.text = "판매 카드 (캐릭터 확장 · 1구역 특수 · 짝꿍 확정 서포트)"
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
			refresh_map(false)
			_render_shop(node_id, inv)
		)
		col_box.add_child(buy_btn)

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
			refresh_map(false)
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
			refresh_map(false)
			_render_shop(node_id, inv)
		)
	)
	bot_row.add_child(rem_btn)


func _open_rest_modal(node_id: String) -> void:
	var vbox := _prepare_modal(780, 420, Color(0.38, 0.94, 0.58))

	var title := Label.new()
	title.text = "🔥 휴식처 — 백스테이지 모닥불"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.45, 0.96, 0.62))
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "현재 상태: ♥ HP %d / %d  ·  ⚡ 스트레스 %d / 100\n다음 방 돌파를 위해 1가지 행동을 선택하세요." % [run_state.hp, run_state.max_hp, run_state.stress]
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
		refresh_map(true)
	)
	row.add_child(b1)

	var b2 := Button.new()
	b2.custom_minimum_size = Vector2(220, 128)
	b2.text = "☕ 멘탈 진정\n\n스트레스 -45 대폭 감소!\n(붕괴 예방)"
	b2.pressed.connect(func() -> void:
		run_state.stress = maxi(0, run_state.stress - 45)
		_modal_layer.visible = false
		run_state.mark_node_completed(node_id)
		refresh_map(true)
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
				refresh_map(true)
			else:
				_open_rest_modal(node_id)
		)
	)
	row.add_child(b3)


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
			refresh_map(true)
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


# ---------------------------------------------------------------------------
# PROCEDURAL PIXEL-ART GOTHIC CONCERT TOWER ARCHITECTURE RENDERER
# Dynamically builds walls, roofs, spires, spotlights, doorways, stair shafts,
# and themed room interiors from whatever asymmetric footprint was generated!
# ---------------------------------------------------------------------------
class _ProceduralTowerCanvas extends Control:
	var nodes: Dictionary = {}
	var rects: Dictionary = {}
	var current_id: String = ""
	var avail: Array = []
	var stars: Array = []
	var skyline: Array = []
	var anim_t: float = 0.0

	func _ready() -> void:
		var sr := RandomNumberGenerator.new()
		sr.seed = 333071
		for _i in range(180):
			stars.append(Vector3(sr.randf_range(10.0, CANVAS_W - 10.0), sr.randf_range(10.0, TOWER_BOTTOM - 60.0), sr.randf_range(1.5, 3.2)))
		var sx := 0.0
		while sx < CANVAS_W:
			var bw := sr.randf_range(38.0, 96.0)
			var bh := sr.randf_range(42.0, 145.0)
			skyline.append(Vector3(sx, bw, bh))
			sx += bw - 4.0

	func _process(delta: float) -> void:
		anim_t += delta
		queue_redraw()

	func setup_tower(p_nodes: Dictionary, p_rects: Dictionary, p_cur: String, p_avail: Array) -> void:
		nodes = p_nodes
		rects = p_rects
		current_id = p_cur
		avail = p_avail
		queue_redraw()

	func _has_coord(floor_num: int, col: int) -> bool:
		return nodes.has("f%d_c%d" % [floor_num, col])

	func _draw() -> void:
		var W := size.x if size.x > 10.0 else CANVAS_W
		var H := size.y if size.y > 10.0 else CANVAS_H

		# 1. Tall starry gothic twilight sky gradient across all 10 stories
		for band in range(14):
			var t := float(band) / 14.0
			var col := Color(0.035, 0.025, 0.09).lerp(Color(0.12, 0.075, 0.23), t)
			draw_rect(Rect2(0, t * H, W, H / 13.0), col, true)

		# Crescent moon placed in open sky beside the 10F rooftop! + twinkling stars
		var moon_x := 250.0 if (_has_coord(10, 4) or _has_coord(10, 3)) else 1420.0
		draw_circle(Vector2(moon_x, 78), 36.0, Color(0.96, 0.92, 0.72, 0.92))
		draw_circle(Vector2(moon_x + 13.0, 71), 31.0, Color(0.04, 0.03, 0.10, 1.0))
		for s in stars:
			var twk := 0.55 + 0.45 * sin(anim_t * 2.5 + s.x)
			draw_rect(Rect2(s.x, s.y, s.z, s.z), Color(0.88, 0.86, 1.0, 0.45 * twk), true)

		# Distant nocturnal neon city silhouette anchored at TOWER_BOTTOM
		for bld in skyline:
			var bx: float = bld.x
			var bw: float = bld.y
			var bh: float = bld.z
			draw_rect(Rect2(bx, TOWER_BOTTOM - bh, bw, bh), Color(0.06, 0.045, 0.12, 0.82), true)
			draw_line(Vector2(bx, TOWER_BOTTOM - bh), Vector2(bx + bw, TOWER_BOTTOM - bh), Color(0.24, 0.18, 0.40, 0.55), 1.5)

		# Ground obsidian courtyard base
		draw_rect(Rect2(0, TOWER_BOTTOM, W, H - TOWER_BOTTOM), Color(0.045, 0.038, 0.085), true)
		draw_line(Vector2(0, TOWER_BOTTOM), Vector2(W, TOWER_BOTTOM), Color(0.36, 0.30, 0.54), 3.0)

		# 1b. Left-side 1F..10F Floor Elevation Ruler!
		var cur_floor_num: int = int(nodes[current_id]["floor"]) if nodes.has(current_id) else 1
		var short_names := [
			"타워 로비",
			"리허설 홀",
			"음향 통제실",
			"백스테이지",
			"★ 미드 스테이지",
			"VIP 라운지",
			"조명 캣워크",
			"스카이 브릿지",
			"최상층 대기실",
			"👑 옥상 보스",
		]
		var fnt: Font = get_theme_default_font()
		draw_line(Vector2(150, TOWER_BOTTOM - 10.0 * ROOM_H), Vector2(150, TOWER_BOTTOM), Color(0.32, 0.28, 0.52, 0.55), 2.0)
		for fnum in range(1, ZoneMapGenerator.FLOORS_COUNT + 1):
			var fy := TOWER_BOTTOM - float(fnum) * ROOM_H
			var mid_y := fy + ROOM_H * 0.5
			var is_cf: bool = (fnum == cur_floor_num)
			var is_boss_f: bool = (fnum == ZoneMapGenerator.FLOORS_COUNT)
			var is_mid_f: bool = (fnum == 5)
			var pill_bg := Color(0.10, 0.26, 0.24, 0.92) if is_cf else (Color(0.24, 0.08, 0.22, 0.88) if is_boss_f else Color(0.07, 0.06, 0.14, 0.82))
			var pill_brd := Color(0.45, 0.98, 0.74) if is_cf else (Color(1.0, 0.34, 0.74) if is_boss_f else (Color(1.0, 0.82, 0.34, 0.78) if is_mid_f else Color(0.35, 0.32, 0.52, 0.7)))
			var pill := Rect2(14, mid_y - 25, 128, 50)
			draw_rect(pill, pill_bg, true)
			draw_rect(pill, pill_brd, false, 2.0 if (is_cf or is_boss_f) else 1.5)
			draw_line(Vector2(142, mid_y), Vector2(166, mid_y), pill_brd, 2.0 if is_cf else 1.0)
			if fnt != null:
				var f_lbl := "%dF%s" % [fnum, "  ◀ 현재" if is_cf else ""]
				var f_col := Color(0.55, 1.0, 0.82) if is_cf else (Color(1.0, 0.52, 0.82) if is_boss_f else Color(0.88, 0.90, 0.98))
				draw_string(fnt, Vector2(22, mid_y - 4), f_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, f_col)
				var s_col := Color(0.95, 0.92, 0.76) if (is_cf or is_mid_f or is_boss_f) else Color(0.66, 0.68, 0.80)
				draw_string(fnt, Vector2(22, mid_y + 15), short_names[fnum - 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, s_col)

		# 2. First draw dramatic rooftop spotlight beams shooting into night sky for exposed roofs!
		var pulse := 0.5 + 0.5 * sin(anim_t * 3.0)
		for nid_v in nodes.keys():
			var nid := String(nid_v)
			var nd: Dictionary = nodes[nid]
			var fnum: int = int(nd["floor"])
			var col: int = int(nd["col"])
			var r: Rect2 = rects[nid]
			if not _has_coord(fnum + 1, col):
				if int(nd["type"]) == GameTypes.MapNodeType.BOSS:
					# Boss rooftop grand searchlights!
					var b1 := PackedVector2Array([Vector2(r.position.x + 36, r.position.y), Vector2(r.position.x - 30, 0), Vector2(r.position.x + 110, 0), Vector2(r.position.x + 86, r.position.y)])
					var b2 := PackedVector2Array([Vector2(r.end.x - 86, r.position.y), Vector2(r.end.x - 110, 0), Vector2(r.end.x + 30, 0), Vector2(r.end.x - 36, r.position.y)])
					draw_colored_polygon(b1, Color(1.0, 0.24, 0.72, 0.18 + 0.05 * pulse))
					draw_colored_polygon(b2, Color(0.28, 0.88, 1.0, 0.18 + 0.05 * pulse))

		# 3. Draw every procedurally generated room (interior + gothic stone walls + roofs + spires!)
		for nid_v in nodes.keys():
			var nid := String(nid_v)
			var nd: Dictionary = nodes[nid]
			var fnum: int = int(nd["floor"])
			var col: int = int(nd["col"])
			var ntype: int = int(nd["type"])
			var r: Rect2 = rects[nid]
			var is_cur: bool = (nid == current_id)
			var is_avail: bool = (nid in avail)
			var is_start: bool = bool(nd["is_start"])

			# Room interior backdrop by type
			var wall_bg := Color(0.11, 0.09, 0.18, 0.96)
			if is_start:
				wall_bg = Color(0.15, 0.09, 0.16, 0.96)
			elif ntype == GameTypes.MapNodeType.SHOP:
				wall_bg = Color(0.18, 0.13, 0.10, 0.96)
			elif ntype == GameTypes.MapNodeType.REST:
				wall_bg = Color(0.10, 0.15, 0.14, 0.96)
			elif ntype == GameTypes.MapNodeType.ELITE:
				wall_bg = Color(0.18, 0.07, 0.13, 0.96)
			elif ntype == GameTypes.MapNodeType.EVENT:
				wall_bg = Color(0.14, 0.08, 0.22, 0.96)
			elif ntype == GameTypes.MapNodeType.BOSS:
				wall_bg = Color(0.19, 0.06, 0.18, 0.96)

			draw_rect(r, wall_bg, true)
			# Subtle pixel brick courses inside room
			for by in range(int(r.position.y) + 18, int(r.end.y) - 10, 22):
				draw_line(Vector2(r.position.x + 8, by), Vector2(r.end.x - 8, by), Color(1, 1, 1, 0.04), 1.0)

			# Room-specific decorative pixel props!
			_draw_room_decor(r, ntype, is_start)

			# Thick stone floor slab & ceiling girder
			draw_rect(Rect2(r.position.x, r.end.y - 10, r.size.x, 10), Color(0.22, 0.20, 0.30), true)
			draw_line(Vector2(r.position.x, r.end.y - 10), Vector2(r.end.x, r.end.y - 10), Color(0.45, 0.42, 0.62), 2.0)
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 8), Color(0.18, 0.16, 0.26), true)

			# Cantilevered overhanging wings get gothic stone support corbels underneath!
			if fnum > 1 and not _has_coord(fnum - 1, col):
				draw_rect(Rect2(r.position.x + 6, r.end.y, r.size.x - 12, 8), Color(0.18, 0.16, 0.26), true)
				if _has_coord(fnum - 1, col + 1):
					var corbel_l := PackedVector2Array([
						Vector2(r.position.x + 36, r.end.y),
						Vector2(r.end.x, r.end.y),
						Vector2(r.end.x, r.end.y + 44),
					])
					draw_colored_polygon(corbel_l, Color(0.19, 0.17, 0.28))
					draw_line(Vector2(r.position.x + 36, r.end.y), Vector2(r.end.x, r.end.y + 44), Color(0.38, 0.35, 0.54), 2.5)
				elif _has_coord(fnum - 1, col - 1):
					var corbel_r := PackedVector2Array([
						Vector2(r.position.x, r.end.y),
						Vector2(r.end.x - 36, r.end.y),
						Vector2(r.position.x, r.end.y + 44),
					])
					draw_colored_polygon(corbel_r, Color(0.19, 0.17, 0.28))
					draw_line(Vector2(r.end.x - 36, r.end.y), Vector2(r.position.x, r.end.y + 44), Color(0.38, 0.35, 0.54), 2.5)
				else:
					# Far-cantilever ornate hanging stone brackets
					draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 20, r.end.y), Vector2(r.position.x + 56, r.end.y), Vector2(r.position.x + 38, r.end.y + 22)]), Color(0.20, 0.18, 0.30))
					draw_colored_polygon(PackedVector2Array([Vector2(r.end.x - 56, r.end.y), Vector2(r.end.x - 20, r.end.y), Vector2(r.end.x - 38, r.end.y + 22)]), Color(0.20, 0.18, 0.30))

			# Exposed exterior walls get thick gothic stone buttresses + neon trim!
			if not _has_coord(fnum, col - 1):
				draw_rect(Rect2(r.position.x - 8, r.position.y - 2, 14, r.size.y + 4), Color(0.24, 0.22, 0.34), true)
				draw_rect(Rect2(r.position.x - 8, r.position.y - 2, 14, r.size.y + 4), Color(0.08, 0.07, 0.14), false, 2.0)
			if not _has_coord(fnum, col + 1):
				draw_rect(Rect2(r.end.x - 6, r.position.y - 2, 14, r.size.y + 4), Color(0.24, 0.22, 0.34), true)
				draw_rect(Rect2(r.end.x - 6, r.position.y - 2, 14, r.size.y + 4), Color(0.08, 0.07, 0.14), false, 2.0)

			# Exposed rooftops get crenellated gothic battlements, neon rail, or concert truss!
			if not _has_coord(fnum + 1, col):
				draw_rect(Rect2(r.position.x - 4, r.position.y - 10, r.size.x + 8, 12), Color(0.26, 0.24, 0.38), true)
				for bx in range(int(r.position.x), int(r.end.x) - 12, 28):
					draw_rect(Rect2(bx, r.position.y - 18, 16, 10), Color(0.28, 0.26, 0.42), true)
				var neon_col := Color(1.0, 0.28, 0.72) if ntype == GameTypes.MapNodeType.BOSS else Color(0.32, 0.86, 1.0)
				draw_line(Vector2(r.position.x + 4, r.position.y - 2), Vector2(r.end.x - 4, r.position.y - 2), neon_col, 2.5)
				if ntype == GameTypes.MapNodeType.BOSS:
					# Concert steel lighting truss over Boss rooftop!
					draw_rect(Rect2(r.position.x + 14, r.position.y - 44, r.size.x - 28, 30), Color(0.18, 0.16, 0.28), false, 3.0)
					draw_line(Vector2(r.position.x + 14, r.position.y - 44), Vector2(r.end.x - 14, r.position.y - 14), Color(0.34, 0.30, 0.48), 1.5)
					draw_line(Vector2(r.end.x - 14, r.position.y - 44), Vector2(r.position.x + 14, r.position.y - 14), Color(0.34, 0.30, 0.48), 1.5)

			# Horizontal open arched doorway on right edge if connected!
			if bool(nd["door_right"]):
				draw_rect(Rect2(r.end.x - 8, r.end.y - 58, 16, 48), Color(0.05, 0.04, 0.09), true)
				draw_rect(Rect2(r.end.x - 8, r.end.y - 58, 16, 48), Color(0.55, 0.50, 0.78, 0.75), false, 2.0)

			# Interior wall pillar between connected rooms
			if _has_coord(fnum, col + 1):
				draw_rect(Rect2(r.end.x - 3, r.position.y + 8, 6, r.size.y - 66), Color(0.22, 0.20, 0.32), true)

			# Vertical glowing stair/lift ladder piercing ceiling if stairs_up!
			if bool(nd["stairs_up"]):
				var sx := r.position.x + 92.0
				var stair_col := Color(1.0, 0.90, 0.34) if (is_cur and ("f%d_c%d" % [fnum + 1, col]) in avail) else Color(0.36, 0.88, 1.0, 0.85)
				draw_rect(Rect2(sx - 12, r.position.y - 18, 24, 52), Color(0.06, 0.12, 0.20, 0.88), true)
				draw_line(Vector2(sx - 10, r.position.y - 18), Vector2(sx - 10, r.position.y + 34), stair_col, 3.0)
				draw_line(Vector2(sx + 10, r.position.y - 18), Vector2(sx + 10, r.position.y + 34), stair_col, 3.0)
				for ry in range(int(r.position.y) - 12, int(r.position.y) + 32, 9):
					draw_line(Vector2(sx - 10, ry), Vector2(sx + 10, ry), stair_col, 2.0)

			# Highlight border for current / reachable rooms
			if is_cur:
				draw_rect(r.grow(-2.0), Color(0.42, 0.98, 0.72, 0.9), false, 3.0)
			elif is_avail:
				draw_rect(r.grow(-2.0), Color(1.0, 0.90, 0.34, 0.65 + 0.3 * pulse), false, 3.0)

	func _draw_room_decor(r: Rect2, ntype: int, is_start: bool) -> void:
		if is_start:
			# Lobby crimson carpet + twin torches + warm halo
			draw_rect(Rect2(r.position.x + 14, r.end.y - 16, r.size.x - 28, 6), Color(0.75, 0.14, 0.22), true)
			draw_circle(Vector2(r.position.x + 28, r.position.y + 32), 14.0, Color(1.0, 0.65, 0.18, 0.18))
			draw_circle(Vector2(r.position.x + 28, r.position.y + 32), 6.0, Color(1.0, 0.78, 0.28, 0.90))
			draw_circle(Vector2(r.end.x - 28, r.position.y + 32), 14.0, Color(1.0, 0.65, 0.18, 0.18))
			draw_circle(Vector2(r.end.x - 28, r.position.y + 32), 6.0, Color(1.0, 0.78, 0.28, 0.90))
		elif ntype == GameTypes.MapNodeType.REST:
			# Flickering campfire with warm amber glow
			var fx := r.position.x + 42.0
			var fy := r.end.y - 14.0
			draw_circle(Vector2(fx, fy - 14), 26.0, Color(1.0, 0.45, 0.12, 0.16))
			draw_rect(Rect2(fx - 12, fy - 4, 24, 5), Color(0.45, 0.25, 0.12), true)
			draw_circle(Vector2(fx, fy - 12), 11.0, Color(1.0, 0.45, 0.14, 0.85))
			draw_circle(Vector2(fx, fy - 14), 6.0, Color(1.0, 0.92, 0.42, 0.95))
		elif ntype == GameTypes.MapNodeType.SHOP:
			# Warm golden shop awning, counter & glowing merch bottles
			draw_rect(Rect2(r.position.x + 14, r.position.y + 10, 74, 10), Color(0.88, 0.62, 0.20), true)
			draw_rect(Rect2(r.position.x + 18, r.end.y - 32, 64, 22), Color(0.32, 0.20, 0.12), true)
			draw_rect(Rect2(r.position.x + 26, r.end.y - 42, 8, 10), Color(0.42, 0.92, 1.0, 0.85), true)
			draw_rect(Rect2(r.position.x + 42, r.end.y - 44, 8, 12), Color(1.0, 0.42, 0.68, 0.85), true)
			draw_rect(Rect2(r.position.x + 58, r.end.y - 40, 8, 8), Color(1.0, 0.86, 0.28, 0.85), true)
		elif ntype == GameTypes.MapNodeType.BATTLE or ntype == GameTypes.MapNodeType.ELITE:
			# Stage velvet curtains, neon ceiling strip & twin mini overhead stage lamps
			draw_rect(Rect2(r.position.x + 10, r.position.y + 8, 18, r.size.y - 18), Color(0.42, 0.08, 0.16, 0.75), true)
			var strip_col := Color(1.0, 0.24, 0.42) if ntype == GameTypes.MapNodeType.ELITE else Color(0.32, 0.78, 1.0)
			draw_line(Vector2(r.position.x + 28, r.position.y + 12), Vector2(r.end.x - 28, r.position.y + 12), strip_col, 2.5)
			draw_rect(Rect2(r.position.x + 46, r.position.y + 13, 12, 7), Color(0.24, 0.22, 0.34), true)
			draw_rect(Rect2(r.position.x + 48, r.position.y + 20, 8, 3), Color(1.0, 0.90, 0.45, 0.85), true)
		elif ntype == GameTypes.MapNodeType.EVENT:
			# Gothic stained-glass purple arch window with mullion cross
			draw_rect(Rect2(r.position.x + 26, r.position.y + 20, 34, 52), Color(0.54, 0.24, 0.88, 0.45), true)
			draw_rect(Rect2(r.position.x + 26, r.position.y + 20, 34, 52), Color(0.84, 0.56, 1.0, 0.75), false, 2.0)
			draw_line(Vector2(r.position.x + 43, r.position.y + 20), Vector2(r.position.x + 43, r.position.y + 72), Color(0.84, 0.56, 1.0, 0.55), 1.5)
			draw_line(Vector2(r.position.x + 26, r.position.y + 44), Vector2(r.position.x + 60, r.position.y + 44), Color(0.84, 0.56, 1.0, 0.55), 1.5)
		elif ntype == GameTypes.MapNodeType.BOSS:
			# Grand rooftop boss stage velvet drapes + magenta neon floor strip
			draw_rect(Rect2(r.position.x + 10, r.position.y + 8, 22, r.size.y - 18), Color(0.56, 0.08, 0.30, 0.82), true)
			draw_rect(Rect2(r.end.x - 32, r.position.y + 8, 22, r.size.y - 18), Color(0.56, 0.08, 0.30, 0.82), true)
			draw_line(Vector2(r.position.x + 24, r.end.y - 13), Vector2(r.end.x - 24, r.end.y - 13), Color(1.0, 0.28, 0.72, 0.9), 3.0)


class _TowerHeroMarker extends Control:
	var _hero_spr: TextureRect
	var _sup_spr: TextureRect
	var _phase: float = 0.0

	func _init() -> void:
		size = Vector2(118, 102)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		_sup_spr = TextureRect.new()
		_sup_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_sup_spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_sup_spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_sup_spr.size = Vector2(54, 56)
		_sup_spr.position = Vector2(0, 0)
		_sup_spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_sup_spr)

		_hero_spr = TextureRect.new()
		_hero_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_hero_spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_hero_spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_hero_spr.size = Vector2(88, 94)
		_hero_spr.position = Vector2(28, 4)
		_hero_spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_hero_spr)

	func setup_duo(hero_m: MemberData, sup_m: MemberData) -> void:
		if hero_m != null and ResourceLoader.exists(hero_m.portrait_path):
			_hero_spr.texture = ResourceLoader.load(hero_m.portrait_path)
		if sup_m != null and ResourceLoader.exists(sup_m.portrait_path):
			_sup_spr.texture = ResourceLoader.load(sup_m.portrait_path)
			_sup_spr.visible = true
		else:
			_sup_spr.visible = false

	func move_to_room(target_pos: Vector2, animate: bool) -> void:
		var dest := target_pos - size * 0.5
		if animate:
			var tw := create_tween()
			tw.tween_property(self, "position", dest, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			position = dest

	func _process(delta: float) -> void:
		_phase += delta * 3.4
		if _sup_spr != null:
			_sup_spr.position.y = 2.0 + sin(_phase) * 4.0
		if _hero_spr != null:
			_hero_spr.position.y = 8.0 + sin(_phase * 0.8 + 1.2) * 2.0
