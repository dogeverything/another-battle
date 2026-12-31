class_name BoardEngine
extends RefCounted

static func create_unit_from_template(tpl: Dictionary, overrides: Dictionary = {}) -> Dictionary:
	var raw_shape: Array = overrides.get("shape", tpl.get("shape", []))
	var shape_copy: Array = []
	for pt in raw_shape:
		shape_copy.append({"dx": int(pt["dx"]), "dy": int(pt["dy"])})
	return {
		"id": String(overrides.get("id", tpl.get("id", ""))),
		"type": String(overrides.get("type", tpl.get("type", "ship"))),
		"name": String(overrides.get("name", tpl.get("name", ""))),
		"shortName": String(overrides.get("shortName", tpl.get("shortName", ""))),
		"size": int(overrides.get("size", tpl.get("size", 1))),
		"rotatable": bool(overrides.get("rotatable", tpl.get("rotatable", true))),
		"isDecoy": bool(overrides.get("isDecoy", tpl.get("isDecoy", false))),
		"isSplitPart": bool(overrides.get("isSplitPart", false)),
		"shape": shape_copy,
		"color": int(overrides.get("color", tpl.get("color", 0x00b4d8))),
		"placed": false,
		"anchorX": -1,
		"anchorY": -1,
		"orientation": "H",
		"cells": [],
		"hitCells": [],
		"isSunk": false,
		"decoyRevealed": false
	}

static func is_command_base_id(unit_id: String) -> bool:
	return unit_id == "command_base" or unit_id.begins_with("command_base_split_")

static func create_initial_fleet() -> Array:
	var fleet: Array = []
	for tpl in GameConstants.UNIT_TEMPLATES:
		fleet.append(create_unit_from_template(tpl))
	return fleet

static func get_grid_width(board: Dictionary) -> int:
	if board.has("gridWidth"):
		return int(board["gridWidth"])
	var cells: Array = board.get("cells", [])
	if not cells.is_empty() and cells[0] is Array:
		return cells[0].size()
	return GameConstants.GRID_SIZE

static func get_grid_height(board: Dictionary) -> int:
	if board.has("gridHeight"):
		return int(board["gridHeight"])
	var cells: Array = board.get("cells", [])
	if not cells.is_empty():
		return cells.size()
	return GameConstants.GRID_SIZE

static func is_in_bounds(x: int, y: int, board: Dictionary = {}) -> bool:
	var w := get_grid_width(board) if not board.is_empty() else GameConstants.GRID_SIZE
	var h := get_grid_height(board) if not board.is_empty() else GameConstants.GRID_SIZE
	return x >= 0 and x < w and y >= 0 and y < h

static func is_terrain_blocked(board: Dictionary, x: int, y: int) -> bool:
	if not is_in_bounds(x, y, board):
		return true
	var cell: Dictionary = board["cells"][y][x]
	return String(cell.get("terrain", GameConstants.TERRAIN_NONE)) != GameConstants.TERRAIN_NONE

static func _seeded_next(state: Array) -> int:
	# Mulberry-style 32-bit LCG (matching JS implementation)
	var s: int = int(state[0]) & 0xFFFFFFFF
	s = (s * 1664525 + 1013904223) & 0xFFFFFFFF
	state[0] = s
	return s

