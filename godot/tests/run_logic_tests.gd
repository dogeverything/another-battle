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

	# 3. Phantom Skill
	var b_ph := BoardEngine.create_player_board("PHANTOM")
	var p_res := CommanderSkills.use_phantom_skill(b_ph, false)
	_assert(bool(p_res.get("valid", false)), "Vespera Noctis Phantom skill adds 3-cell decoy")
	_assert(BoardEngine.auto_place_fleet(b_ph, true), "Auto-place with Phantom decoy succeeds")
	_assert(BoardEngine.get_remaining_real_cells(b_ph) == 22, "Phantom decoy does not inflate 22 real cells")

	# 4. Sonar, Fog, Evacuator Skills
	var b_sonar := TacticalAI.setup_ai_board("SONAR")
	var b_fog := TacticalAI.setup_ai_board("FOG")
	var sr := CommanderSkills.use_sonar_skill(b_sonar, b_fog, 4, 4)
	_assert(bool(sr.get("valid", false)) and sr["scannedCells"].size() == 9, "Lyra Chen Sonar scans 3x3 (9 cells)")

	var fr := CommanderSkills.use_fog_skill(b_fog, b_sonar)
	_assert(bool(fr.get("valid", false)) and int(b_sonar["fogTurnsRemaining"]) == 2, "Viktor Krane Fog sets 2 turns")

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

	# 7. Verify all 6 scene resources load cleanly
	for path in [
		"res://scenes/menu_scene.tscn",
		"res://scenes/lobby_scene.tscn",
		"res://scenes/commander_scene.tscn",
		"res://scenes/deploy_scene.tscn",
		"res://scenes/battle_scene.tscn",
		"res://scenes/result_scene.tscn"
	]:
		var ps = load(path)
		_assert(ps != null, "Scene loaded cleanly: " + path)

	print("=== TEST SUMMARY: %d FAILED ===" % _failed)
	quit(1 if _failed > 0 else 0)
