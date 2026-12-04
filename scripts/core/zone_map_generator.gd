class_name ZoneMapGenerator
extends RefCounted

# Procedural Asymmetric 10-Story Gothic Concert Tower Generator (10 floors x 5 columns)
# Every run carves a distinct towering castle silhouette (varying floor widths,
# cantilevered wings, zig-zagging staircases, mid-tower landmark, and 10F rooftop boss)!
const FLOORS_COUNT := 10
const COLS_COUNT := 5


static func generate_zone1_map(rng: RandomNumberGenerator) -> Dictionary:
	var nodes: Dictionary = {}
	var floors: Array = []
	var occupied: Dictionary = {}   # Vector2i(col, floor_idx) -> node_id

	var floor_names := [
		"1층 · 타워 로비",
		"2층 · 리허설 홀",
		"3층 · 음향 통제실",
		"4층 · 백스테이지 복도",
		"5층 · 미드 스테이지",
		"6층 · VIP 라운지",
		"7층 · 조명 캣워크",
		"8층 · 스카이 브릿지",
		"9층 · 최상층 대기실",
		"10층 · 옥상 메인 스테이지",
	]

	# 1. Carve a unique contiguous architectural footprint per floor!
	var spans: Array = []  # Array[Vector2i(start_col, end_col)] inclusive
	spans.append(Vector2i(1, 3)) # Floor 1 (Lobby): 3 rooms (cols 1..3), start at (2, 0)

	for f_idx in range(1, FLOORS_COUNT - 1):
		var prev_span: Vector2i = spans[f_idx - 1]
		var chosen := prev_span
		for _attempt in range(6):
			var width := rng.randi_range(2, 4)
			# Mid-tower (5F) & pre-boss (9F) prefer at least 2-3 rooms for tactical choices
			if f_idx == 4 or f_idx == 8:
				width = rng.randi_range(2, 4)
			var min_start := maxi(0, prev_span.x - (width - 1))
			var max_start := mini(COLS_COUNT - width, prev_span.y)
			var start_c := rng.randi_range(min_start, max_start)
			var cand := Vector2i(start_c, start_c + width - 1)
			chosen = cand
			# Avoid flat vertical rectangle streaks by encouraging silhouette shifts
			if cand != prev_span:
				break
		spans.append(chosen)

	# Floor 10 (Rooftop): 2 or 3 rooms overlapping Floor 9, with Boss room inside!
	var f9_span: Vector2i = spans[FLOORS_COUNT - 2]
	var roof_w := rng.randi_range(2, 3)
	var roof_min := maxi(0, f9_span.x - (roof_w - 1))
	var roof_max := mini(COLS_COUNT - roof_w, f9_span.y)
	var roof_start := rng.randi_range(roof_min, roof_max)
	spans.append(Vector2i(roof_start, roof_start + roof_w - 1))

	# 2. Assign balanced 10-floor roguelike room types
	var start_col := 2
	var boss_col := roof_start + (roof_w / 2)
	var start_id := "f1_c%d" % start_col
	var boss_id := "f%d_c%d" % [FLOORS_COUNT, boss_col]

	var type_map: Dictionary = {}
	type_map[Vector2i(start_col, 0)] = -1
	type_map[Vector2i(boss_col, FLOORS_COUNT - 1)] = GameTypes.MapNodeType.BOSS

	var f1_other: Array = []
	var f5_mid: Array = []
	var f9_prep: Array = []
	var f10_other: Array = []
	var general_other: Array = []

	for f_idx in range(FLOORS_COUNT):
		var sp: Vector2i = spans[f_idx]
		for c in range(sp.x, sp.y + 1):
			if (f_idx == 0 and c == start_col) or (f_idx == FLOORS_COUNT - 1 and c == boss_col):
				continue
			var pos := Vector2i(c, f_idx)
			if f_idx == 0:
				f1_other.append(pos)
			elif f_idx == 4:
				f5_mid.append(pos)
			elif f_idx == 8:
				f9_prep.append(pos)
			elif f_idx == FLOORS_COUNT - 1:
				f10_other.append(pos)
			else:
				general_other.append(pos)

	# 1F Lobby wings: 1 Battle + 1 Event
	_shuffle(f1_other, rng)
	for i in range(f1_other.size()):
		type_map[f1_other[i]] = GameTypes.MapNodeType.BATTLE if i == 0 else GameTypes.MapNodeType.EVENT

	# 5F Mid-stage landmark: guaranteed Elite + Rest (plus Battle/Shop if wider)
	_shuffle(f5_mid, rng)
	var f5_roles := [
		GameTypes.MapNodeType.ELITE,
		GameTypes.MapNodeType.REST,
		GameTypes.MapNodeType.SHOP,
		GameTypes.MapNodeType.BATTLE,
	]
	for i in range(f5_mid.size()):
		type_map[f5_mid[i]] = int(f5_roles[mini(i, f5_roles.size() - 1)])

	# 9F Pre-boss lounge: guaranteed Rest + Shop (plus Event/Battle if wider)
	_shuffle(f9_prep, rng)
	var f9_roles := [
		GameTypes.MapNodeType.REST,
		GameTypes.MapNodeType.SHOP,
		GameTypes.MapNodeType.EVENT,
		GameTypes.MapNodeType.BATTLE,
	]
	for i in range(f9_prep.size()):
		type_map[f9_prep[i]] = int(f9_roles[mini(i, f9_roles.size() - 1)])

	# 10F Rooftop side wings next to Boss: Rest / Event
	_shuffle(f10_other, rng)
	for i in range(f10_other.size()):
		type_map[f10_other[i]] = GameTypes.MapNodeType.REST if i == 0 else GameTypes.MapNodeType.EVENT

	# Remaining floors (2, 3, 4, 6, 7, 8): balanced mix of Battle / Elite / Shop / Rest / Event
	_shuffle(general_other, rng)
	var guaranteed := [
		GameTypes.MapNodeType.BATTLE,
		GameTypes.MapNodeType.BATTLE,
		GameTypes.MapNodeType.BATTLE,
		GameTypes.MapNodeType.BATTLE,
		GameTypes.MapNodeType.BATTLE,
		GameTypes.MapNodeType.BATTLE,
		GameTypes.MapNodeType.ELITE,
		GameTypes.MapNodeType.ELITE,
		GameTypes.MapNodeType.ELITE,
		GameTypes.MapNodeType.SHOP,
		GameTypes.MapNodeType.SHOP,
		GameTypes.MapNodeType.REST,
		GameTypes.MapNodeType.REST,
		GameTypes.MapNodeType.EVENT,
		GameTypes.MapNodeType.EVENT,
		GameTypes.MapNodeType.EVENT,
	]
	for i in range(general_other.size()):
		var pos: Vector2i = general_other[i]
		var t: int
		if i < guaranteed.size():
			t = int(guaranteed[i])
		else:
			var roll := rng.randf()
			if roll < 0.50:
				t = GameTypes.MapNodeType.BATTLE
			elif roll < 0.72:
				t = GameTypes.MapNodeType.EVENT
			elif roll < 0.86:
				t = GameTypes.MapNodeType.ELITE
			else:
				t = GameTypes.MapNodeType.REST
		# Keep 2F approachable (avoid Elite on very early floor 2)
		if pos.y == 1 and t == GameTypes.MapNodeType.ELITE:
			t = GameTypes.MapNodeType.BATTLE
		type_map[pos] = t

	# 3. Create room node dictionaries
	for f_idx in range(FLOORS_COUNT):
		var fnum := f_idx + 1
		var row_ids: Array = []
		var sp: Vector2i = spans[f_idx]
		for c in range(sp.x, sp.y + 1):
			var nid := "f%d_c%d" % [fnum, c]
			var is_start := (nid == start_id)
			nodes[nid] = {
				"id": nid,
				"floor": fnum,
				"floor_name": floor_names[f_idx],
				"col": c,
				"type": int(type_map[Vector2i(c, f_idx)]),
				"is_start": is_start,
				"cleared": is_start,
				"visited": is_start,
				"neighbors": [],
				"stairs_up": false,
				"stairs_down": false,
				"door_left": false,
				"door_right": false,
			}
			occupied[Vector2i(c, f_idx)] = nid
			row_ids.append(nid)
		floors.append(row_ids)

	# 4. Connect horizontal hallways across each floor
	for f_idx in range(FLOORS_COUNT):
		var sp: Vector2i = spans[f_idx]
		for c in range(sp.x, sp.y):
			var a: String = occupied[Vector2i(c, f_idx)]
			var b: String = occupied[Vector2i(c + 1, f_idx)]
			_connect(nodes, a, b)
			nodes[a]["door_right"] = true
			nodes[b]["door_left"] = true

	# 5. Connect procedural vertical staircases / lift shafts between overlapping columns
	# Alternate preferred side slightly so climbing feels like zig-zagging up a real castle!
	var prev_stair_cols: Array = []
	for f_idx in range(FLOORS_COUNT - 1):
		var overlap_cols: Array = []
		var sp_lo: Vector2i = spans[f_idx]
		var sp_hi: Vector2i = spans[f_idx + 1]
		for c in range(maxi(sp_lo.x, sp_hi.x), mini(sp_lo.y, sp_hi.y) + 1):
			overlap_cols.append(c)
		_shuffle(overlap_cols, rng)

		# Slightly prefer columns that weren't directly used on the previous floor for zig-zag flow
		var fresh_cols: Array = []
		var repeat_cols: Array = []
		for col_v in overlap_cols:
			var col: int = int(col_v)
			if col in prev_stair_cols:
				repeat_cols.append(col)
			else:
				fresh_cols.append(col)
		var ordered_cols: Array = fresh_cols + repeat_cols

		var shaft_count := mini(ordered_cols.size(), 2 if (ordered_cols.size() >= 2 and rng.randf() < 0.65) else 1)
		prev_stair_cols.clear()
		for i in range(shaft_count):
			var col: int = int(ordered_cols[i])
			var lo_id: String = occupied[Vector2i(col, f_idx)]
			var hi_id: String = occupied[Vector2i(col, f_idx + 1)]
			_connect(nodes, lo_id, hi_id)
			nodes[lo_id]["stairs_up"] = true
			nodes[hi_id]["stairs_down"] = true
			prev_stair_cols.append(col)

	return {
		"nodes": nodes,
		"floors": floors,
		"spans": spans,
		"start_node_id": start_id,
		"boss_node_id": boss_id,
		"cols_count": COLS_COUNT,
		"floors_count": FLOORS_COUNT,
	}


static func _connect(nodes: Dictionary, a: String, b: String) -> void:
	if b not in nodes[a]["neighbors"]:
		nodes[a]["neighbors"].append(b)
	if a not in nodes[b]["neighbors"]:
		nodes[b]["neighbors"].append(a)


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
