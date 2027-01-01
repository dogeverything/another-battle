extends SceneTree

var _failed := 0

func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("[PASS] ", msg)
	else:
		_failed += 1
		push_error("[FAIL] " + msg)
		print("[FAIL] ", msg)

func _initialize() -> void:
	print("=== ANOTHER BATTLE GODOT TEST SUITE ===")

	# 1. Board & 22-cell Fleet
	var b := BoardEngine.create_player_board("SPLITTER")
	_assert(BoardEngine.auto_place_fleet(b, true), "Auto-place 6 base units (22 cells)")
	_assert(BoardEngine.get_remaining_real_cells(b) == 22, "Remaining real cells == 22")

	# 2. Splitter Skill
	var b_split := BoardEngine.create_player_board("SPLITTER")
	var s_res := CommanderSkills.use_splitter_skill(b_split, "carrier")
	_assert(bool(s_res.get("valid", false)), "Kael Vance Splitter skill splits Carrier (5 -> 3 + 2)")
	_assert(b_split["units"].size() == 7, "Units count == 7 after split")
	_assert(BoardEngine.auto_place_fleet(b_split, true), "Auto-place after split succeeds with 22 real cells")

	# 3. Phantom Skill (destroying 3rd cell reveals decoy and ends attacker turn)
	var b_ph := BoardEngine.create_player_board("PHANTOM")
	var b_ph_atk := BoardEngine.create_player_board("SPLITTER")
	var p_res := CommanderSkills.use_phantom_skill(b_ph, false)
	_assert(bool(p_res.get("valid", false)), "Vespera Noctis Phantom skill adds 3-cell decoy")
	_assert(BoardEngine.auto_place_fleet(b_ph, true), "Auto-place with Phantom decoy succeeds")
	_assert(BoardEngine.get_remaining_real_cells(b_ph) == 22, "Phantom decoy does not inflate 22 real cells")
	var ph_unit := BoardEngine.find_unit(b_ph, "phantom_decoy")
	var ph_cells: Array = ph_unit["cells"]
	var ph_s1 := AmmoSystem.resolve_fire_shot(b_ph_atk, b_ph, GameConstants.AMMO_STANDARD, int(ph_cells[0]["x"]), int(ph_cells[0]["y"]))
	var ph_s2 := AmmoSystem.resolve_fire_shot(b_ph_atk, b_ph, GameConstants.AMMO_STANDARD, int(ph_cells[1]["x"]), int(ph_cells[1]["y"]))
	var ph_s3 := AmmoSystem.resolve_fire_shot(b_ph_atk, b_ph, GameConstants.AMMO_STANDARD, int(ph_cells[2]["x"]), int(ph_cells[2]["y"]))
	_assert(bool(ph_s1.get("keepTurn", false)) and bool(ph_s2.get("keepTurn", false)), "First 2 hits on Phantom decoy still report HIT and keep turn")
	_assert(ph_s3["revealedDecoys"].size() == 1 and not bool(ph_s3.get("keepTurn", true)), "3rd hit destroying Phantom decoy reveals it and forces opponent to lose turn")

	# 3b. Verify all commanders have re-evaluated stats and non-empty short stories
	for cid in GameConstants.COMMANDER_ORDER:
		var cinfo := GameConstants.get_commander(cid)
		var st_dict: Dictionary = cinfo.get("stats", {})
		_assert(String(cinfo.get("story", "")).length() > 40, "Commander %s has short story lore" % cid)
		_assert(int(st_dict.get("attack", 0)) > 0 and int(st_dict.get("defense", 0)) > 0 and int(st_dict.get("tactics", 0)) > 0, "Commander %s has valid tactical stats" % cid)

	# 4. Sonar, Fog, Evacuator Skills
	var b_sonar := TacticalAI.setup_ai_board("SONAR")
	var b_fog := TacticalAI.setup_ai_board("FOG")
	var sr := CommanderSkills.use_sonar_skill(b_sonar, b_fog, 4, 4)
	_assert(bool(sr.get("valid", false)) and sr["scannedCells"].size() == 9, "Lyra Chen Sonar scans 3x3 (9 cells)")

	var fr := CommanderSkills.use_fog_skill(b_fog, b_sonar, 1, 1)
	_assert(bool(fr.get("valid", false)) and int(b_sonar["fogTurnsRemaining"]) == 2, "Viktor Krane Fog sets 2 turns")
	var blocked_flare := CommanderSkills.use_flare_skill(b_sonar, b_fog, 4, 4)
	_assert(not bool(blocked_flare.get("valid", false)), "Flare is blocked while under Arctic Fog")
	var fog_shot := AmmoSystem.resolve_fire_shot(b_sonar, b_fog, GameConstants.AMMO_STANDARD, 4, 4)
	_assert(bool(fog_shot.get("fogDeflected", false)) and not bool(fog_shot.get("anyHit", true)), "Fog deflects opponent shot to guaranteed MISS")
	_assert(int(b_sonar["fogTurnsRemaining"]) == 1, "Fog decrements to 1 after deflected shot")

	# 4a0. Viktor Krane FOG 4x4 trace wipe (strictly scoped to 4x4, keeps sunk wrecks, preserves damage, clamps edges)
	var b_fw := BoardEngine.create_player_board("FOG")
	var b_fw_opp := BoardEngine.create_player_board("SONAR")
	BoardEngine.place_unit_on_grid(b_fw, "battleship", 1, 1, "H") # (1,1)..(4,1) unsunk
	BoardEngine.place_unit_on_grid(b_fw, "scout", 2, 3, "H") # (2,3),(3,3) sunk inside 4x4
	AmmoSystem.resolve_fire_shot(b_fw_opp, b_fw, GameConstants.AMMO_STANDARD, 1, 1) # unsunk HIT
	AmmoSystem.resolve_fire_shot(b_fw_opp, b_fw, GameConstants.AMMO_STANDARD, 4, 4) # MISS
	AmmoSystem.resolve_fire_shot(b_fw_opp, b_fw, GameConstants.AMMO_STANDARD, 2, 3)
	AmmoSystem.resolve_fire_shot(b_fw_opp, b_fw, GameConstants.AMMO_STANDARD, 3, 3)
	b_fw["cells"][1][2]["sonarDetected"] = true
	b_fw["cells"][1][3]["trapTriggered"] = true
	b_fw["cells"][1][3]["trapArmed"] = true
	# Outside 4x4 traces must remain intact
	b_fw["cells"][8][8]["sonarDetected"] = true
	b_fw["cells"][8][8]["trapTriggered"] = true
	b_fw["cells"][8][8]["isShot"] = true
	var fw_res := CommanderSkills.use_fog_skill(b_fw, b_fw_opp, 1, 1)
	_assert(bool(fw_res.get("valid", false)) and int(fw_res.get("zoneCells", []).size()) == 16, "Fog 4x4 returns 16 zone cells")
	_assert(not bool(b_fw["cells"][4][4]["isShot"]), "Fog 4x4 clears MISS inside zone")
	_assert(not bool(b_fw["cells"][1][1]["isShot"]) and bool(b_fw["cells"][1][1]["hiddenHit"]), "Fog 4x4 hides unsunk HIT without erasing damage")
	_assert(BoardEngine.find_unit(b_fw, "battleship")["hitCells"].size() == 1, "Fog 4x4 does NOT heal damaged ship")
	_assert(not bool(b_fw["cells"][1][2]["sonarDetected"]) and not bool(b_fw["cells"][1][3]["trapTriggered"]), "Fog 4x4 clears sonarDetected and trapTriggered inside zone")
	_assert(bool(b_fw["cells"][3][2]["isShot"]) and bool(b_fw["cells"][3][2]["isHit"]), "Fog 4x4 keeps sunk ship wreck visible")
	_assert(bool(b_fw["cells"][8][8]["sonarDetected"]) and bool(b_fw["cells"][8][8]["trapTriggered"]) and bool(b_fw["cells"][8][8]["isShot"]), "Fog 4x4 leaves traces OUTSIDE zone intact")
	# Once fog lifts, re-hitting battleship reveals its hiddenHit cleanly without double-counting
	b_fw_opp["fogTurnsRemaining"] = 0
	AmmoSystem.resolve_fire_shot(b_fw_opp, b_fw, GameConstants.AMMO_STANDARD, 2, 1)
	_assert(bool(b_fw["cells"][1][1]["isShot"]) and bool(b_fw["cells"][1][1]["isHit"]) and not bool(b_fw["cells"][1][1]["hiddenHit"]), "Hidden hit from Fog 4x4 reveals when unit is hit again")
	_assert(BoardEngine.find_unit(b_fw, "battleship")["hitCells"].size() == 2, "Re-hitting unit counts new hit cleanly (2/4, no double-count)")
	var b_fw_clamp := BoardEngine.create_player_board("FOG")
	var b_fw_clamp_opp := BoardEngine.create_player_board("SONAR")
	var fc_res := CommanderSkills.use_fog_skill(b_fw_clamp, b_fw_clamp_opp, 8, 9)
	_assert(int(fc_res.get("anchorX", -1)) == 6 and int(fc_res.get("anchorY", -1)) == 6, "Fog 4x4 clamps anchor (8,9) -> (6,6) on 10x10")

	# 4a. Universal Flare Recon 3x3 (detects presence only, does not reveal exact cell)
	var b_fl_atk := BoardEngine.create_player_board("SPLITTER")
	var b_fl_def := BoardEngine.create_player_board("SONAR")
	BoardEngine.place_unit_on_grid(b_fl_def, "scout", 4, 4, "H")
	var fl_res := CommanderSkills.use_flare_skill(b_fl_atk, b_fl_def, 4, 4)
	_assert(bool(fl_res.get("valid", false)) and bool(fl_res.get("enemyDetected", false)), "Flare 3x3 detects enemy presence in area")
	_assert(not bool(b_fl_def["cells"][4][4]["sonarDetected"]), "Flare does not reveal exact cell position")
	_assert(int(b_fl_atk["ammo"]["FLARE"]) == 0, "Flare charge consumed")

	# 4a2. Command Base sunk restores 1 random skill for attacker
	var b_cb_atk := BoardEngine.create_player_board("FOG")
	var b_cb_def := BoardEngine.create_player_board("SPLITTER")
	BoardEngine.place_unit_on_grid(b_cb_def, "command_base", 2, 2, "H")
	BoardEngine.place_unit_on_grid(b_cb_def, "scout", 8, 8, "H") # keep fleet alive after base sinks
	b_cb_atk["ammo"]["CLUSTER"] = 0
	b_cb_atk["ammo"]["RICOCHET"] = 0
	b_cb_atk["ammo"]["FLARE"] = 0
	b_cb_atk["skillUsed"] = true
	var cb_last := {}
	for pt in [{"x": 2, "y": 2}, {"x": 1, "y": 2}, {"x": 3, "y": 2}, {"x": 2, "y": 1}, {"x": 2, "y": 3}]:
		cb_last = AmmoSystem.resolve_fire_shot(b_cb_atk, b_cb_def, GameConstants.AMMO_STANDARD, int(pt["x"]), int(pt["y"]))
	var restored = cb_last.get("restoredSkill", null)
	var atk_restored_ok := false
	if restored is Dictionary and not restored.is_empty():
		var rid := String(restored.get("skillId", ""))
		atk_restored_ok = rid != "COMMANDER_SKILL" and int(b_cb_atk["ammo"].get(rid, 0)) == 1 and bool(b_cb_atk["skillUsed"])
	_assert(atk_restored_ok, "Sinking Command Base restores 1 random universal skill only (never commander skill)")

	# 4a3. Split Command Base: reward triggers ONLY after BOTH split parts are sunk
	var b_scb_atk := BoardEngine.create_player_board("SONAR")
	var b_scb_def := BoardEngine.create_player_board("SPLITTER")
	CommanderSkills.use_splitter_skill(b_scb_def, "command_base")
	BoardEngine.place_unit_on_grid(b_scb_def, "command_base_split_a", 0, 0, "H") # 3 cells: (0,0),(1,0),(2,0)
	BoardEngine.place_unit_on_grid(b_scb_def, "command_base_split_b", 0, 2, "H") # 2 cells: (0,2),(1,2)
	BoardEngine.place_unit_on_grid(b_scb_def, "scout", 8, 8, "H")
	var scb_r1 := {}
	for pt in [{"x": 0, "y": 0}, {"x": 1, "y": 0}, {"x": 2, "y": 0}]:
		scb_r1 = AmmoSystem.resolve_fire_shot(b_scb_atk, b_scb_def, GameConstants.AMMO_STANDARD, int(pt["x"]), int(pt["y"]))
	_assert(scb_r1.get("restoredSkill", null) == null, "Sinking only 1st half of split Command Base does NOT trigger reward")
	var scb_r2 := {}
	for pt in [{"x": 0, "y": 2}, {"x": 1, "y": 2}]:
		scb_r2 = AmmoSystem.resolve_fire_shot(b_scb_atk, b_scb_def, GameConstants.AMMO_STANDARD, int(pt["x"]), int(pt["y"]))
	_assert(scb_r2.get("restoredSkill", null) is Dictionary, "Sinking 2nd half of split Command Base triggers reward once")

	# 4b. Upgraded Akira Sato Evacuator: relocate damaged unit, clear old traces, hide hits, reveal all on next hit
	var b_evac := BoardEngine.create_player_board("EVACUATOR")
	var b_enemy := BoardEngine.create_player_board("SONAR")
	BoardEngine.place_unit_on_grid(b_evac, "battleship", 0, 0, "H") # (0,0),(1,0),(2,0),(3,0)
	AmmoSystem.resolve_fire_shot(b_enemy, b_evac, GameConstants.AMMO_STANDARD, 1, 0)
	AmmoSystem.resolve_fire_shot(b_enemy, b_evac, GameConstants.AMMO_STANDARD, 2, 0)
	var bship := BoardEngine.find_unit(b_evac, "battleship")
	_assert(bship["hitCells"].size() == 2, "Battleship has 2 hits before evacuation")

	var evac_bad := CommanderSkills.use_evacuator_skill(b_evac, "battleship", 1, 0, "V")
	_assert(not bool(evac_bad.get("valid", false)), "Evacuator blocks moving onto already-shot cell")

	var evac_ok := CommanderSkills.use_evacuator_skill(b_evac, "battleship", 6, 2, "V") # (6,2),(6,3),(6,4),(6,5)
	_assert(bool(evac_ok.get("valid", false)) and int(evac_ok.get("preservedHits", 0)) == 2, "Evacuator relocates damaged battleship preserving 2 hits")
	_assert(not bool(b_evac["cells"][0][1]["isShot"]) and not bool(b_evac["cells"][0][2]["isShot"]), "Old shot traces cleared after evacuation")
	_assert(bool(b_evac["cells"][3][6]["hiddenHit"]) and not bool(b_evac["cells"][3][6]["isShot"]), "Relocated hit cell (6,3) is hidden")
	_assert(bool(b_evac["cells"][4][6]["hiddenHit"]) and not bool(b_evac["cells"][4][6]["isShot"]), "Relocated hit cell (6,4) is hidden")

	var reveal_shot := AmmoSystem.resolve_fire_shot(b_enemy, b_evac, GameConstants.AMMO_STANDARD, 6, 2)
	_assert(bool(reveal_shot.get("anyHit", false)), "Shooting relocated battleship registers HIT")
	_assert(bool(b_evac["cells"][3][6]["isShot"]) and bool(b_evac["cells"][3][6]["isHit"]) and not bool(b_evac["cells"][3][6]["hiddenHit"]), "Hidden hit (6,3) revealed on next hit")
	_assert(bool(b_evac["cells"][4][6]["isShot"]) and bool(b_evac["cells"][4][6]["isHit"]) and not bool(b_evac["cells"][4][6]["hiddenHit"]), "Hidden hit (6,4) revealed on next hit")
	_assert(bship["hitCells"].size() == 3 and not bool(bship["isSunk"]), "Battleship now has 3/4 hits and is not sunk yet")

	var sink_shot := AmmoSystem.resolve_fire_shot(b_enemy, b_evac, GameConstants.AMMO_STANDARD, 6, 5)
	_assert(bool(bship["isSunk"]) and sink_shot["sunkUnits"].size() == 1, "4th hit sinks relocated battleship")

	# 4c. Trần Đại Nghĩa (TRAPPER - Việt Nam): 6x 1x1 traps, detect at start & on Evacuator move
	var b_trap := BoardEngine.create_player_board("TRAPPER")
	var b_opp := BoardEngine.create_player_board("EVACUATOR")
	BoardEngine.place_unit_on_grid(b_opp, "scout", 2, 2, "H") # (2,2), (3,2)
	var trap_res := CommanderSkills.use_trapper_skill(b_trap, [
		{"x": 2, "y": 2}, {"x": 8, "y": 8}, {"x": 0, "y": 9},
		{"x": 5, "y": 5}, {"x": 9, "y": 0}, {"x": 4, "y": 7}, {"x": 1, "y": 1}
	])
	_assert(bool(trap_res.get("valid", false)) and trap_res["traps"].size() == 6, "Trần Đại Nghĩa caps traps at 6")
	var apply_res := CommanderSkills.apply_planned_traps_to_enemy(b_trap, b_opp)
	_assert(apply_res["triggeredCells"].size() == 1 and bool(b_opp["cells"][2][2]["trapTriggered"]), "Trap at (2,2) triggers on enemy scout")
	_assert(bool(b_opp["cells"][8][8]["trapArmed"]) and not bool(b_opp["cells"][8][8]["trapTriggered"]), "Empty trap at (8,8) stays armed")
	# Opponent evacuates scout onto armed trap (8,8) -> triggers!
	CommanderSkills.use_evacuator_skill(b_opp, "scout", 8, 8, "H")
	_assert(bool(b_opp["cells"][8][8]["trapTriggered"]) and not bool(b_opp["cells"][2][2]["trapTriggered"]), "Evacuating onto armed trap (8,8) triggers it")

	# 5. Ammo: Cluster 3x3 & Ricochet +2
	var b_atk := TacticalAI.setup_ai_board("EVACUATOR")
	var b_def := TacticalAI.setup_ai_board("SPLITTER")
	var cl := AmmoSystem.resolve_fire_shot(b_atk, b_def, GameConstants.AMMO_CLUSTER, 5, 5)
	_assert(bool(cl.get("valid", false)) and cl["impacts"].size() == 9, "Cluster 3x3 impacts 9 cells")
	_assert(int(b_atk["ammo"]["CLUSTER"]) == 0, "Cluster charge consumed")

	var rc := AmmoSystem.resolve_fire_shot(b_atk, b_def, GameConstants.AMMO_RICOCHET, 0, 0)
	_assert(bool(rc.get("valid", false)) and rc["impacts"].size() == 3, "Ricochet impacts 1 + 2 bounce cells")
	_assert(int(b_atk["ammo"]["RICOCHET"]) == 0, "Ricochet charge consumed")

	# 6. Full AI vs AI match simulation
	var ai0 := TacticalAI.setup_ai_board("SPLITTER")
	var ai1 := TacticalAI.setup_ai_board("SONAR")
	var turn := 0
	var steps := 0
	var winner := -1
	while steps < 300:
		steps += 1
		var atk := ai0 if turn == 0 else ai1
		var def := ai1 if turn == 0 else ai0
		var sk := TacticalAI.choose_ai_skill_action(atk, def)
		if not sk.is_empty():
			TacticalAI.execute_ai_skill(atk, def, sk)
		var sh := TacticalAI.choose_ai_shot(atk, def)
		var res := AmmoSystem.resolve_fire_shot(atk, def, String(sh["ammoType"]), int(sh["x"]), int(sh["y"]))
		if bool(res.get("gameOver", false)):
			winner = turn
			break
		if not bool(res.get("keepTurn", false)):
			turn = 1 - turn
	_assert(winner != -1, "Full AI vs AI match finished cleanly in %d shots (winner: P%d)" % [steps, winner + 1])

	# 6b. Maps (10x10 Default, 12x12 Classic & 12x26 Frozen Sea) + Iceberg terrain rules
	var b_def10 := BoardEngine.create_player_board("SPLITTER")
	_assert(BoardEngine.get_grid_width(b_def10) == 10 and BoardEngine.get_grid_height(b_def10) == 10, "Default map is 10x10")

	var b_classic := BoardEngine.create_player_board("SPLITTER", GameConstants.MAP_CLASSIC_12X12, 12345, 0)
	_assert(BoardEngine.get_grid_width(b_classic) == 12 and BoardEngine.get_grid_height(b_classic) == 12, "Classic 12x12 map is 12x12")

	var b_ice0 := BoardEngine.create_player_board("SPLITTER", GameConstants.MAP_FROZEN_SEA_12X26, 77777, 0)
	var b_ice1 := BoardEngine.create_player_board("SONAR", GameConstants.MAP_FROZEN_SEA_12X26, 77777, 1)
	_assert(BoardEngine.get_grid_width(b_ice0) == 13 and BoardEngine.get_grid_height(b_ice0) == 12, "Frozen Sea half-board is 13x12 (12x26 seamless)")

	var ice0_pts: Array = []
	var ice1_pts: Array = []
	for iy in range(12):
		for ix in range(13):
			if BoardEngine.is_terrain_blocked(b_ice0, ix, iy):
				ice0_pts.append({"x": ix, "y": iy})
			if BoardEngine.is_terrain_blocked(b_ice1, ix, iy):
				ice1_pts.append({"x": ix, "y": iy})
	_assert(ice0_pts.size() == 8 and ice1_pts.size() == 8, "Frozen Sea has exactly 8 iceberg cells per side")

	# Verify across 15 seeds: total == 8 and connected iceberg block count in [2, 5]
	var blocks_ok := true
	for s in range(1, 16):
		var tb := BoardEngine.create_player_board("SPLITTER", GameConstants.MAP_FROZEN_SEA_12X26, s * 9973, s % 2)
		var visited := {}
		var block_count := 0
		var cell_count := 0
		for ty in range(12):
			for tx in range(13):
				if not BoardEngine.is_terrain_blocked(tb, tx, ty):
					continue
				cell_count += 1
				var k := "%d,%d" % [tx, ty]
				if visited.has(k):
					continue
				block_count += 1
				var q := [Vector2i(tx, ty)]
				visited[k] = true
				while not q.is_empty():
					var cur: Vector2i = q.pop_front()
					var dirs_arr: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
					for d in dirs_arr:
						var nx: int = cur.x + d.x
						var ny: int = cur.y + d.y
						var nk := "%d,%d" % [nx, ny]
						if BoardEngine.is_in_bounds(nx, ny, tb) and not visited.has(nk) and BoardEngine.is_terrain_blocked(tb, nx, ny):
							visited[nk] = true
							q.append(Vector2i(nx, ny))
		if cell_count != 8 or block_count < 2 or block_count > 5:
			blocks_ok = false
			break
	_assert(blocks_ok, "Frozen Sea generates 2..5 distinct iceberg blocks totaling 8 cells across 15 seeds")

	var first_ice: Dictionary = ice0_pts[0]
	var ice_scout := BoardEngine.find_unit(b_ice0, "scout")
	_assert(not BoardEngine.can_place_unit(b_ice0, ice_scout, int(first_ice["x"]), int(first_ice["y"]), "H"), "Cannot place ship onto iceberg cell")
	_assert(BoardEngine.auto_place_fleet(b_ice0, true), "Auto-place succeeds on Frozen Sea P0")
	_assert(BoardEngine.auto_place_fleet(b_ice1, true), "Auto-place succeeds on Frozen Sea P1")

	var t_ice: Dictionary = ice1_pts[0]
	var std_ice := AmmoSystem.resolve_fire_shot(b_ice0, b_ice1, GameConstants.AMMO_STANDARD, int(t_ice["x"]), int(t_ice["y"]))
	_assert(not bool(std_ice.get("valid", true)), "Cannot fire STANDARD onto iceberg")
	var cl_ice := AmmoSystem.resolve_fire_shot(b_ice0, b_ice1, GameConstants.AMMO_CLUSTER, int(t_ice["x"]), int(t_ice["y"]))
	var cl_hit_ice := false
	for imp in cl_ice.get("impacts", []):
		if BoardEngine.is_terrain_blocked(b_ice1, int(imp["x"]), int(imp["y"])):
			cl_hit_ice = true
	_assert(bool(cl_ice.get("valid", false)) and not cl_hit_ice, "CLUSTER skips iceberg cells cleanly")

	# 7. Verify all 8 scene resources load cleanly
	for path in [
		"res://scenes/splash_scene.tscn",
		"res://scenes/menu_scene.tscn",
		"res://scenes/lobby_scene.tscn",
		"res://scenes/map_select_scene.tscn",
		"res://scenes/commander_scene.tscn",
		"res://scenes/deploy_scene.tscn",
		"res://scenes/battle_scene.tscn",
		"res://scenes/result_scene.tscn"
	]:
		var ps = load(path)
		_assert(ps != null, "Scene loaded cleanly: " + path)

	print("=== TEST SUMMARY: %d FAILED ===" % _failed)
	quit(1 if _failed > 0 else 0)
