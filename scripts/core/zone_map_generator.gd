class_name ZoneMapGenerator
extends RefCounted


# Generates a 5-story x 3-room building cutaway layout (15 rooms total)
# Floor 1 (bottom, y_idx=4 on screen) -> Floor 5 (top rooftop, y_idx=0 on screen)
# Supports horizontal corridor moves (left/right) AND vertical stair/elevator moves (up/down)!
static func generate_zone1_map(rng: RandomNumberGenerator) -> Dictionary:
	var nodes: Dictionary = {}
	var floors: Array = []

	var floor_names := [
		"1층 · 콘서트 로비",
		"2층 · 리허설 스튜디오",
		"3층 · 백스테이지",
		"4층 · 네온 통제실",
		"5층 · 옥상 메인 스테이지",
	]

	var f2 := [GameTypes.MapNodeType.BATTLE, GameTypes.MapNodeType.BATTLE, GameTypes.MapNodeType.REST]
	var f3 := [GameTypes.MapNodeType.ELITE, GameTypes.MapNodeType.SHOP, GameTypes.MapNodeType.EVENT]
	var f4 := [GameTypes.MapNodeType.BATTLE, GameTypes.MapNodeType.ELITE, GameTypes.MapNodeType.REST]
	_shuffle(f2, rng)
	_shuffle(f3, rng)
	_shuffle(f4, rng)

	var layout := [
		[GameTypes.MapNodeType.BATTLE, -1, GameTypes.MapNodeType.EVENT], # Floor 1: center (-1) = Lobby Start!
		f2,
		f3,
		f4,
		[GameTypes.MapNodeType.SHOP, GameTypes.MapNodeType.BOSS, GameTypes.MapNodeType.REST], # Floor 5: Rooftop!
	]

	# Which columns have vertical stair/lift shafts between floor f and f+1
	var stair_cols := {
		1: [0, 2], # 1F <-> 2F at Left & Right
		2: [1, 2], # 2F <-> 3F at Center & Right
		3: [0, 1], # 3F <-> 4F at Left & Center
		4: [0, 2], # 4F <-> 5F at Left & Right
	}

	for f_idx in range(5):
		var floor_num := f_idx + 1
		var row_ids: Array = []
		for col in range(3):
			var nid := "f%d_c%d" % [floor_num, col]
			var rtype: int = int(layout[f_idx][col])
			var is_start := (floor_num == 1 and col == 1)
			nodes[nid] = {
				"id": nid,
				"floor": floor_num,
				"floor_name": floor_names[f_idx],
				"col": col,
				"type": rtype,
				"is_start": is_start,
				"cleared": is_start,
				"visited": is_start,
				"neighbors": [],      # Bidirectional (left/right/up/down)
				"stairs_up": false,
				"stairs_down": false,
			}
			row_ids.append(nid)
		floors.append(row_ids)

	# Connect horizontal hallways on every floor (col 0 <-> 1 <-> 2)
	for f_idx in range(5):
		var fnum := f_idx + 1
		_connect(nodes, "f%d_c0" % fnum, "f%d_c1" % fnum)
		_connect(nodes, "f%d_c1" % fnum, "f%d_c2" % fnum)

	# Connect vertical staircases/lifts bidirectionally (UP and DOWN!)
	for fnum in stair_cols.keys():
		for col in stair_cols[fnum]:
			var low_id := "f%d_c%d" % [int(fnum), int(col)]
			var high_id := "f%d_c%d" % [int(fnum) + 1, int(col)]
			_connect(nodes, low_id, high_id)
			nodes[low_id]["stairs_up"] = true
			nodes[high_id]["stairs_down"] = true

	return {
		"nodes": nodes,
		"floors": floors,
		"start_node_id": "f1_c1",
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