static func generate_iceberg_coords(width: int, height: int, total_cells: int, map_seed: int = 0, side_index: int = 0) -> Array:
	if total_cells <= 0 or width <= 0 or height <= 0:
		return []
	var state: Array = [((map_seed ^ (side_index * 2654435761)) + 1337) & 0xFFFFFFFF]
	var occupied: Dictionary = {}
	var result: Array = []

	# Partition total_cells == 8 into 2..5 distinct iceberg blocks
	var cluster_sizes: Array[int] = []
	if total_cells == 8:
		var presets := [
			[4, 4],
			[4, 2, 2],
			[3, 3, 2],
			[4, 3, 1],
			[3, 2, 2, 1],
			[2, 2, 2, 2],
			[4, 2, 1, 1],
			[3, 3, 1, 1],
			[3, 2, 1, 1, 1],
			[2, 2, 2, 1, 1]
		]
		var picked_preset: Array = presets[_seeded_next(state) % presets.size()]
		for sz in picked_preset:
			cluster_sizes.append(int(sz))
	else:
		var rem := total_cells
		while rem > 0:
			var sz := mini(rem, 3 if rem >= 3 else rem)
			cluster_sizes.append(sz)
			rem -= sz

	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for target_sz in cluster_sizes:
		var cluster: Array = []
		var cluster_set: Dictionary = {}
		# Pick a seed cell separated from previous clusters (so distinct blocks never merge)
		var seed_pt := Vector2i(-1, -1)
		for _attempt in range(120):
			var rx := _seeded_next(state) % width
			var ry := _seeded_next(state) % height
			var key := "%d,%d" % [rx, ry]
			if occupied.has(key):
				continue
			var touches_other := false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if occupied.has("%d,%d" % [rx + dx, ry + dy]):
						touches_other = true
						break
				if touches_other:
					break
			if not touches_other:
				seed_pt = Vector2i(rx, ry)
				break

		if seed_pt.x < 0:
			# Fallback: avoid orthogonal contact with existing clusters
			for _attempt in range(120):
				var rx := _seeded_next(state) % width
				var ry := _seeded_next(state) % height
				var key := "%d,%d" % [rx, ry]
				if occupied.has(key):
					continue
				var ortho_touch := false
				for d in dirs:
					if occupied.has("%d,%d" % [rx + d.x, ry + d.y]):
						ortho_touch = true
						break
				if not ortho_touch:
					seed_pt = Vector2i(rx, ry)
					break

		if seed_pt.x >= 0:
			cluster.append(seed_pt)
			var skey := "%d,%d" % [seed_pt.x, seed_pt.y]
			cluster_set[skey] = true
			occupied[skey] = true

		# Grow cluster organically to target_sz without touching other clusters orthogonally
		var grow_guard := 0
		while cluster.size() < target_sz and grow_guard < 80 and not cluster.is_empty():
			grow_guard += 1
			var base_pt: Vector2i = cluster[_seeded_next(state) % cluster.size()]
			var d: Vector2i = dirs[_seeded_next(state) % dirs.size()]
			var nx := base_pt.x + d.x
			var ny := base_pt.y + d.y
			if nx < 0 or nx >= width or ny < 0 or ny >= height:
				continue
			var nkey := "%d,%d" % [nx, ny]
			if occupied.has(nkey):
				continue
			var merges_other := false
			for nd in dirs:
				var ok := "%d,%d" % [nx + nd.x, ny + nd.y]
				if occupied.has(ok) and not cluster_set.has(ok):
					merges_other = true
					break
			if merges_other:
				continue
			cluster.append(Vector2i(nx, ny))
			cluster_set[nkey] = true
			occupied[nkey] = true

		for pt in cluster:
			result.append({"x": pt.x, "y": pt.y})

	# Fallback guarantee: exact total_cells count (prefer non-merging cells if possible)
	for y in range(height):
		if result.size() >= total_cells:
			break
		for x in range(width):
			if result.size() >= total_cells:
				break
			var key := "%d,%d" % [x, y]
			if not occupied.has(key):
				occupied[key] = true
				result.append({"x": x, "y": y})

	return result

static func create_player_board(
	commander_id: String = "SPLITTER",
	map_id: String = GameConstants.DEFAULT_MAP_ID,
	map_seed: int = 0,
	side_index: int = 0
) -> Dictionary:
	var mcfg := GameConstants.get_map(map_id)
	var width := int(mcfg.get("gridWidth", GameConstants.GRID_SIZE))
	var height := int(mcfg.get("gridHeight", GameConstants.GRID_SIZE))
	var cells: Array = []
	for y in range(height):
		var row: Array = []
		for x in range(width):
			row.append({
				"x": x,
				"y": y,
				"terrain": GameConstants.TERRAIN_NONE,
				"unitId": null,
				"isShot": false,
				"isHit": false,
				"hiddenHit": false,
				"sonarDetected": false,
				"sonarScanned": false,
				"trapArmed": false,
				"trapTriggered": false
			})
		cells.append(row)

	var ice_count := int(mcfg.get("icebergCells", 0))
	if ice_count > 0:
		var ice_coords := generate_iceberg_coords(width, height, ice_count, map_seed, side_index)
		for pt in ice_coords:
			cells[int(pt["y"])][int(pt["x"])]["terrain"] = GameConstants.TERRAIN_ICEBERG

	return {
		"commanderId": commander_id,
		"mapId": String(mcfg.get("id", GameConstants.DEFAULT_MAP_ID)),
		"gridWidth": width,
		"gridHeight": height,
		"cells": cells,
		"units": create_initial_fleet(),
		"ammo": {
			"STANDARD": 999,
			"CLUSTER": 1,
			"RICOCHET": 1,
			"FLARE": 1
		},
		"skillUsed": false,
		"fogTurnsRemaining": 0,
		"plannedTraps": []
	}

