class_name AmmoSystem
extends RefCounted

static func apply_cell_impact(target_board: Dictionary, x: int, y: int) -> Dictionary:
	if not BoardEngine.is_in_bounds(x, y, target_board):
		return {}
	if BoardEngine.is_terrain_blocked(target_board, x, y):
		return {}
	var cell: Dictionary = target_board["cells"][y][x]
	if bool(cell["isShot"]):
		return {}

	cell["isShot"] = true
	cell["sonarDetected"] = false
	cell["trapArmed"] = false
	cell["trapTriggered"] = false

	var uid = cell.get("unitId", null)
	if uid == null or String(uid) == "":
		cell["isHit"] = false
		return {
			"x": x,
			"y": y,
			"outcome": "MISS",
			"isHit": false,
			"unitSunk": null,
			"decoyRevealed": null
		}

	var unit := BoardEngine.find_unit(target_board, String(uid))
	cell["isHit"] = true
	cell["hiddenHit"] = false
	var key := "%d,%d" % [x, y]
	var revealed_hidden_hits: Array = []
	if not unit.is_empty():
		var hit_cells: Array = unit["hitCells"]
		if not hit_cells.has(key):
			hit_cells.append(key)
		# Reveal any concealed prior hit marks on this unit (from Evacuator relocation)
		for pt in unit.get("cells", []):
			var ux := int(pt["x"])
			var uy := int(pt["y"])
			var ucell: Dictionary = target_board["cells"][uy][ux]
			if bool(ucell.get("hiddenHit", false)):
				ucell["hiddenHit"] = false
				ucell["isShot"] = true
				ucell["isHit"] = true
				ucell["sonarDetected"] = false
				ucell["trapArmed"] = false
				ucell["trapTriggered"] = false
				revealed_hidden_hits.append({"x": ux, "y": uy})

	var unit_sunk = null
	var decoy_revealed = null

	if not unit.is_empty() and unit["hitCells"].size() >= int(unit["size"]):
		unit["isSunk"] = true
		if bool(unit.get("isDecoy", false)):
			unit["decoyRevealed"] = true
			decoy_revealed = {
				"id": unit["id"],
				"name": unit["name"],
				"cells": unit["cells"]
			}
		else:
			unit_sunk = {
				"id": unit["id"],
				"name": unit["name"],
				"size": unit["size"],
				"cells": unit["cells"]
			}

	return {
		"x": x,
		"y": y,
		"outcome": "HIT",
		"isHit": true,
		"unitId": String(uid),
		"unitSunk": unit_sunk,
		"decoyRevealed": decoy_revealed,
		"revealedHiddenHits": revealed_hidden_hits
	}

static func _pick_fog_deflected_target(defender_board: Dictionary, target_x: int, target_y: int, r: RandomNumberGenerator) -> Dictionary:
	var empty_unshot_other: Array = []
	var empty_unshot_all: Array = []
	var any_unshot: Array = []
	var h := BoardEngine.get_grid_height(defender_board)
	var w := BoardEngine.get_grid_width(defender_board)
	for fy in range(h):
		for fx in range(w):
			if BoardEngine.is_terrain_blocked(defender_board, fx, fy):
				continue
			var fcell: Dictionary = defender_board["cells"][fy][fx]
			if bool(fcell["isShot"]):
				continue
			var pt := {"x": fx, "y": fy}
			any_unshot.append(pt)
			var fuid = fcell.get("unitId", null)
			if fuid == null or String(fuid) == "":
				empty_unshot_all.append(pt)
				if fx != target_x or fy != target_y:
					empty_unshot_other.append(pt)
	var pick_pool := empty_unshot_other if not empty_unshot_other.is_empty() else (empty_unshot_all if not empty_unshot_all.is_empty() else any_unshot)
	if pick_pool.is_empty():
		return {}
	return pick_pool[r.randi_range(0, pick_pool.size() - 1)]

static func _collect_cluster_coords(defender_board: Dictionary, center_x: int, center_y: int, fog_deflected: bool) -> Array:
	var coords: Array = []
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var cx := center_x + dx
			var cy := center_y + dy
			if not BoardEngine.is_in_bounds(cx, cy, defender_board) or BoardEngine.is_terrain_blocked(defender_board, cx, cy) or bool(defender_board["cells"][cy][cx]["isShot"]):
				continue
			if fog_deflected:
				var cuid = defender_board["cells"][cy][cx].get("unitId", null)
				if cuid != null and String(cuid) != "":
					continue
			coords.append({"x": cx, "y": cy})
	if coords.is_empty() and fog_deflected and not BoardEngine.is_terrain_blocked(defender_board, center_x, center_y) and not bool(defender_board["cells"][center_y][center_x]["isShot"]):
		coords.append({"x": center_x, "y": center_y})
	return coords

static func _collect_unshot_bounce_pool(defender_board: Dictionary, fog_deflected: bool) -> Array:
	var pool: Array = []
	var h := BoardEngine.get_grid_height(defender_board)
	var w := BoardEngine.get_grid_width(defender_board)
	for y in range(h):
		for x in range(w):
			if BoardEngine.is_terrain_blocked(defender_board, x, y):
				continue
			var rc: Dictionary = defender_board["cells"][y][x]
			if bool(rc["isShot"]):
				continue
			if fog_deflected:
				var ruid = rc.get("unitId", null)
				if ruid != null and String(ruid) != "":
					continue
			pool.append({"x": x, "y": y})
	return pool

