class_name BattleEffectsPresenter
extends RefCounted

var _owner: Node
var _stage: DioramaStage3D
var _hud: BattleHUD
var _on_sync_hud: Callable

func _init(owner: Node, stage: DioramaStage3D, hud: BattleHUD, on_sync_hud: Callable) -> void:
	_owner = owner
	_stage = stage
	_hud = hud
	_on_sync_hud = on_sync_hud

func _wait_sec(sec: float) -> bool:
	if _owner == null or not is_instance_valid(_owner) or not _owner.is_inside_tree():
		return false
	await _owner.get_tree().create_timer(sec).timeout
	return is_instance_valid(_owner) and _owner.is_inside_tree()

func play_skill_feedback(skill_type: String, res: Dictionary, by_me: bool) -> void:
	if skill_type == "FOG":
		AudioManager.play_commander_voice("FOG", "skill")
		AudioManager.play_sfx("smoke")
		if by_me and _stage != null and _stage.allied_board != null:
			var z_cells: Array = res.get("zoneCells", [])
			if not z_cells.is_empty():
				var fog_worlds: Array = []
				for pt in z_cells:
					fog_worlds.append(_stage.allied_board.cell_to_world(int(pt["x"]), int(pt["y"]), 0.05))
				_stage.spawn_evac_water_disturbance(fog_worlds)
		var cleared_n := int(res.get("clearedCount", 0))
		var my_vi := "☁ SƯƠNG MÙ KÍCH HOẠT — XÓA %d DẤU VẾT 4x4 & CHE MỜ RADAR ĐỊCH (2 LƯỢT)!" % cleared_n
		var my_en := ("☁ ARCTIC FOG ACTIVE — WIPED 1 TRACE IN 4x4 & SHROUDED RADAR (2 TURNS)!" if cleared_n == 1 else ("☁ ARCTIC FOG ACTIVE — WIPED %d TRACES IN 4x4 & SHROUDED RADAR (2 TURNS)!" % cleared_n))
		_hud.show_event_banner(
			Loc.pick(my_vi, my_en) if by_me else Loc.pick("☁ ĐỊCH TUNG SƯƠNG MÙ — MÙ TẦM NHÌN, LỆCH ĐẠN (2 LƯỢT) & XÓA DẤU VẾT 4x4!", "☁ ENEMY DEPLOYED FOG — RADAR BLINDED, SHOTS DEFLECTED (2 TURNS) & 4x4 TRACES WIPED!"),
			ThemeHelper.COL_PURPLE,
			3.4
		)
		await _wait_sec(0.50)

	elif skill_type == "FLARE":
		AudioManager.play_sfx("cannon", 1.75, -7.0)
		var cx := int(res.get("centerX", 4))
		var cy := int(res.get("centerY", 4))
		var detected := bool(res.get("enemyDetected", false))
		var scanned: Array = res.get("scannedCells", [])
		var target_board := _stage.enemy_board if by_me else _stage.allied_board
		var drop_world := target_board.cell_to_world(cx, cy, 0.15)
		_stage.play_flare_parachute_drop(drop_world, detected, 0.90)
		if not await _wait_sec(0.78):
			return
		target_board.play_flare_zone_flash(scanned, detected)
		if by_me:
			if detected:
				_hud.show_event_banner(Loc.pick("★ PHÁO SÁNG 3x3 [%s]: CÓ ĐỊCH TRONG KHU VỰC!", "★ RECON FLARE 3x3 [%s]: ENEMY DETECTED IN SECTOR!") % GameConstants.coord_label(cx, cy), ThemeHelper.COL_CRIMSON, 3.6)
			else:
				_hud.show_event_banner(Loc.pick("★ PHÁO SÁNG 3x3 [%s]: KHÔNG CÓ ĐỊCH TRONG KHU VỰC!", "★ RECON FLARE 3x3 [%s]: SECTOR CLEAR — NO ENEMY!") % GameConstants.coord_label(cx, cy), ThemeHelper.COL_CYAN, 3.2)
		await _wait_sec(0.55)

	elif skill_type == "SONAR":
		AudioManager.play_commander_voice("SONAR", "skill")
		AudioManager.play_sfx("cannon", 1.55, -7.0)
		var cx := int(res.get("centerX", 4))
		var cy := int(res.get("centerY", 4))
		var from_board := _stage.allied_board if by_me else _stage.enemy_board
		var target_board := _stage.enemy_board if by_me else _stage.allied_board
		var scanned: Array = res.get("scannedCells", [])
		_stage.play_awacs_sonar_flyby(from_board, target_board, cx, cy, scanned)
		if not await _wait_sec(1.20):
			return
		AudioManager.play_sfx("splash", 1.85, -6.0)
		if not await _wait_sec(0.80):
			return
		var detected: Array = res.get("detectedCells", [])
		if by_me:
			var coord_str := GameConstants.coord_label(cx, cy)
			var sonar_en := ("📡 SONAR SCAN [%s]: Detected 1 target cell!" % coord_str) if detected.size() == 1 else ("📡 SONAR SCAN [%s]: Detected %d target cells!" % [coord_str, detected.size()])
			_hud.show_event_banner(Loc.pick("📡 QUÉT SONAR [%s]: Phát hiện %d ô mục tiêu!" % [coord_str, detected.size()], sonar_en), ThemeHelper.COL_CYAN, 3.0)

	elif skill_type == "EVACUATOR":
		AudioManager.play_commander_voice("EVACUATOR", "skill")
		AudioManager.play_sfx("splash", 1.2)
		var evac_board := _stage.allied_board if by_me else _stage.enemy_board
		var old_cells: Array = res.get("oldCells", [])
		if evac_board != null and not old_cells.is_empty():
			var old_worlds: Array = []
			for pt in old_cells:
				old_worlds.append(evac_board.cell_to_world(int(pt["x"]), int(pt["y"]), 0.05))
			_stage.spawn_evac_water_disturbance(old_worlds)
		_hud.show_event_banner(Loc.pick("⚓ ĐÃ DI TẢN THÀNH CÔNG!", "⚓ EVACUATION COMPLETE!") if by_me else Loc.pick("⚓ Đối phương vừa kích hoạt Di Tản!", "⚓ Opponent activated Evacuate!"), ThemeHelper.COL_AMBER, 2.6)
		await _wait_sec(0.50)

