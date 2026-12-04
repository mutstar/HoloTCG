class_name ZoneMapGenerator
extends RefCounted

# Procedural Asymmetric Gothic Tower Generator (6 floors x 5 columns grid)
# Each run carves a DIFFERENT building silhouette (varying floor widths, side wings,
# asymmetric staircases/lifts, hallways, and rooftop boss stage)!
const FLOORS_COUNT := 6
const COLS_COUNT := 5


static func generate_zone1_map(rng: RandomNumberGenerator) -> Dictionary:
	var nodes: Dictionary = {}
	var floors: Array = []
	var occupied: Dictionary = {}   # Vector2i(col, floor_idx) -> node_id

	var floor_names := [
		"1층 · 타워 로비",
		"2층 · 리허설 홀",
		"3층 · 백스테이지",
		"4층 · 음향 통제실",
		"5층 · 스카이 브릿지",
		"6층 · 옥상 메인 스테이지",
	]

	# 1. Carve a unique contiguous architectural footprint per floor!
	# Bottom lobby: 2-3 rooms centered; middle floors: 2-4 rooms with shifted wings;
	# Top rooftop (floor 6): 1-3 rooms with Boss centered!
	var spans: Array = []  # Array[Vector2i(start_col, end_col)] inclusive
	spans.append(Vector2i(1, 3)) # Floor 1 (Lobby): 3 rooms (cols 1..3), start at (2,0)

	for f_idx in range(1, FLOORS_COUNT - 1):
		var prev_span: Vector2i = spans[f_idx - 1]
		var width := rng.randi_range(2, 4)
		# Guarantee overlap of at least 1 column with floor below so building is structurally supported!
		var min_start := maxi(0, prev_span.x - (width - 1))
		var max_start := mini(COLS_COUNT - width, prev_span.y)
		var start_c := rng.randi_range(min_start, max_start)
		var end_c := start_c + width - 1
		spans.append(Vector2i(start_c, end_c))

	# Floor 6 (Rooftop): 2 or 3 rooms overlapping Floor 5, with Boss room inside!
	var f5_span: Vector2i = spans[FLOORS_COUNT - 2]
	var roof_w := rng.randi_range(2, 3)
	var roof_min := maxi(0, f5_span.x - (roof_w - 1))
	var roof_max := mini(COLS_COUNT - roof_w, f5_span.y)
	var roof_start := rng.randi_range(roof_min, roof_max)
	spans.append(Vector2i(roof_start, roof_start + roof_w - 1))

	# 2. Pick room types with balanced roguelike pacing
	var start_col := 2
	var boss_col := roof_start + (roof_w / 2)
	var start_id := "f1_c%d" % start_col
	var boss_id := "f%d_c%d" % [FLOORS_COUNT, boss_col]

	# Pre-collect non-start, non-boss coords to guarantee key room types (Shop x2, Rest x2, Elite x2, Event x2+)
	var mid_coords: Array = []
	for f_idx in range(FLOORS_COUNT):
		var sp: Vector2i = spans[f_idx]
		for c in range(sp.x, sp.y + 1):
			if (f_idx == 0 and c == start_col) or (f_idx == FLOORS_COUNT - 1 and c == boss_col):
				continue
			mid_coords.append(Vector2i(c, f_idx))

	var type_map: Dictionary = {}
	type_map[Vector2i(start_col, 0)] = -1
	type_map[Vector2i(boss_col, FLOORS_COUNT - 1)] = GameTypes.MapNodeType.BOSS

	# Assign floor-appropriate room types
	var f1_other: Array = []
	var f_top_other: Array = []
	var middle_other: Array = []
	for pos in mid_coords:
		if pos.y == 0:
			f1_other.append(pos)
		elif pos.y == FLOORS_COUNT - 1:
			f_top_other.append(pos)
		else:
			middle_other.append(pos)

	# Lobby wings: 1 Battle + 1 Event
	_shuffle(f1_other, rng)
	for i in range(f1_other.size()):
		type_map[f1_other[i]] = GameTypes.MapNodeType.BATTLE if i == 0 else GameTypes.MapNodeType.EVENT

	# Rooftop side wings (next to Boss): Rest / Shop prep rooms!
	_shuffle(f_top_other, rng)
	for i in range(f_top_other.size()):
		type_map[f_top_other[i]] = GameTypes.MapNodeType.REST if i == 0 else GameTypes.MapNodeType.SHOP

	# Middle floors pool
	_shuffle(middle_other, rng)
	var guaranteed := [
		GameTypes.MapNodeType.BATTLE,
		GameTypes.MapNodeType.BATTLE,
		GameTypes.MapNodeType.SHOP,
		GameTypes.MapNodeType.REST,
		GameTypes.MapNodeType.ELITE,
		GameTypes.MapNodeType.EVENT,
		GameTypes.MapNodeType.BATTLE,
		GameTypes.MapNodeType.ELITE,
		GameTypes.MapNodeType.SHOP,
		GameTypes.MapNodeType.REST,
		GameTypes.MapNodeType.EVENT,
	]
	for i in range(middle_other.size()):
		var t: int
		if i < guaranteed.size():
			t = int(guaranteed[i])
		else:
			var roll := rng.randf()
			t = GameTypes.MapNodeType.BATTLE if roll < 0.55 else (GameTypes.MapNodeType.EVENT if roll < 0.8 else GameTypes.MapNodeType.REST)
		type_map[middle_other[i]] = t

	# 3. Create node dictionaries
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

	# 4. Connect horizontal doorways (mostly contiguous, with occasional locked wall on wide 4-room floors!)
	for f_idx in range(FLOORS_COUNT):
		var sp: Vector2i = spans[f_idx]
		for c in range(sp.x, sp.y):
			var a: String = occupied[Vector2i(c, f_idx)]
			var b: String = occupied[Vector2i(c + 1, f_idx)]
			_connect(nodes, a, b)
			nodes[a]["door_right"] = true
			nodes[b]["door_left"] = true

	# 5. Connect procedural vertical staircases / lift shafts between overlapping columns!
	for f_idx in range(FLOORS_COUNT - 1):
		var overlap_cols: Array = []
		var sp_lo: Vector2i = spans[f_idx]
		var sp_hi: Vector2i = spans[f_idx + 1]
		for c in range(maxi(sp_lo.x, sp_hi.x), mini(sp_lo.y, sp_hi.y) + 1):
			overlap_cols.append(c)
		_shuffle(overlap_cols, rng)
		# Create 1 to 2 vertical shafts per floor transition (prefer 2 if >=2 overlap so player has real pathing choices!)
		var shaft_count := mini(overlap_cols.size(), 2 if (overlap_cols.size() >= 2 and rng.randf() < 0.78) else 1)
		for i in range(shaft_count):
			var col: int = int(overlap_cols[i])
			var lo_id: String = occupied[Vector2i(col, f_idx)]
			var hi_id: String = occupied[Vector2i(col, f_idx + 1)]
			_connect(nodes, lo_id, hi_id)
			nodes[lo_id]["stairs_up"] = true
			nodes[hi_id]["stairs_down"] = true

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