static func get_unit_cells(unit: Dictionary, anchor_x: int, anchor_y: int, orientation: String = "H") -> Array:
	var use_ori := orientation if bool(unit.get("rotatable", true)) else "H"
	var result: Array = []
	for pt in unit["shape"]:
		var dx := int(pt["dx"])
		var dy := int(pt["dy"])
		if use_ori == "V":
			result.append({"x": anchor_x - dy, "y": anchor_y + dx})
		else:
			result.append({"x": anchor_x + dx, "y": anchor_y + dy})
	return result

static func can_place_unit(
	board: Dictionary,
	unit: Dictionary,
	anchor_x: int,
	anchor_y: int,
	orientation: String = "H",
	ignore_unit_id: String = "",
	forbid_shot_cells: bool = false
) -> bool:
	var eff_ignore := ignore_unit_id if ignore_unit_id != "" else String(unit["id"])
	var target_cells := get_unit_cells(unit, anchor_x, anchor_y, orientation)

	for pt in target_cells:
		var x := int(pt["x"])
		var y := int(pt["y"])
		if not is_in_bounds(x, y, board):
			return false
		if is_terrain_blocked(board, x, y):
			return false
		var cell: Dictionary = board["cells"][y][x]
		var existing_id = cell.get("unitId", null)
		if existing_id != null and String(existing_id) != "" and String(existing_id) != eff_ignore:
			return false
		if forbid_shot_cells and bool(cell.get("isShot", false)):
			return false
	return true

static func find_unit(board: Dictionary, unit_id: String) -> Dictionary:
	for u in board["units"]:
		if String(u["id"]) == unit_id:
			return u
	return {}

static func find_unit_index(board: Dictionary, unit_id: String) -> int:
	for i in range(board["units"].size()):
		if String(board["units"][i]["id"]) == unit_id:
			return i
	return -1

static func remove_unit_from_grid(board: Dictionary, unit_id: String) -> bool:
	var unit := find_unit(board, unit_id)
	if unit.is_empty():
		return false

	var h := get_grid_height(board)
	var w := get_grid_width(board)
	for y in range(h):
		for x in range(w):
			var cell: Dictionary = board["cells"][y][x]
			if cell.get("unitId", null) != null and String(cell["unitId"]) == unit_id:
				cell["unitId"] = null

	unit["placed"] = false
	unit["anchorX"] = -1
	unit["anchorY"] = -1
	unit["cells"] = []
	return true

static func place_unit_on_grid(
	board: Dictionary,
	unit_id: String,
	anchor_x: int,
	anchor_y: int,
	orientation: String = "H",
	forbid_shot_cells: bool = false
) -> bool:
	var unit := find_unit(board, unit_id)
	if unit.is_empty():
		return false

	if not can_place_unit(board, unit, anchor_x, anchor_y, orientation, unit_id, forbid_shot_cells):
		return false

	remove_unit_from_grid(board, unit_id)

	var occupied := get_unit_cells(unit, anchor_x, anchor_y, orientation)
	for pt in occupied:
		board["cells"][int(pt["y"])][int(pt["x"])]["unitId"] = unit_id

	unit["placed"] = true
	unit["anchorX"] = anchor_x
	unit["anchorY"] = anchor_y
	unit["orientation"] = orientation if bool(unit.get("rotatable", true)) else "H"
	unit["cells"] = occupied
	return true

static func clear_all_placements(board: Dictionary) -> void:
	for unit in board["units"]:
		remove_unit_from_grid(board, String(unit["id"]))

static func auto_place_fleet(board: Dictionary, reset_existing: bool = true, rng: RandomNumberGenerator = null) -> bool:
	if reset_existing:
		clear_all_placements(board)

	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()

	var units_to_place: Array = []
	for u in board["units"]:
		if not bool(u["placed"]):
			units_to_place.append(u)

	units_to_place.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["size"]) > int(b["size"])
	)

	var h := get_grid_height(board)
	var w := get_grid_width(board)
	for unit in units_to_place:
		var candidates: Array = []
		var orientations := ["H", "V"] if bool(unit.get("rotatable", true)) else ["H"]
		for ori in orientations:
			for y in range(h):
				for x in range(w):
					if can_place_unit(board, unit, x, y, ori):
						candidates.append({"x": x, "y": y, "ori": ori})
		if candidates.is_empty():
			return false
		var pick: Dictionary = candidates[r.randi_range(0, candidates.size() - 1)]
		place_unit_on_grid(board, String(unit["id"]), int(pick["x"]), int(pick["y"]), String(pick["ori"]))

	return are_all_units_placed(board)

