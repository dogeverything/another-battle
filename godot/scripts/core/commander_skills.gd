class_name CommanderSkills
extends RefCounted

static func _make_linear_shape(length: int) -> Array:
	var shape: Array = []
	for i in range(length):
		shape.append({"dx": i, "dy": 0})
	return shape

static func use_splitter_skill(board: Dictionary, target_unit_id: String) -> Dictionary:
	if String(board.get("commanderId", "")) != "SPLITTER":
		return {"valid": false, "reason": "Chỉ huy hiện tại không có kỹ năng Phân Tách."}
	if bool(board.get("skillUsed", false)):
		return {"valid": false, "reason": "Kỹ năng Phân Tách đã được sử dụng!"}

	var unit_idx := BoardEngine.find_unit_index(board, target_unit_id)
	if unit_idx == -1:
		return {"valid": false, "reason": "Không tìm thấy đơn vị cần phân tách."}

	var unit: Dictionary = board["units"][unit_idx]
	var size := int(unit["size"])
	if size <= 1:
		return {"valid": false, "reason": "Đơn vị phải lớn hơn 1 ô mới có thể phân tách!"}

	var was_placed := bool(unit.get("placed", false))
	BoardEngine.remove_unit_from_grid(board, String(unit["id"]))

	var size_a := int(ceili(float(size) / 2.0))
	var size_b := int(floori(float(size) / 2.0))
	var base_short := String(unit.get("shortName", unit.get("name", "Tàu")))

	var part_a := {
		"id": "%s_split_a" % unit["id"],
		"type": "ship",
		"name": "%s [A]" % base_short,
		"shortName": "%s [A]" % base_short,
		"size": size_a,
		"rotatable": size_a > 1,
		"isDecoy": false,
		"isSplitPart": true,
		"shape": _make_linear_shape(size_a),
		"color": int(unit.get("color", 0x00b4d8)),
		"placed": false,
		"anchorX": -1,
		"anchorY": -1,
		"orientation": "H",
		"cells": [],
		"hitCells": [],
		"isSunk": false,
		"decoyRevealed": false
	}

	var part_b := {
		"id": "%s_split_b" % unit["id"],
		"type": "ship",
		"name": "%s [B]" % base_short,
		"shortName": "%s [B]" % base_short,
		"size": size_b,
		"rotatable": size_b > 1,
		"isDecoy": false,
		"isSplitPart": true,
		"shape": _make_linear_shape(size_b),
		"color": int(unit.get("color", 0x00b4d8)),
		"placed": false,
		"anchorX": -1,
		"anchorY": -1,
		"orientation": "H",
		"cells": [],
		"hitCells": [],
		"isSunk": false,
		"decoyRevealed": false
	}

	board["units"].remove_at(unit_idx)
	board["units"].insert(unit_idx, part_b)
	board["units"].insert(unit_idx, part_a)
	board["skillUsed"] = true

	if was_placed:
		BoardEngine.auto_place_fleet(board, false)

	return {
		"valid": true,
		"skill": "SPLITTER",
		"originalUnitId": target_unit_id,
		"createdUnits": [part_a, part_b]
	}

static func use_phantom_skill(board: Dictionary, auto_place: bool = true) -> Dictionary:
	if String(board.get("commanderId", "")) != "PHANTOM":
		return {"valid": false, "reason": "Chỉ huy hiện tại không có kỹ năng Thuyền Ma."}
	if bool(board.get("skillUsed", false)):
		return {"valid": false, "reason": "Thuyền Ma đã được triệu hồi!"}

	var tpl := GameConstants.PHANTOM_SHIP_TEMPLATE
	var shape_copy: Array = []
	for pt in tpl["shape"]:
		shape_copy.append({"dx": int(pt["dx"]), "dy": int(pt["dy"])})

	var phantom_unit := {
		"id": String(tpl["id"]),
		"type": String(tpl["type"]),
		"name": String(tpl["name"]),
		"shortName": String(tpl["shortName"]),
		"size": int(tpl["size"]),
		"rotatable": bool(tpl["rotatable"]),
		"isDecoy": true,
		"isSplitPart": false,
		"shape": shape_copy,
		"color": int(tpl["color"]),
		"placed": false,
		"anchorX": -1,
		"anchorY": -1,
		"orientation": "H",
		"cells": [],
		"hitCells": [],
		"isSunk": false,
		"decoyRevealed": false
	}

	board["units"].append(phantom_unit)
	board["skillUsed"] = true

	if auto_place:
		BoardEngine.auto_place_fleet(board, false)

	return {
		"valid": true,
		"skill": "PHANTOM",
		"phantomUnit": phantom_unit
	}

