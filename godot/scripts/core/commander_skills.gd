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

	var part_a := BoardEngine.create_unit_from_template(unit, {
		"id": "%s_split_a" % unit["id"],
		"type": "ship",
		"name": "%s [A]" % base_short,
		"shortName": "%s [A]" % base_short,
		"size": size_a,
		"rotatable": size_a > 1,
		"isDecoy": false,
		"isSplitPart": true,
		"shape": _make_linear_shape(size_a)
	})

	var part_b := BoardEngine.create_unit_from_template(unit, {
		"id": "%s_split_b" % unit["id"],
		"type": "ship",
		"name": "%s [B]" % base_short,
		"shortName": "%s [B]" % base_short,
		"size": size_b,
		"rotatable": size_b > 1,
		"isDecoy": false,
		"isSplitPart": true,
		"shape": _make_linear_shape(size_b)
	})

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

	var phantom_unit := BoardEngine.create_unit_from_template(GameConstants.PHANTOM_SHIP_TEMPLATE, {
		"isDecoy": true,
		"isSplitPart": false
	})

	board["units"].append(phantom_unit)
	board["skillUsed"] = true

	if auto_place:
		BoardEngine.auto_place_fleet(board, false)

	return {
		"valid": true,
		"skill": "PHANTOM",
		"phantomUnit": phantom_unit
	}

static func use_trapper_skill(board: Dictionary, trap_coords: Array) -> Dictionary:
	if String(board.get("commanderId", "")) != "TRAPPER":
		return {"valid": false, "reason": "Chỉ huy hiện tại không có kỹ năng Bẫy Cảm Biến."}
	if trap_coords.is_empty():
		return {"valid": false, "reason": "Hãy chọn ít nhất 1 ô để đặt bẫy cảm biến!"}

	var unique_traps: Array = []
	var seen: Dictionary = {}
	for pt in trap_coords:
		var tx := int(pt["x"])
		var ty := int(pt["y"])
		if not BoardEngine.is_in_bounds(tx, ty, board):
			return {"valid": false, "reason": "Tọa độ đặt bẫy nằm ngoài bản đồ."}
		var key := "%d,%d" % [tx, ty]
		if not seen.has(key):
			seen[key] = true
			unique_traps.append({"x": tx, "y": ty})
			if unique_traps.size() >= GameConstants.TRAP_MAX_COUNT:
				break

	board["plannedTraps"] = unique_traps
	board["skillUsed"] = true
	return {
		"valid": true,
		"skill": "TRAPPER",
		"traps": unique_traps
	}