func animate_shot_result(
	shot_res: Dictionary,
	fired_by_viewer: bool,
	target_board_data: Dictionary,
	used_optimistic: bool = false,
	optimistic_sent_ms: int = 0
) -> void:
	if bool(shot_res.get("fogDeflected", false)):
		_hud.show_event_banner(
			Loc.pick("☁ SƯƠNG MÙ LÀM LỆCH ĐƯỜNG ĐẠN!", "☁ ARCTIC FOG DEFLECTED YOUR SHOT!") if fired_by_viewer else Loc.pick("☁ ĐẠN ĐỊCH BỊ SƯƠNG MÙ LÀM LỆCH!", "☁ ENEMY SHOT DEFLECTED BY FOG!"),
			ThemeHelper.COL_PURPLE,
			2.4
		)

	var from_board := _stage.allied_board if fired_by_viewer else _stage.enemy_board
	var to_board := _stage.enemy_board if fired_by_viewer else _stage.allied_board
	var origin_world := from_board.global_position + Vector3(0, 1.2, 0)
	var ammo_type := String(shot_res.get("ammoType", GameConstants.AMMO_STANDARD))
	var shell_col: Color = GameConstants.AMMO_TYPES.get(ammo_type, GameConstants.AMMO_TYPES["STANDARD"])["color"]
	var impacts: Array = shot_res.get("impacts", [])

	if not await _animate_projectile_flight(ammo_type, impacts, from_board, to_board, origin_world, shell_col, used_optimistic, optimistic_sent_ms):
		return

	# Ship hit recoil feedback on visible ships (deduplicated per unit)
	var recoiled_units: Dictionary = {}
	for imp in impacts:
		if bool(imp.get("isHit", false)) and imp.get("unitId", null) != null:
			var uid := String(imp["unitId"])
			if not recoiled_units.has(uid):
				recoiled_units[uid] = true
				to_board.play_unit_hit_recoil(uid)

	var sunk_units: Array = shot_res.get("sunkUnits", [])
	var decoys: Array = shot_res.get("revealedDecoys", [])

	if not sunk_units.is_empty():
		AudioManager.play_sfx("sunk")
		_stage.add_camera_shake(0.55)
		var sunk0: Dictionary = sunk_units[0]
		var sunk_name := Loc.unit_name(String(sunk0.get("id", "")), false, String(sunk0.get("name", Loc.pick("Tàu địch", "Enemy Ship"))))
		_hud.show_event_banner(
			Loc.pick("💀 ĐÃ ĐÁNH CHÌM: %s!", "💀 SUNK: %s!") % sunk_name,
			ThemeHelper.COL_AMBER if fired_by_viewer else ThemeHelper.COL_CRIMSON,
			2.8
		)
		var target_cmd_id := String(target_board_data.get("commanderId", "SPLITTER"))
		for su in sunk_units:
			var su_id := String(su.get("id", ""))
			var full_unit := BoardEngine.find_unit(target_board_data, su_id)
			if full_unit.is_empty():
				full_unit = su
			if su_id != "":
				to_board.play_unit_sink_animation(su_id, full_unit, target_cmd_id)
			var sunk_worlds: Array = []
			for pt in su.get("cells", []):
				var wpos := to_board.cell_to_world(int(pt["x"]), int(pt["y"]), 0.15)
				sunk_worlds.append(wpos)
				_stage.spawn_impact_burst(wpos, true)
			if not sunk_worlds.is_empty():
				_stage.spawn_sunk_smoke_burst(sunk_worlds)

		if GameState.game_mode == GameConstants.MODE_PVE_AI and randf() < 0.65:
			_hud.show_chat_bubble(Loc.pick("🔥 Căng đấy!", "🔥 Getting intense!") if fired_by_viewer else Loc.pick("😎 Quá dễ!", "😎 Too easy!"), false)

		if not await _wait_sec(0.98):
			return
		var restored = shot_res.get("restoredSkill", null)
		if restored is Dictionary and not restored.is_empty():
			var rid := String(restored.get("skillId", ""))
			var slabel := String(restored.get("skillLabel", "Kỹ năng"))
			_hud.play_skill_restore_animation(rid, slabel, fired_by_viewer, _on_sync_hud)
	elif decoys.is_empty():
		if bool(shot_res.get("anyHit", false)):
			AudioManager.play_sfx("cannon", 0.8)
		else:
			AudioManager.play_sfx("splash")

	if not decoys.is_empty():
		AudioManager.play_sfx("smoke")
		_hud.show_event_banner(
			Loc.pick("👻 BẮN HẠ THUYỀN MA MỒI NHỬ — BẠN BỊ MẤT LƯỢT!", "👻 PHANTOM DECOY DESTROYED — YOU LOSE YOUR TURN!") if fired_by_viewer else Loc.pick("👻 ĐỊCH BẮN HẠ THUYỀN MA — ĐỐI PHƯƠNG MẤT LƯỢT!", "👻 ENEMY HIT PHANTOM DECOY — OPPONENT LOSES TURN!"),
			ThemeHelper.COL_PURPLE,
			3.2
		)