static func use_evacuator_skill(
	board: Dictionary,
	unit_id: String,
	new_anchor_x: int,
	new_anchor_y: int,
	new_orientation: String = "H"
) -> Dictionary:
	if String(board.get("commanderId", "")) != "EVACUATOR":
		return {"valid": false, "reason": "Chỉ huy hiện tại không có kỹ năng Di Tản."}
	if bool(board.get("skillUsed", false)):
		return {"valid": false, "reason": "Kỹ năng Di Tản đã được sử dụng!"}

	var unit := BoardEngine.find_unit(board, unit_id)
	if unit.is_empty():
		return {"valid": false, "reason": "Không tìm thấy đơn vị cần di tản."}
	if bool(unit.get("isSunk", false)):
		return {"valid": false, "reason": "Không thể di tản đơn vị đã bị đánh chìm!"}

	var can_move := BoardEngine.can_place_unit(
		board, unit, new_anchor_x, new_anchor_y, new_orientation, String(unit["id"]), true
	)
	if not can_move:
		return {
			"valid": false,
			"reason": "Vị trí di tản không hợp lệ (tràn biên, trùng tàu khác hoặc ô đã bị địch bắn)!"
		}

	# Record which local segment indices of the unit were already hit
	var old_cells: Array = unit["cells"].duplicate(true)
	var old_hit_cells: Array = unit.get("hitCells", [])
	var hit_indices: Array[int] = []
	for i in range(old_cells.size()):
		var opt: Dictionary = old_cells[i]
		var old_key := "%d,%d" % [int(opt["x"]), int(opt["y"])]
		if old_hit_cells.has(old_key):
			hit_indices.append(i)

	# Clear old shot/hit/sonar traces on the vacated cells
	for pt in old_cells:
		var old_cell: Dictionary = board["cells"][int(pt["y"])][int(pt["x"])]
		old_cell["isShot"] = false
		old_cell["isHit"] = false
		old_cell["hiddenHit"] = false
		old_cell["sonarDetected"] = false
		old_cell["sonarScanned"] = false

	BoardEngine.place_unit_on_grid(board, String(unit["id"]), new_anchor_x, new_anchor_y, new_orientation, true)

	# Preserve hit damage on the unit at its new cells, but keep those hit marks hidden until hit again
	var new_hit_cells: Array = []
	var new_cells: Array = unit["cells"]
	for idx in hit_indices:
		if idx >= 0 and idx < new_cells.size():
			var npt: Dictionary = new_cells[idx]
			var nx := int(npt["x"])
			var ny := int(npt["y"])
			new_hit_cells.append("%d,%d" % [nx, ny])
			var new_cell: Dictionary = board["cells"][ny][nx]
			new_cell["isShot"] = false
			new_cell["isHit"] = false
			new_cell["hiddenHit"] = true
	unit["hitCells"] = new_hit_cells

	board["skillUsed"] = true

	return {
		"valid": true,
		"skill": "EVACUATOR",
		"unitId": String(unit["id"]),
		"newCells": unit["cells"],
		"preservedHits": new_hit_cells.size()
	}

static func use_sonar_skill(attacker_board: Dictionary, defender_board: Dictionary, center_x: int, center_y: int) -> Dictionary:
	if String(attacker_board.get("commanderId", "")) != "SONAR":
		return {"valid": false, "reason": "Chỉ huy hiện tại không có kỹ năng Đạn Dò Tìm."}
	if bool(attacker_board.get("skillUsed", false)):
		return {"valid": false, "reason": "Kỹ năng Đạn Dò Tìm đã được sử dụng!"}
	if not BoardEngine.is_in_bounds(center_x, center_y):
		return {"valid": false, "reason": "Tọa độ dò tìm nằm ngoài bản đồ."}

	var scanned_cells: Array = []
	var detected_cells: Array = []

	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var cx := center_x + dx
			var cy := center_y + dy
			if BoardEngine.is_in_bounds(cx, cy):
				var cell: Dictionary = defender_board["cells"][cy][cx]
				cell["sonarScanned"] = true
				var has_unit := cell.get("unitId", null) != null and String(cell["unitId"]) != "" and not bool(cell["isShot"])
				if has_unit:
					cell["sonarDetected"] = true
					detected_cells.append({"x": cx, "y": cy})
				scanned_cells.append({"x": cx, "y": cy, "detected": has_unit})

	attacker_board["skillUsed"] = true

	return {
		"valid": true,
		"skill": "SONAR",
		"centerX": center_x,
		"centerY": center_y,
		"scannedCells": scanned_cells,
		"detectedCells": detected_cells
	}

static func use_fog_skill(attacker_board: Dictionary, defender_board: Dictionary) -> Dictionary:
	if String(attacker_board.get("commanderId", "")) != "FOG":
		return {"valid": false, "reason": "Chỉ huy hiện tại không có kỹ năng Sương Mù."}
	if bool(attacker_board.get("skillUsed", false)):
		return {"valid": false, "reason": "Kỹ năng Sương Mù đã được sử dụng!"}

	attacker_board["skillUsed"] = true
	defender_board["fogTurnsRemaining"] = 2

	return {
		"valid": true,
		"skill": "FOG",
		"fogTurnsRemaining": 2
	}
