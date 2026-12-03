class_name GridSystem
extends RefCounted

const GRID_SIZE := 3

var ally_tiles: Dictionary = {}   # Vector2i -> GameTypes.TileType
var enemy_tiles: Dictionary = {}  # Vector2i -> GameTypes.TileType
var allies: Array = []            # Array[UnitState]
var enemies: Array = []           # Array[UnitState]


func reset_tiles(p_ally_tiles: Dictionary, p_enemy_tiles: Dictionary) -> void:
	ally_tiles.clear()
	enemy_tiles.clear()
	for c in range(GRID_SIZE):
		for r in range(GRID_SIZE):
			var pos := Vector2i(c, r)
			ally_tiles[pos] = p_ally_tiles.get(pos, GameTypes.TileType.NORMAL)
			enemy_tiles[pos] = p_enemy_tiles.get(pos, GameTypes.TileType.NORMAL)


static func is_valid_cell(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < GRID_SIZE and pos.y >= 0 and pos.y < GRID_SIZE


func get_tile_type(side: int, pos: Vector2i) -> int:
	if side == GameTypes.Side.ALLY:
		return ally_tiles.get(pos, GameTypes.TileType.NORMAL)
	return enemy_tiles.get(pos, GameTypes.TileType.NORMAL)


func get_units(side: int) -> Array:
	return allies if side == GameTypes.Side.ALLY else enemies


func get_alive_units(side: int) -> Array:
	var result: Array = []
	for u in get_units(side):
		if u.is_alive():
			result.append(u)
	return result


func get_unit_at(side: int, pos: Vector2i) -> UnitState:
	for u in get_units(side):
		if u.is_alive() and u.grid_pos == pos:
			return u
	return null


func move_or_swap(unit: UnitState, dest: Vector2i) -> Dictionary:
	if not is_valid_cell(dest) or unit.grid_pos == dest:
		return {"moved": false, "swapped_with": null}
	var occupant := get_unit_at(unit.side, dest)
	var old_pos := unit.grid_pos
	if occupant != null:
		occupant.grid_pos = old_pos
		unit.grid_pos = dest
		return {"moved": true, "swapped_with": occupant, "old_pos": old_pos, "new_pos": dest}
	unit.grid_pos = dest
	return {"moved": true, "swapped_with": null, "old_pos": old_pos, "new_pos": dest}


func get_adjacent_empty_cells(side: int, pos: Vector2i) -> Array:
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var out: Array = []
	for d in dirs:
		var np: Vector2i = pos + d
		if is_valid_cell(np) and get_unit_at(side, np) == null:
			out.append(np)
	return out


func get_adjacent_allies_vertical(unit: UnitState) -> Array:
	var out: Array = []
	for dy in [-1, 1]:
		var np := Vector2i(unit.grid_pos.x, unit.grid_pos.y + dy)
		if is_valid_cell(np):
			var other := get_unit_at(unit.side, np)
			if other != null:
				out.append(other)
	return out


# Knockback pushes target away from frontline (+1 column toward backline col=2).
func try_knockback(target: UnitState, steps: int = 1) -> Dictionary:
	var result := {
		"moved": false,
		"collided": false,
		"collision_type": "",
		"collided_unit": null,
	}
	if not target.is_alive() or steps <= 0:
		return result
	for _s in range(steps):
		var next_pos := Vector2i(target.grid_pos.x + 1, target.grid_pos.y)
		if not is_valid_cell(next_pos):
			result["collided"] = true
			result["collision_type"] = "wall"
			break
		var blocker := get_unit_at(target.side, next_pos)
		if blocker != null:
			result["collided"] = true
			result["collision_type"] = "unit"
			result["collided_unit"] = blocker
			break
		target.grid_pos = next_pos
		result["moved"] = true
	return result


static func get_aoe_cells(center: Vector2i, shape: int) -> Array:
	var cells: Array = []
	match shape:
		GameTypes.AoeShape.SINGLE:
			if is_valid_cell(center):
				cells.append(center)
		GameTypes.AoeShape.ROW:
			for c in range(GRID_SIZE):
				var p := Vector2i(c, center.y)
				if is_valid_cell(p):
					cells.append(p)
		GameTypes.AoeShape.COL:
			for r in range(GRID_SIZE):
				var p := Vector2i(center.x, r)
				if is_valid_cell(p):
					cells.append(p)
		GameTypes.AoeShape.PIERCE_2:
			if is_valid_cell(center):
				cells.append(center)
			var behind := Vector2i(center.x + 1, center.y)
			if is_valid_cell(behind):
				cells.append(behind)
		GameTypes.AoeShape.CROSS:
			var offsets := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
			for o in offsets:
				var p: Vector2i = center + o
				if is_valid_cell(p):
					cells.append(p)
		GameTypes.AoeShape.ALL_3X3, GameTypes.AoeShape.RANDOM_5:
			for c in range(GRID_SIZE):
				for r in range(GRID_SIZE):
					cells.append(Vector2i(c, r))
	return cells


func find_protector_for(victim: UnitState) -> UnitState:
	if victim.side != GameTypes.Side.ALLY:
		return null
	# An ally standing directly in front (col - 1, same row) with guarding_behind protects victim!
	var front_pos := Vector2i(victim.grid_pos.x - 1, victim.grid_pos.y)
	if not is_valid_cell(front_pos):
		return null
	var protector := get_unit_at(GameTypes.Side.ALLY, front_pos)
	if protector != null and protector.guarding_behind:
		return protector
	return null
