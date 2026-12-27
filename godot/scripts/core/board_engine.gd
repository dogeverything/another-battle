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

static func create_player_board(commander_id: String = "SPLITTER") -> Dictionary:
	var cells: Array = []
	for y in range(GameConstants.GRID_SIZE):
		var row: Array = []
		for x in range(GameConstants.GRID_SIZE):
			row.append({
				"x": x,
				"y": y,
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

	return {
		"commanderId": commander_id,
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

static func is_in_bounds(x: int, y: int) -> bool:
	return x >= 0 and x < GameConstants.GRID_SIZE and y >= 0 and y < GameConstants.GRID_SIZE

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
		if not is_in_bounds(x, y):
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

	for y in range(GameConstants.GRID_SIZE):
		for x in range(GameConstants.GRID_SIZE):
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

	for unit in units_to_place:
		var candidates: Array = []
		var orientations := ["H", "V"] if bool(unit.get("rotatable", true)) else ["H"]
		for ori in orientations:
			for y in range(GameConstants.GRID_SIZE):
				for x in range(GameConstants.GRID_SIZE):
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

	var cells: Array = b.get("cells", [])
	for y in range(cells.size()):
		for x in range(cells[y].size()):
			var c: Dictionary = cells[y][x]
			c["x"] = int(c.get("x", x))
			c["y"] = int(c.get("y", y))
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