static func _maybe_restore_skill_on_base_sunk(
	attacker_board: Dictionary,
	defender_board: Dictionary,
	sunk_units: Array,
	r: RandomNumberGenerator
):
	if sunk_units.is_empty():
		return null
	var sunk_a_base_part := false
	for su in sunk_units:
		if BoardEngine.is_command_base_id(String(su.get("id", ""))):
			sunk_a_base_part = true
			break
	if not sunk_a_base_part:
		return null

	for u in defender_board.get("units", []):
		if BoardEngine.is_command_base_id(String(u.get("id", ""))) and not bool(u.get("isSunk", false)):
			return null
	return CommanderSkills.restore_random_skill_on_base_sunk(attacker_board, r)

static func resolve_fire_shot(
	attacker_board: Dictionary,
	defender_board: Dictionary,
	ammo_type: String,
	target_x: int,
	target_y: int,
	rng: RandomNumberGenerator = null
) -> Dictionary:
	if not BoardEngine.is_in_bounds(target_x, target_y, defender_board):
		return {"valid": false, "reason": "Tọa độ nằm ngoài bản đồ."}

	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()

	var type := ammo_type if ammo_type != "" else GameConstants.AMMO_STANDARD
	var impacts: Array = []

	var eff_x := target_x
	var eff_y := target_y
	var fog_deflected := false
	if int(attacker_board.get("fogTurnsRemaining", 0)) > 0:
		var picked_fog := _pick_fog_deflected_target(defender_board, target_x, target_y, r)
		if not picked_fog.is_empty():
			eff_x = int(picked_fog["x"])
			eff_y = int(picked_fog["y"])
			fog_deflected = true

	if type == GameConstants.AMMO_STANDARD:
		if BoardEngine.is_terrain_blocked(defender_board, eff_x, eff_y):
			return {"valid": false, "reason": "Không thể bắn vào tảng băng!"}
		if bool(defender_board["cells"][eff_y][eff_x]["isShot"]):
			return {"valid": false, "reason": "Ô này đã bị bắn trước đó!"}
		var res := apply_cell_impact(defender_board, eff_x, eff_y)
		if not res.is_empty():
			impacts.append(res)

	elif type == GameConstants.AMMO_CLUSTER:
		if int(attacker_board["ammo"].get("CLUSTER", 0)) <= 0:
			return {"valid": false, "reason": "Đã hết Tên Lửa 3x3!"}
		var cluster_coords := _collect_cluster_coords(defender_board, eff_x, eff_y, fog_deflected)
		if cluster_coords.is_empty():
			return {"valid": false, "reason": "Toàn bộ vùng 3x3 này đều đã bị bắn!"}

		attacker_board["ammo"]["CLUSTER"] = maxi(0, int(attacker_board["ammo"].get("CLUSTER", 1)) - 1)
		for pt in cluster_coords:
			var res := apply_cell_impact(defender_board, int(pt["x"]), int(pt["y"]))
			if not res.is_empty():
				impacts.append(res)

	elif type == GameConstants.AMMO_RICOCHET:
		if int(attacker_board["ammo"].get("RICOCHET", 0)) <= 0:
			return {"valid": false, "reason": "Đã hết Ngư Lôi!"}
		if BoardEngine.is_terrain_blocked(defender_board, eff_x, eff_y):
			return {"valid": false, "reason": "Không thể bắn ngư lôi vào tảng băng!"}
		if bool(defender_board["cells"][eff_y][eff_x]["isShot"]):
			return {"valid": false, "reason": "Ô mục tiêu đầu tiên đã bị bắn trước đó!"}

		attacker_board["ammo"]["RICOCHET"] = maxi(0, int(attacker_board["ammo"].get("RICOCHET", 1)) - 1)

		var primary_res := apply_cell_impact(defender_board, eff_x, eff_y)
		if not primary_res.is_empty():
			primary_res["bounceIndex"] = 0
			impacts.append(primary_res)

		var unshot_pool := _collect_unshot_bounce_pool(defender_board, fog_deflected)
		for b in range(1, 3):
			if unshot_pool.is_empty():
				break
			var rand_idx := r.randi_range(0, unshot_pool.size() - 1)
			var picked: Dictionary = unshot_pool[rand_idx]
			unshot_pool.remove_at(rand_idx)
			var bounce_res := apply_cell_impact(defender_board, int(picked["x"]), int(picked["y"]))
			if not bounce_res.is_empty():
				bounce_res["bounceIndex"] = b
				impacts.append(bounce_res)
	else:
		return {"valid": false, "reason": "Loại đạn không hợp lệ."}

	var any_hit := false
	var sunk_units: Array = []
	var revealed_decoys: Array = []
	for imp in impacts:
		if bool(imp.get("isHit", false)):
			any_hit = true
		if imp.get("unitSunk", null) != null:
			sunk_units.append(imp["unitSunk"])
		if imp.get("decoyRevealed", null) != null:
			revealed_decoys.append(imp["decoyRevealed"])

	var game_over := BoardEngine.is_fleet_defeated(defender_board)
	var restored_skill: Variant = null
	if not game_over:
		restored_skill = _maybe_restore_skill_on_base_sunk(attacker_board, defender_board, sunk_units, r)

	if fog_deflected and int(attacker_board.get("fogTurnsRemaining", 0)) > 0:
		attacker_board["fogTurnsRemaining"] = maxi(0, int(attacker_board["fogTurnsRemaining"]) - 1)

	var phantom_triggered := not revealed_decoys.is_empty()

	return {
		"valid": true,
		"ammoType": type,
		"targetX": eff_x,
		"targetY": eff_y,
		"fogDeflected": fog_deflected,
		"impacts": impacts,
		"anyHit": any_hit,
		"keepTurn": any_hit and not game_over and not phantom_triggered,
		"sunkUnits": sunk_units,
		"revealedDecoys": revealed_decoys,
		"restoredSkill": restored_skill,
		"gameOver": game_over
	}