static func apply_planned_traps_to_enemy(trapper_board: Dictionary, enemy_board: Dictionary) -> Dictionary:
	var traps: Array = trapper_board.get("plannedTraps", [])
	var triggered: Array = []
	for pt in traps:
		var tx := int(pt["x"])
		var ty := int(pt["y"])
		if not BoardEngine.is_in_bounds(tx, ty, enemy_board) or BoardEngine.is_terrain_blocked(enemy_board, tx, ty):
			continue
		var cell: Dictionary = enemy_board["cells"][ty][tx]
		if bool(cell.get("isShot", false)):
			continue
		cell["trapArmed"] = true
		var uid = cell.get("unitId", null)
		if uid != null and String(uid) != "":
			cell["trapTriggered"] = true
			triggered.append({"x": tx, "y": ty})
		else:
			cell["trapTriggered"] = false
	return {
		"armedCount": traps.size(),
		"triggeredCells": triggered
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

	# Clear old shot/hit/sonar traces on the vacated cells (keep trapArmed, clear trapTriggered since unit left)
	for pt in old_cells:
		var old_cell: Dictionary = board["cells"][int(pt["y"])][int(pt["x"])]
		old_cell["isShot"] = false
		old_cell["isHit"] = false
		old_cell["hiddenHit"] = false
		old_cell["sonarDetected"] = false
		old_cell["sonarScanned"] = false
		old_cell["trapTriggered"] = false

	BoardEngine.place_unit_on_grid(board, String(unit["id"]), new_anchor_x, new_anchor_y, new_orientation, true)

	# Trigger any armed enemy traps on the newly occupied cells
	for pt in unit["cells"]:
		var ncell: Dictionary = board["cells"][int(pt["y"])][int(pt["x"])]
		if bool(ncell.get("trapArmed", false)) and not bool(ncell.get("isShot", false)):
			ncell["trapTriggered"] = true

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
	board["lastEvac"] = {
		"unitId": String(unit["id"]),
		"oldCells": old_cells,
		"newCells": unit["cells"].duplicate(true)
	}

	return {
		"valid": true,
		"skill": "EVACUATOR",
		"unitId": String(unit["id"]),
		"oldCells": old_cells,
		"newCells": unit["cells"],
		"preservedHits": new_hit_cells.size()
	}

static func use_sonar_skill(attacker_board: Dictionary, defender_board: Dictionary, center_x: int, center_y: int) -> Dictionary:
	if String(attacker_board.get("commanderId", "")) != "SONAR":
		return {"valid": false, "reason": "Chỉ huy hiện tại không có kỹ năng Quét Sonar."}
	if bool(attacker_board.get("skillUsed", false)):
		return {"valid": false, "reason": "Kỹ năng Quét Sonar đã được sử dụng!"}
	if not BoardEngine.is_in_bounds(center_x, center_y, defender_board):
		return {"valid": false, "reason": "Tọa độ quét Sonar nằm ngoài bản đồ."}

	var scanned_cells: Array = []
	var detected_cells: Array = []

	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var cx := center_x + dx
			var cy := center_y + dy
			if BoardEngine.is_in_bounds(cx, cy, defender_board):
				var cell: Dictionary = defender_board["cells"][cy][cx]
				cell["sonarScanned"] = true
				var has_unit := not BoardEngine.is_terrain_blocked(defender_board, cx, cy) and cell.get("unitId", null) != null and String(cell["unitId"]) != "" and not bool(cell["isShot"])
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

static func use_fog_skill(attacker_board: Dictionary, defender_board: Dictionary, top_left_x: int = 0, top_left_y: int = 0) -> Dictionary:
	if String(attacker_board.get("commanderId", "")) != "FOG":
		return {"valid": false, "reason": "Chỉ huy hiện tại không có kỹ năng Sương Mù."}
	if bool(attacker_board.get("skillUsed", false)):
		return {"valid": false, "reason": "Kỹ năng Sương Mù đã được sử dụng!"}
	if not BoardEngine.is_in_bounds(top_left_x, top_left_y, attacker_board):
		return {"valid": false, "reason": "Tọa độ Sương Mù nằm ngoài bản đồ."}

	var gw := BoardEngine.get_grid_width(attacker_board)
	var gh := BoardEngine.get_grid_height(attacker_board)
	var span_w := mini(4, gw)
	var span_h := mini(4, gh)
	var ax := clampi(top_left_x, 0, gw - span_w)
	var ay := clampi(top_left_y, 0, gh - span_h)

	var sunk_keys: Dictionary = {}
	for u in attacker_board.get("units", []):
		if bool(u.get("isSunk", false)):
			for pt in u.get("cells", []):
				sunk_keys["%d,%d" % [int(pt["x"]), int(pt["y"])]] = true

	var zone_cells: Array = []
	var cleared_cells: Array = []
	for cy in range(ay, ay + span_h):
		for cx in range(ax, ax + span_w):
			zone_cells.append({"x": cx, "y": cy})
			var ckey := "%d,%d" % [cx, cy]
			if BoardEngine.is_terrain_blocked(attacker_board, cx, cy) or sunk_keys.has(ckey):
				continue
			var cell: Dictionary = attacker_board["cells"][cy][cx]
			var had_trace := bool(cell.get("isShot", false)) or bool(cell.get("sonarDetected", false)) or bool(cell.get("trapTriggered", false))
			# Clear sonar/trap tracking strictly inside the 4x4 sector
			cell["sonarDetected"] = false
			cell["sonarScanned"] = false
			if bool(cell.get("trapTriggered", false)):
				cell["trapTriggered"] = false
				cell["trapArmed"] = false
			if bool(cell.get("isShot", false)):
				if bool(cell.get("isHit", false)):
					# Hide unsunk damage without healing; re-revealed when the unit is hit again
					cell["isShot"] = false
					cell["isHit"] = false
					cell["hiddenHit"] = true
				else:
					cell["isShot"] = false
					cell["isHit"] = false
			if had_trace:
				cleared_cells.append({"x": cx, "y": cy})

	attacker_board["skillUsed"] = true
	attacker_board["lastFogZone"] = {
		"x": ax,
		"y": ay,
		"width": span_w,
		"height": span_h,
		"clearedCount": cleared_cells.size()
	}
	defender_board["fogTurnsRemaining"] = 2

	return {
		"valid": true,
		"skill": "FOG",
		"fogTurnsRemaining": 2,
		"anchorX": ax,
		"anchorY": ay,
		"zoneCells": zone_cells,
		"clearedCells": cleared_cells,
		"clearedCount": cleared_cells.size()
	}

static func use_flare_skill(attacker_board: Dictionary, defender_board: Dictionary, center_x: int, center_y: int) -> Dictionary:
	if int(attacker_board.get("fogTurnsRemaining", 0)) > 0:
		return {"valid": false, "reason": "Sương mù dày đặc đang vô hiệu hóa Pháo Sáng Trinh Sát!"}
	if int(attacker_board["ammo"].get("FLARE", 0)) <= 0:
		return {"valid": false, "reason": "Đã hết Pháo Sáng Trinh Sát!"}
	if not BoardEngine.is_in_bounds(center_x, center_y, defender_board):
		return {"valid": false, "reason": "Tọa độ pháo sáng nằm ngoài bản đồ."}

	var scanned_cells: Array = []
	var enemy_present := false
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var cx := center_x + dx
			var cy := center_y + dy
			if BoardEngine.is_in_bounds(cx, cy, defender_board):
				scanned_cells.append({"x": cx, "y": cy})
				if BoardEngine.is_terrain_blocked(defender_board, cx, cy):
					continue
				var cell: Dictionary = defender_board["cells"][cy][cx]
				var uid = cell.get("unitId", null)
				if uid != null and String(uid) != "" and not bool(cell.get("isShot", false)):
					enemy_present = true

	attacker_board["ammo"]["FLARE"] = maxi(0, int(attacker_board["ammo"].get("FLARE", 1)) - 1)
	return {
		"valid": true,
		"skill": "FLARE",
		"centerX": center_x,
		"centerY": center_y,
		"scannedCells": scanned_cells,
		"enemyDetected": enemy_present
	}

static func restore_random_skill_on_base_sunk(board: Dictionary, rng: RandomNumberGenerator = null) -> Dictionary:
	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()

	var used_pool: Array = []
	if int(board["ammo"].get("CLUSTER", 0)) <= 0:
		used_pool.append({"id": "CLUSTER", "label": "Tên Lửa 3x3"})
	if int(board["ammo"].get("RICOCHET", 0)) <= 0:
		used_pool.append({"id": "RICOCHET", "label": "Ngư Lôi +2"})
	if int(board["ammo"].get("FLARE", 0)) <= 0:
		used_pool.append({"id": "FLARE", "label": "Pháo Sáng Trinh Sát"})

	var pool := used_pool
	if pool.is_empty():
		pool = [
			{"id": "CLUSTER", "label": "Tên Lửa 3x3"},
			{"id": "RICOCHET", "label": "Ngư Lôi +2"},
			{"id": "FLARE", "label": "Pháo Sáng Trinh Sát"}
		]

	var picked: Dictionary = pool[r.randi_range(0, pool.size() - 1)]
	var pid := String(picked["id"])
	board["ammo"][pid] = int(board["ammo"].get(pid, 0)) + 1

	return {
		"skillId": pid,
		"skillLabel": String(picked["label"])
	}