static func are_all_units_placed(board: Dictionary) -> bool:
	var units: Array = board.get("units", [])
	if units.is_empty():
		return false
	var real_cells_count := 0
	for u in units:
		if not bool(u.get("placed", false)) or u.get("cells", []).size() != int(u.get("size", 0)):
			return false
		if not bool(u.get("isDecoy", false)):
			real_cells_count += int(u["size"])
	return real_cells_count == GameConstants.TOTAL_BASE_CELLS

static func get_remaining_real_cells(board: Dictionary) -> int:
	var total_real := 0
	var total_hits := 0
	for u in board.get("units", []):
		if not bool(u.get("isDecoy", false)):
			total_real += int(u.get("size", 0))
			total_hits += u.get("hitCells", []).size()
	return maxi(0, total_real - total_hits)

static func is_fleet_defeated(board: Dictionary) -> bool:
	return get_remaining_real_cells(board) == 0

static func normalize_board(raw: Dictionary) -> Dictionary:
	if raw.is_empty():
		return create_player_board()
	var b := raw.duplicate(true)
	b["commanderId"] = String(b.get("commanderId", "SPLITTER"))
	b["mapId"] = String(b.get("mapId", GameConstants.DEFAULT_MAP_ID))
	var cells: Array = b.get("cells", [])
	b["gridHeight"] = int(b.get("gridHeight", cells.size() if not cells.is_empty() else GameConstants.GRID_SIZE))
	b["gridWidth"] = int(b.get("gridWidth", cells[0].size() if (not cells.is_empty() and cells[0] is Array) else GameConstants.GRID_SIZE))
	b["skillUsed"] = bool(b.get("skillUsed", false))
	b["fogTurnsRemaining"] = int(b.get("fogTurnsRemaining", 0))
	var norm_traps: Array = []
	for tp in b.get("plannedTraps", []):
		if tp is Dictionary:
			norm_traps.append({"x": int(tp.get("x", 0)), "y": int(tp.get("y", 0))})
	b["plannedTraps"] = norm_traps

	var ammo: Dictionary = b.get("ammo", {})
	b["ammo"] = {
		"STANDARD": 999,
		"CLUSTER": int(ammo.get("CLUSTER", 0)) if ammo.get("CLUSTER", null) != null else 0,
		"RICOCHET": int(ammo.get("RICOCHET", 0)) if ammo.get("RICOCHET", null) != null else 0,
		"FLARE": int(ammo.get("FLARE", 0)) if ammo.get("FLARE", null) != null else 0
	}

	for y in range(cells.size()):
		for x in range(cells[y].size()):
			var c: Dictionary = cells[y][x]
			c["x"] = int(c.get("x", x))
			c["y"] = int(c.get("y", y))
			c["terrain"] = String(c.get("terrain", GameConstants.TERRAIN_NONE))
			c["isShot"] = bool(c.get("isShot", false))
			c["isHit"] = bool(c.get("isHit", false))
			c["hiddenHit"] = bool(c.get("hiddenHit", false))
			c["sonarDetected"] = bool(c.get("sonarDetected", false))
			c["sonarScanned"] = bool(c.get("sonarScanned", false))
			c["trapArmed"] = bool(c.get("trapArmed", false))
			c["trapTriggered"] = bool(c.get("trapTriggered", false))
			if c.get("unitId", null) != null:
				c["unitId"] = String(c["unitId"])

	var units: Array = b.get("units", [])
	for u in units:
		u["id"] = String(u.get("id", ""))
		u["size"] = int(u.get("size", 1))
		u["rotatable"] = bool(u.get("rotatable", true))
		u["isDecoy"] = bool(u.get("isDecoy", false))
		u["isSplitPart"] = bool(u.get("isSplitPart", false))
		u["placed"] = bool(u.get("placed", false))
		u["anchorX"] = int(u.get("anchorX", -1))
		u["anchorY"] = int(u.get("anchorY", -1))
		u["orientation"] = String(u.get("orientation", "H"))
		u["isSunk"] = bool(u.get("isSunk", false))
		u["decoyRevealed"] = bool(u.get("decoyRevealed", false))
		var norm_cells: Array = []
		for pt in u.get("cells", []):
			norm_cells.append({"x": int(pt["x"]), "y": int(pt["y"])})
		u["cells"] = norm_cells
		var norm_shape: Array = []
		for pt in u.get("shape", []):
			norm_shape.append({"dx": int(pt["dx"]), "dy": int(pt["dy"])})
		if norm_shape.is_empty() and u["size"] > 0:
			for i in range(u["size"]):
				norm_shape.append({"dx": i, "dy": 0})
		u["shape"] = norm_shape

	return b
