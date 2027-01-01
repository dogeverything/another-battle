class_name TacticalAI
extends RefCounted

static func pick_ai_commander(rng: RandomNumberGenerator = null) -> String:
	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()
	var list := GameConstants.COMMANDER_ORDER
	return list[r.randi_range(0, list.size() - 1)]

static func setup_ai_board(
	commander_id: String = "",
	rng: RandomNumberGenerator = null,
	map_id: String = GameConstants.DEFAULT_MAP_ID,
	map_seed: int = 0,
	side_index: int = 1
) -> Dictionary:
	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()

	var chosen := commander_id if commander_id != "" else pick_ai_commander(r)
	var board := BoardEngine.create_player_board(chosen, map_id, map_seed, side_index)
	var gw := BoardEngine.get_grid_width(board)
	var gh := BoardEngine.get_grid_height(board)

	if chosen == "SPLITTER":
		var candidates := ["carrier", "battleship", "command_base"]
		var target_id: String = candidates[r.randi_range(0, candidates.size() - 1)]
		CommanderSkills.use_splitter_skill(board, target_id)
	elif chosen == "PHANTOM":
		CommanderSkills.use_phantom_skill(board, false)
	elif chosen == "TRAPPER":
		var all_cells: Array = []
		for ty in range(gh):
			for tx in range(gw):
				all_cells.append({"x": tx, "y": ty})
		var picked_traps: Array = []
		for _i in range(GameConstants.TRAP_MAX_COUNT):
			if all_cells.is_empty():
				break
			var idx := r.randi_range(0, all_cells.size() - 1)
			picked_traps.append(all_cells[idx])
			all_cells.remove_at(idx)
		CommanderSkills.use_trapper_skill(board, picked_traps)

	BoardEngine.auto_place_fleet(board, true, r)
	return board

