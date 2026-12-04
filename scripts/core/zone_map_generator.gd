class_name ZoneMapGenerator
extends RefCounted


# Generates a clean 7-floor branching DAG for Zone 1 (Pirates Outlaws x Slay the Spire style!)
# Floor 1: 2 Battle start nodes
# Floor 2: 3 nodes (Battle / Event / Battle)
# Floor 3: 3 nodes (Shop / Elite / Event)
# Floor 4: 3 nodes (Rest / Battle / Rest)
# Floor 5: 3 nodes (Elite / Event / Shop)
# Floor 6: 2 nodes (Rest / Rest — pre-boss breather!)
# Floor 7: 1 Boss node (Neon Overlord!)
static func generate_zone1_map(rng: RandomNumberGenerator) -> Dictionary:
	var nodes: Dictionary = {}
	var floors: Array = []

	var layout := [
		[GameTypes.MapNodeType.BATTLE, GameTypes.MapNodeType.BATTLE],
		[GameTypes.MapNodeType.BATTLE, GameTypes.MapNodeType.EVENT, GameTypes.MapNodeType.BATTLE],
		[GameTypes.MapNodeType.SHOP, GameTypes.MapNodeType.ELITE, GameTypes.MapNodeType.EVENT],
		[GameTypes.MapNodeType.REST, GameTypes.MapNodeType.BATTLE, GameTypes.MapNodeType.REST],
		[GameTypes.MapNodeType.ELITE, GameTypes.MapNodeType.EVENT, GameTypes.MapNodeType.SHOP],
		[GameTypes.MapNodeType.REST, GameTypes.MapNodeType.BATTLE],
		[GameTypes.MapNodeType.BOSS],
	]

	# Shuffle middle floors (2, 3, 5) horizontally for replay variety!
	for fi in [1, 2, 4]:
		var row: Array = layout[fi]
		for i in range(row.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = row[i]
			row[i] = row[j]
			row[j] = tmp

	for f_idx in range(layout.size()):
		var row: Array = layout[f_idx]
		var floor_ids: Array = []
		var count := row.size()
		for lane in range(count):
			var nid := "f%d_l%d" % [f_idx + 1, lane]
			var norm_y := 0.5 if count == 1 else (0.24 + 0.52 * (float(lane) / float(count - 1)))
			nodes[nid] = {
				"id": nid,
				"floor": f_idx + 1,
				"lane": lane,
				"type": int(row[lane]),
				"norm_x": float(f_idx) / float(layout.size() - 1),
				"norm_y": norm_y,
				"next": [],
				"visited": false,
			}
			floor_ids.append(nid)
		floors.append(floor_ids)

	# Wire clean non-crossing forward edges so every node is reachable and has 1-2 choices
	for f_idx in range(floors.size() - 1):
		var cur_row: Array = floors[f_idx]
		var next_row: Array = floors[f_idx + 1]
		for i in range(cur_row.size()):
			var cid: String = cur_row[i]
			var targets: Array = []
			if next_row.size() == 1:
				targets.append(next_row[0])
			elif cur_row.size() == 2 and next_row.size() == 3:
				if i == 0:
					targets.append(next_row[0])
					targets.append(next_row[1])
				else:
					targets.append(next_row[1])
					targets.append(next_row[2])
			elif cur_row.size() == 3 and next_row.size() == 2:
				if i == 0:
					targets.append(next_row[0])
				elif i == 1:
					targets.append(next_row[0])
					targets.append(next_row[1])
				else:
					targets.append(next_row[1])
			else:
				# 3 -> 3: straight ahead + one adjacent cross-link
				targets.append(next_row[i])
				if i == 0 and rng.randf() < 0.7:
					targets.append(next_row[1])
				elif i == 2 and rng.randf() < 0.7:
					targets.append(next_row[1])
				elif i == 1:
					targets.append(next_row[0 if rng.randf() < 0.5 else 2])
			nodes[cid]["next"] = targets

	return {
		"nodes": nodes,
		"floors": floors,
	}