func _animate_projectile_flight(
	ammo_type: String,
	impacts: Array,
	from_board: DioramaBoard3D,
	to_board: DioramaBoard3D,
	origin_world: Vector3,
	shell_col: Color,
	used_optimistic: bool,
	optimistic_sent_ms: int
) -> bool:
	if ammo_type == GameConstants.AMMO_RICOCHET:
		AudioManager.play_sfx("splash", 0.95, -4.0)
		var torpedo_targets: Array = []
		for imp in impacts:
			torpedo_targets.append({
				"pos": to_board.cell_to_world(int(imp["x"]), int(imp["y"]), 0.1),
				"is_hit": bool(imp.get("isHit", false))
			})
		_stage.spawn_torpedo_split_salvo(from_board.global_position, to_board.global_position, torpedo_targets)
		return await _wait_sec(0.88)

	if used_optimistic:
		var elapsed := float(Time.get_ticks_msec() - optimistic_sent_ms) / 1000.0
		var rem := maxf(0.0, (0.52 if ammo_type == GameConstants.AMMO_CLUSTER else 0.34) - elapsed)
		if rem > 0.01 and not await _wait_sec(rem):
			return false
		for i in range(impacts.size()):
			var imp: Dictionary = impacts[i]
			var target_world := to_board.cell_to_world(int(imp["x"]), int(imp["y"]), 0.1)
			var is_hit := bool(imp.get("isHit", false))
			if i == 0:
				_stage.spawn_impact_burst(target_world, is_hit)
				if is_hit:
					_stage.add_camera_shake(0.36)
			elif ammo_type == GameConstants.AMMO_CLUSTER:
				AudioManager.play_sfx("cannon", 1.32 + float(i) * 0.04, -7.0)
				_stage.spawn_missile_arc(origin_world, target_world, 0.52, is_hit)
				if i < impacts.size() - 1 and not await _wait_sec(0.06):
					return false
			else:
				_stage.spawn_projectile_arc(origin_world, target_world, shell_col, 0.24, is_hit)
		if impacts.size() > 1:
			return await _wait_sec(0.56 if ammo_type == GameConstants.AMMO_CLUSTER else 0.26)
		return true

	if ammo_type == GameConstants.AMMO_CLUSTER:
		for i in range(impacts.size()):
			var imp: Dictionary = impacts[i]
			var target_world := to_board.cell_to_world(int(imp["x"]), int(imp["y"]), 0.1)
			var is_hit := bool(imp.get("isHit", false))
			AudioManager.play_sfx("cannon", 1.32 + float(i) * 0.04, -7.0)
			_stage.spawn_missile_arc(origin_world, target_world, 0.58, is_hit)
			if i < impacts.size() - 1 and not await _wait_sec(0.065):
				return false
		return await _wait_sec(0.62)

	AudioManager.play_sfx("cannon")
	for imp in impacts:
		var target_world := to_board.cell_to_world(int(imp["x"]), int(imp["y"]), 0.1)
		var is_hit := bool(imp.get("isHit", false))
		_stage.spawn_projectile_arc(origin_world, target_world, shell_col, 0.36, is_hit)
	return await _wait_sec(0.42)