static func choose_ai_skill_action(ai_board: Dictionary, player_board: Dictionary, rng: RandomNumberGenerator = null) -> Dictionary:
	if bool(ai_board.get("skillUsed", false)):
		return {}

	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()

	var cmd := String(ai_board.get("commanderId", ""))

	if cmd == "FOG":
		if int(player_board.get("fogTurnsRemaining", 0)) == 0:
			var aw := BoardEngine.get_grid_width(ai_board)
			var ah := BoardEngine.get_grid_height(ai_board)
			var span_w := mini(4, aw)
			var span_h := mini(4, ah)
			var sunk_keys: Dictionary = {}
			for u in ai_board.get("units", []):
				if bool(u.get("isSunk", false)):
					for pt in u.get("cells", []):
						sunk_keys["%d,%d" % [int(pt["x"]), int(pt["y"])]] = true
			var best_ax := 0
			var best_ay := 0
			var best_fog_score := -1.0
			for ay in range(maxi(1, ah - span_h + 1)):
				for ax in range(maxi(1, aw - span_w + 1)):
					var sc := 0.0
					for fy in range(ay, ay + span_h):
						for fx in range(ax, ax + span_w):
							var ckey := "%d,%d" % [fx, fy]
							if BoardEngine.is_terrain_blocked(ai_board, fx, fy) or sunk_keys.has(ckey):
								continue
							var c: Dictionary = ai_board["cells"][fy][fx]
							if bool(c.get("sonarDetected", false)) or bool(c.get("trapTriggered", false)):
								sc += 4.5
							if bool(c.get("isShot", false)):
								sc += 5.0 if bool(c.get("isHit", false)) else 1.2
					if sc > 0.0:
						sc += r.randf() * 0.35
					if sc > best_fog_score:
						best_fog_score = sc
						best_ax = ax
						best_ay = ay
			if best_fog_score >= 3.5 and r.randf() < 0.75:
				return {"skillType": "FOG", "params": {"x": best_ax, "y": best_ay}}

	elif cmd == "SONAR":
		var best_center := {}
		var best_score := -1.0
		var pw := BoardEngine.get_grid_width(player_board)
		var ph := BoardEngine.get_grid_height(player_board)
		for y in range(1, ph - 1):
			for x in range(1, pw - 1):
				var unshot_count := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if BoardEngine.is_terrain_blocked(player_board, x + dx, y + dy):
							continue
						var c: Dictionary = player_board["cells"][y + dy][x + dx]
						if not bool(c["isShot"]) and not bool(c["sonarScanned"]):
							unshot_count += 1
				if unshot_count >= 6:
					var score := float(unshot_count) + r.randf() * 0.5
					if score > best_score:
						best_score = score
						best_center = {"x": x, "y": y}
		if not best_center.is_empty() and r.randf() < 0.75:
			return {"skillType": "SONAR", "params": best_center}

	elif cmd == "EVACUATOR":
		var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		var aw := BoardEngine.get_grid_width(ai_board)
		var ah := BoardEngine.get_grid_height(ai_board)
		# Prioritize evacuating a damaged-but-unsunk unit first; otherwise an undamaged unit with nearby shots
		var candidates: Array = []
		for unit in ai_board["units"]:
			if not bool(unit.get("placed", false)) or bool(unit.get("isSunk", false)):
				continue
			if unit["hitCells"].size() > 0:
				candidates.push_front(unit)
			else:
				var danger_nearby := false
				for pt in unit["cells"]:
					for d in dirs:
						var nx: int = int(pt["x"]) + d.x
						var ny: int = int(pt["y"]) + d.y
						if BoardEngine.is_in_bounds(nx, ny, ai_board) and bool(ai_board["cells"][ny][nx]["isShot"]):
							danger_nearby = true
							break
					if danger_nearby:
						break
				if danger_nearby:
					candidates.append(unit)

		for unit in candidates:
			var orientations := ["H", "V"] if bool(unit.get("rotatable", true)) else ["H"]
			var valid_moves: Array = []
			for ori in orientations:
				for y in range(ah):
					for x in range(aw):
						if (x != int(unit["anchorX"]) or y != int(unit["anchorY"])) and BoardEngine.can_place_unit(
							ai_board, unit, x, y, ori, String(unit["id"]), true
						):
							valid_moves.append({"x": x, "y": y, "ori": ori})
			if not valid_moves.is_empty():
				var pick: Dictionary = valid_moves[r.randi_range(0, valid_moves.size() - 1)]
				return {
					"skillType": "EVACUATOR",
					"params": {
						"unitId": String(unit["id"]),
						"x": int(pick["x"]),
						"y": int(pick["y"]),
						"orientation": String(pick["ori"])
					}
				}

	return {}

static func execute_ai_skill(ai_board: Dictionary, player_board: Dictionary, decision: Dictionary) -> Dictionary:
	if decision.is_empty():
		return {}
	var st := String(decision.get("skillType", ""))
	var params: Dictionary = decision.get("params", {})
	if st == "FOG":
		return CommanderSkills.use_fog_skill(ai_board, player_board, int(params.get("x", 0)), int(params.get("y", 0)))
	if st == "SONAR":
		return CommanderSkills.use_sonar_skill(ai_board, player_board, int(params["x"]), int(params["y"]))
	if st == "EVACUATOR":
		return CommanderSkills.use_evacuator_skill(
			ai_board,
			String(params["unitId"]),
			int(params["x"]),
			int(params["y"]),
			String(params["orientation"])
		)
	return {}

static func choose_ai_shot(ai_board: Dictionary, player_board: Dictionary, rng: RandomNumberGenerator = null) -> Dictionary:
	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()

	var is_under_fog := int(ai_board.get("fogTurnsRemaining", 0)) > 0
	var pw := BoardEngine.get_grid_width(player_board)
	var ph := BoardEngine.get_grid_height(player_board)

	if not is_under_fog:
		var sonar_targets: Array = []
		for y in range(ph):
			for x in range(pw):
				if BoardEngine.is_terrain_blocked(player_board, x, y):
					continue
				var c: Dictionary = player_board["cells"][y][x]
				if not bool(c["isShot"]) and (bool(c["sonarDetected"]) or bool(c.get("trapTriggered", false))):
					sonar_targets.append({"x": x, "y": y})
		if not sonar_targets.is_empty():
			var target: Dictionary = sonar_targets[r.randi_range(0, sonar_targets.size() - 1)]
			if int(ai_board["ammo"].get("CLUSTER", 0)) > 0 and sonar_targets.size() >= 2:
				return {"ammoType": GameConstants.AMMO_CLUSTER, "x": int(target["x"]), "y": int(target["y"])}
			return {"ammoType": GameConstants.AMMO_STANDARD, "x": int(target["x"]), "y": int(target["y"])}

		var active_hits: Array = []
		for y in range(ph):
			for x in range(pw):
				var c: Dictionary = player_board["cells"][y][x]
				if bool(c["isShot"]) and bool(c["isHit"]) and c.get("unitId", null) != null:
					var unit := BoardEngine.find_unit(player_board, String(c["unitId"]))
					if not unit.is_empty() and not bool(unit.get("isSunk", false)):
						active_hits.append({"x": x, "y": y})

		if not active_hits.is_empty():
			var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
			var neighbor_pool: Array = []
			for hit in active_hits:
				for d in dirs:
					var nx: int = int(hit["x"]) + d.x
					var ny: int = int(hit["y"]) + d.y
					if BoardEngine.is_in_bounds(nx, ny, player_board) and not BoardEngine.is_terrain_blocked(player_board, nx, ny) and not bool(player_board["cells"][ny][nx]["isShot"]):
						neighbor_pool.append({"x": nx, "y": ny})
			if not neighbor_pool.is_empty():
				var chosen: Dictionary = neighbor_pool[r.randi_range(0, neighbor_pool.size() - 1)]
				if int(ai_board["ammo"].get("CLUSTER", 0)) > 0 and r.randf() < 0.45:
					return {"ammoType": GameConstants.AMMO_CLUSTER, "x": int(chosen["x"]), "y": int(chosen["y"])}
				return {"ammoType": GameConstants.AMMO_STANDARD, "x": int(chosen["x"]), "y": int(chosen["y"])}

	var unshot_cells: Array = []
	var parity_cells: Array = []
	for y in range(ph):
		for x in range(pw):
			if BoardEngine.is_terrain_blocked(player_board, x, y):
				continue
			if not bool(player_board["cells"][y][x]["isShot"]):
				unshot_cells.append({"x": x, "y": y})
				if (x + y) % 2 == 0:
					parity_cells.append({"x": x, "y": y})

	var pool := parity_cells if not parity_cells.is_empty() else unshot_cells
	var pick: Dictionary = pool[r.randi_range(0, pool.size() - 1)] if not pool.is_empty() else {"x": 0, "y": 0}

	if int(ai_board["ammo"].get("RICOCHET", 0)) > 0 and unshot_cells.size() > 15 and r.randf() < 0.35:
		return {"ammoType": GameConstants.AMMO_RICOCHET, "x": int(pick["x"]), "y": int(pick["y"])}

	if int(ai_board["ammo"].get("CLUSTER", 0)) > 0 and unshot_cells.size() > 25 and r.randf() < 0.25:
		var cx := clampi(int(pick["x"]), 1, pw - 2)
		var cy := clampi(int(pick["y"]), 1, ph - 2)
		var has_unshot := false
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if not BoardEngine.is_terrain_blocked(player_board, cx + dx, cy + dy) and not bool(player_board["cells"][cy + dy][cx + dx]["isShot"]):
					has_unshot = true
					break
			if has_unshot:
				break
		if has_unshot:
			return {"ammoType": GameConstants.AMMO_CLUSTER, "x": cx, "y": cy}

	return {"ammoType": GameConstants.AMMO_STANDARD, "x": int(pick["x"]), "y": int(pick["y"])}
