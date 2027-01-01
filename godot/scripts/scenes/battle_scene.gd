extends Node

const TURN_TIME_LIMIT := 15.0
const ONLINE_BUSY_WATCHDOG_MS := 6000
const QUICK_CHAT_COOLDOWN_MS := 1200

var _stage: DioramaStage3D
var _hud: BattleHUD
var _effects: BattleEffectsPresenter

var _selected_ammo: String = GameConstants.AMMO_STANDARD
var _skill_mode: String = "" # "", "FLARE", "SONAR", "EVAC_PICK", "EVAC_PLACE"
var _evac_unit_id: String = ""
var _evac_orientation: String = "H"
var _hover_enemy_cell: Vector2i = Vector2i(-1, -1)
var _hover_allied_cell: Vector2i = Vector2i(-1, -1)

var _busy: bool = false
var _match_ended: bool = false
var _exiting: bool = false
var _coin_toss_active: bool = false
var _turn_time_left: float = TURN_TIME_LIMIT
var _last_hud_viewer_idx: int = -1
var _hit_streaks: Array[int] = [0, 0]

var _optimistic_pending: bool = false
var _optimistic_sent_ms: int = 0
var _online_busy_since_ms: int = 0
var _last_chat_sent_ms: int = 0

func _ready() -> void:
	AudioManager.play_bgm("battle")

	_stage = DioramaStage3D.new()
	add_child(_stage)
	_stage.setup_layout(DioramaStage3D.StageLayout.DUAL_BATTLE)

	_hud = BattleHUD.new()
	add_child(_hud)
	_hud.ammo_selected.connect(_on_ammo_selected)
	_hud.flare_pressed.connect(_on_flare_button_pressed)
	_hud.skill_pressed.connect(_on_skill_button_pressed)
	_hud.quick_chat_selected.connect(_on_quick_chat_selected)
	_hud.menu_pressed.connect(_on_menu_pressed)
	_hud.privacy_confirmed.connect(_on_privacy_confirmed)

	_effects = BattleEffectsPresenter.new(self, _stage, _hud, _sync_hud)
	_reset_turn_timer()

	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		NetworkManager.message_received.connect(_on_net_message)
		NetworkManager.disconnected.connect(_on_net_disconnected)

	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		_hud.show_privacy_overlay(Loc.pick("CHUYỂN MÁY CHO NGƯỜI CHƠI %d", "PASS DEVICE TO PLAYER %d") % (GameState.current_turn + 1))

	_sync_view()
	_play_opening_coin_toss()

func _exit_tree() -> void:
	_exiting = true
	AudioManager.stop_countdown_tick()
	if NetworkManager.message_received.is_connected(_on_net_message):
		NetworkManager.message_received.disconnect(_on_net_message)
	if NetworkManager.disconnected.is_connected(_on_net_disconnected):
		NetworkManager.disconnected.disconnect(_on_net_disconnected)

func _wait_sec(sec: float) -> bool:
	if _exiting or not is_inside_tree():
		return false
	await get_tree().create_timer(sec).timeout
	return not _exiting and is_inside_tree()

func _viewer_idx() -> int:
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		return GameState.current_turn
	return GameState.get_my_index()

func _enemy_idx() -> int:
	return 1 - _viewer_idx()

func _is_enemy_turn_visual() -> bool:
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		return false
	return GameState.current_turn != GameState.get_my_index()

func _is_my_turn() -> bool:
	if _busy or _match_ended or _hud.is_privacy_visible():
		return false
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		return true
	return GameState.current_turn == GameState.get_my_index()

# --- Opening Sequence & Per-Frame Timer Loop ---

func _play_opening_coin_toss() -> void:
	_coin_toss_active = true
	_busy = true

	var front_idx := 0 if GameState.game_mode == GameConstants.MODE_LOCAL_PVP else GameState.get_my_index()
	var back_idx := 1 - front_idx
	var front_cmd_id := String(GameState.boards[front_idx].get("commanderId", GameState.commanders[front_idx]))
	var back_cmd_id := String(GameState.boards[back_idx].get("commanderId", GameState.commanders[back_idx]))

	var front_lbl := Loc.pick("BẠN", "YOU")
	var back_lbl := Loc.pick("ĐỐI PHƯƠNG", "OPPONENT")
	var front_wins := true
	var res_text := ""
	var res_col := ThemeHelper.COL_CYAN

	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		front_lbl = "P1"
		back_lbl = "P2"
		front_wins = GameState.current_turn == 0
		res_text = Loc.pick("NGƯỜI CHƠI 1 ĐI TRƯỚC!", "PLAYER 1 GOES FIRST!") if front_wins else Loc.pick("NGƯỜI CHƠI 2 ĐI TRƯỚC!", "PLAYER 2 GOES FIRST!")
		res_col = ThemeHelper.COL_CYAN if front_wins else ThemeHelper.COL_AMBER
	else:
		front_wins = GameState.current_turn == front_idx
		res_text = Loc.pick("BẠN ĐI TRƯỚC!", "YOU GO FIRST!") if front_wins else Loc.pick("ĐỐI PHƯƠNG ĐI TRƯỚC!", "OPPONENT GOES FIRST!")
		res_col = ThemeHelper.COL_CYAN if front_wins else ThemeHelper.COL_CRIMSON

	var coin := CoinTossWidget.new()
	_hud.ui_root.add_child(coin)
	coin.play_toss(front_cmd_id, back_cmd_id, front_lbl, back_lbl, front_wins, res_text, res_col)
	await coin.toss_finished
	if _exiting or not is_inside_tree():
		return

	_coin_toss_active = false
	_reset_turn_timer()
	_sync_view()
	_notify_initial_triggered_traps()

	if GameState.game_mode == GameConstants.MODE_PVE_AI and GameState.current_turn == 1:
		await _run_ai_turn()
	else:
		_busy = false
		_sync_hud()

func _notify_initial_triggered_traps() -> void:
	var en_b: Dictionary = GameState.boards[_enemy_idx()]
	var triggered_count := 0
	for row in en_b.get("cells", []):
		for c in row:
			if bool(c.get("trapTriggered", false)) and not bool(c.get("isShot", false)):
				triggered_count += 1
	if triggered_count > 0:
		var trap_en := "★ SENSOR TRAPS: Detected 1 enemy ship cell!" if triggered_count == 1 else ("★ SENSOR TRAPS: Detected %d enemy ship cells!" % triggered_count)
		_hud.show_event_banner(Loc.pick("★ BẪY CẢM BIẾN: Phát hiện %d ô đơn vị địch đã giẫm bẫy!" % triggered_count, trap_en), ThemeHelper.COL_AMBER, 4.0)

func _process(delta: float) -> void:
	if _match_ended or _coin_toss_active or _hud == null:
		AudioManager.stop_countdown_tick()
		return

	# Safety watchdog: never let an unacknowledged online packet freeze controls forever
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP and _busy and _online_busy_since_ms > 0:
		if Time.get_ticks_msec() - _online_busy_since_ms > ONLINE_BUSY_WATCHDOG_MS:
			_busy = false
			_optimistic_pending = false
			_online_busy_since_ms = 0
			_hud.show_event_banner(Loc.pick("⚠ Máy chủ không phản hồi kịp — đã mở khóa điều khiển!", "⚠ Server response timed out — controls unlocked!"), ThemeHelper.COL_CRIMSON, 3.0)
			_sync_hud()

	var enemy_turn := _is_enemy_turn_visual()
	_hud.update_turn_clock_visual(enemy_turn, delta)
	if enemy_turn:
		AudioManager.stop_countdown_tick()
		return

	if _is_my_turn():
		_turn_time_left = maxf(0.0, _turn_time_left - delta)
		_hud.set_timer_state(_turn_time_left, TURN_TIME_LIMIT, true)
		if _turn_time_left > 0.0 and _turn_time_left <= 5.0:
			AudioManager.start_countdown_tick()
		else:
			AudioManager.stop_countdown_tick()
		if _turn_time_left <= 0.0:
			AudioManager.stop_countdown_tick()
			_on_turn_timeout()
	else:
		AudioManager.stop_countdown_tick()
		_hud.set_timer_state(_turn_time_left, TURN_TIME_LIMIT, false)

func _reset_turn_timer() -> void:
	_turn_time_left = TURN_TIME_LIMIT
	if _hud != null:
		_hud.set_timer_state(_turn_time_left, TURN_TIME_LIMIT, _is_my_turn())

func _clear_targeting_mode() -> void:
	_skill_mode = ""
	_evac_unit_id = ""
	if _stage != null:
		_stage.allied_board.clear_hover()
		_stage.enemy_board.clear_hover()

func _on_turn_timeout() -> void:
	if _busy or _match_ended:
		return
	_clear_targeting_mode()

	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		if not NetworkManager.send_message("TURN_TIMEOUT", {}):
			_hud.show_event_banner(Loc.pick("⚠ Mất kết nối máy chủ!", "⚠ Disconnected from server!"), ThemeHelper.COL_CRIMSON, 3.0)
			return
		_busy = true
		_online_busy_since_ms = Time.get_ticks_msec()
		_hud.show_event_banner(Loc.pick("⏳ HẾT GIỜ 15 GIÂY — CHUYỂN LƯỢT!", "⏳ TIME UP (15s) — TURN SWITCHED!"), ThemeHelper.COL_CRIMSON, 3.0)
		return

	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	var my_board: Dictionary = GameState.boards[v_idx]
	if int(my_board.get("fogTurnsRemaining", 0)) > 0:
		my_board["fogTurnsRemaining"] = maxi(0, int(my_board["fogTurnsRemaining"]) - 1)

	_hud.show_event_banner(Loc.pick("⏳ HẾT GIỜ 15 GIÂY — MẤT LƯỢT BẮN!", "⏳ TIME UP (15s) — TURN FORFEITED!"), ThemeHelper.COL_CRIMSON, 3.2)
	_hit_streaks[v_idx] = 0
	_refresh_streak_badges(-1)
	GameState.current_turn = e_idx
	_reset_turn_timer()

	if GameState.game_mode == GameConstants.MODE_PVE_AI:
		_busy = true
		_sync_hud()
		await _run_ai_turn()
	elif GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		_busy = false
		_hud.show_privacy_overlay(Loc.pick("HẾT GIỜ! CHUYỂN MÁY CHO NGƯỜI CHƠI %d", "TIME UP! PASS DEVICE TO PLAYER %d") % (e_idx + 1))

# --- View & HUD Synchronization ---

func _sync_view() -> void:
	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	var my_board: Dictionary = GameState.boards[v_idx]
	var en_board: Dictionary = GameState.boards[e_idx]
	var under_fog := int(my_board.get("fogTurnsRemaining", 0)) > 0

	var p_title := (Loc.pick("HẠM ĐỘI P%d", "P%d FLEET") % (v_idx + 1)) if GameState.game_mode == GameConstants.MODE_LOCAL_PVP else Loc.pick("HẠM ĐỘI TA", "ALLIED FLEET")
	var e_title := (Loc.pick("VÙNG BIỂN P%d", "P%d WATERS") % (e_idx + 1)) if GameState.game_mode == GameConstants.MODE_LOCAL_PVP else Loc.pick("VÙNG BIỂN ĐỊCH", "ENEMY WATERS")
	_stage.allied_board.configure(false, p_title, true)
	_stage.enemy_board.configure(true, e_title, false)
	_stage.allied_board.sync_from_board(my_board, true, false)
	_stage.enemy_board.sync_from_board(en_board, false, under_fog)
	_stage.allied_board.clear_hover()
	_stage.enemy_board.clear_hover()
	_sync_hud()

func _sync_hud() -> void:
	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	var my_board: Dictionary = GameState.boards[v_idx]
	var en_board: Dictionary = GameState.boards[e_idx]
	var viewer_changed := _last_hud_viewer_idx != v_idx
	_last_hud_viewer_idx = v_idx

	if viewer_changed:
		_refresh_streak_badges(-1)

	# Auto-fallback to STANDARD if current special ammo is depleted or flare blocked by fog
	if _selected_ammo != GameConstants.AMMO_STANDARD and int(my_board["ammo"].get(_selected_ammo, 0)) <= 0:
		_selected_ammo = GameConstants.AMMO_STANDARD
	if int(my_board.get("fogTurnsRemaining", 0)) > 0 and _skill_mode == "FLARE":
		_skill_mode = ""

	var enemy_turn_vis := _is_enemy_turn_visual()
	_hud.sync_hud(my_board, en_board, v_idx, viewer_changed, _is_my_turn(), enemy_turn_vis, _selected_ammo, _skill_mode)

	if _stage != null:
		var focus_enemy := (not enemy_turn_vis) and _skill_mode != "EVAC_PICK" and _skill_mode != "EVAC_PLACE" and _skill_mode != "FOG_CLEAR"
		_stage.set_turn_focus(focus_enemy, viewer_changed)

# --- HUD Button Callbacks ---

func _on_ammo_selected(ammo_id: String) -> void:
	if not _is_my_turn():
		return
	var my_board: Dictionary = GameState.boards[_viewer_idx()]
	if _skill_mode == "" and _selected_ammo == ammo_id:
		_selected_ammo = GameConstants.AMMO_STANDARD
		_sync_hud()
		return
	if ammo_id != GameConstants.AMMO_STANDARD and int(my_board["ammo"].get(ammo_id, 0)) <= 0:
		return
	_skill_mode = ""
	_selected_ammo = ammo_id
	if ammo_id == GameConstants.AMMO_CLUSTER or ammo_id == GameConstants.AMMO_RICOCHET:
		AudioManager.play_soldier_voice(String(my_board.get("commanderId", "SPLITTER")), ammo_id.to_lower())
	_sync_hud()

func _on_menu_pressed() -> void:
	GameState.return_to_menu(true)

func _on_privacy_confirmed() -> void:
	_reset_turn_timer()
	_sync_view()

func _on_flare_button_pressed() -> void:
	if not _is_my_turn():
		return
	var my_board: Dictionary = GameState.boards[_viewer_idx()]
	if _skill_mode == "FLARE":
		_clear_targeting_mode()
		_sync_hud()
		return
	if int(my_board["ammo"].get("FLARE", 0)) <= 0:
		return
	_skill_mode = "FLARE"
	_selected_ammo = GameConstants.AMMO_STANDARD
	_evac_unit_id = ""
	AudioManager.play_soldier_voice(String(my_board.get("commanderId", "SPLITTER")), "flare")
	_hud.show_event_banner(Loc.pick("★ PHÁO SÁNG 3x3: Click vùng biển địch để soi!", "★ RECON FLARE 3x3: Click enemy grid to scan!"), ThemeHelper.COL_AMBER, 2.6)
	_sync_hud()

func _on_skill_button_pressed() -> void:
	if not _is_my_turn():
		return
	var my_board: Dictionary = GameState.boards[_viewer_idx()]
	var cid := String(my_board.get("commanderId", ""))
	if bool(my_board.get("skillUsed", false)):
		return

	if _skill_mode != "":
		_clear_targeting_mode()
		_sync_hud()
		return

	if cid == "FOG":
		_skill_mode = "FOG_CLEAR"
		_hud.show_event_banner(Loc.pick("☁ SƯƠNG MÙ BẮC CỰC: Click vùng 4x4 bên trái để xóa dấu vết & phủ sương 2 lượt!", "☁ ARCTIC FOG: Click a 4x4 zone on your left board to wipe traces & shroud enemy for 2 turns!"), ThemeHelper.COL_AMBER, 3.0)
		_sync_hud()
	elif cid == "SONAR":
		_skill_mode = "SONAR"
		_hud.show_event_banner(Loc.pick("📡 QUÉT SONAR: Click vùng biển địch để quét 3x3!", "📡 SONAR SCAN: Click enemy grid for 3x3 scan!"), ThemeHelper.COL_CYAN, 2.6)
		_sync_hud()
	elif cid == "EVACUATOR":
		_skill_mode = "EVAC_PICK"
		_evac_unit_id = ""
		_hud.show_event_banner(Loc.pick("⚓ DI TẢN: Click tàu chưa chìm bên trái để di dời!", "⚓ EVACUATE: Click an unsunk allied ship on the left!"), ThemeHelper.COL_AMBER, 2.8)
		_sync_hud()

# --- Input & Hover Targeting ---

func _unhandled_input(event: InputEvent) -> void:
	if not _is_my_turn():
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R and _skill_mode == "EVAC_PLACE":
			_evac_orientation = "V" if _evac_orientation == "H" else "H"
			_update_hovers()
		elif event.keycode == KEY_ESCAPE:
			if _skill_mode != "":
				_clear_targeting_mode()
				_sync_hud()
			elif _selected_ammo != GameConstants.AMMO_STANDARD:
				_selected_ammo = GameConstants.AMMO_STANDARD
				_sync_hud()

	elif event is InputEventMouseMotion:
		var ec := _stage.raycast_board_cell(event.position, _stage.enemy_board)
		var ac := _stage.raycast_board_cell(event.position, _stage.allied_board)
		if ec != _hover_enemy_cell or ac != _hover_allied_cell:
			_hover_enemy_cell = ec
			_hover_allied_cell = ac
			_update_hovers()

	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT and _skill_mode == "EVAC_PLACE":
			_evac_orientation = "V" if _evac_orientation == "H" else "H"
			_update_hovers()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			_handle_board_left_click(event.position)

func _get_fog_anchor_from_cell(board: Dictionary, cell: Vector2i) -> Vector2i:
	var gw := BoardEngine.get_grid_width(board)
	var gh := BoardEngine.get_grid_height(board)
	return Vector2i(clampi(cell.x - 1, 0, maxi(0, gw - 4)), clampi(cell.y - 1, 0, maxi(0, gh - 4)))

func _handle_board_left_click(screen_pos: Vector2) -> void:
	if _skill_mode == "SONAR" or _skill_mode == "FLARE":
		var skill_ec := _stage.raycast_board_cell(screen_pos, _stage.enemy_board)
		if skill_ec.x >= 0 and skill_ec.y >= 0:
			_execute_skill(_skill_mode, {"x": skill_ec.x, "y": skill_ec.y})
		return

	if _skill_mode == "FOG_CLEAR":
		var ac := _stage.raycast_board_cell(screen_pos, _stage.allied_board)
		if ac.x >= 0 and ac.y >= 0:
			var anchor := _get_fog_anchor_from_cell(GameState.boards[_viewer_idx()], ac)
			_execute_skill("FOG", {"x": anchor.x, "y": anchor.y})
		return

	if _skill_mode == "EVAC_PICK":
		var ac := _stage.raycast_board_cell(screen_pos, _stage.allied_board)
		if ac.x >= 0 and ac.y >= 0:
			var my_board: Dictionary = GameState.boards[_viewer_idx()]
			var uid = my_board["cells"][ac.y][ac.x].get("unitId", null)
			if uid != null and String(uid) != "":
				var unit := BoardEngine.find_unit(my_board, String(uid))
				if not unit.is_empty() and not bool(unit.get("isSunk", false)):
					_evac_unit_id = String(uid)
					_evac_orientation = String(unit.get("orientation", "H"))
					_skill_mode = "EVAC_PLACE"
					_hud.show_event_banner(Loc.pick("⚓ Di dời %s — Click ô trống bên trái ([R] xoay)!", "⚓ Relocating %s — Click unshot cells on left ([R] rotate)!") % Loc.unit_name(String(uid), true, String(unit["shortName"])), ThemeHelper.COL_AMBER, 2.8)
					_update_hovers()
				else:
					_hud.show_event_banner(Loc.pick("⚠ Tàu này đã bị đánh chìm, không thể di tản!", "⚠ This ship is already sunk and cannot evacuate!"), ThemeHelper.COL_CRIMSON, 2.4)
		return

	if _skill_mode == "EVAC_PLACE":
		var ac := _stage.raycast_board_cell(screen_pos, _stage.allied_board)
		if ac.x >= 0 and ac.y >= 0:
			_execute_skill("EVACUATOR", {
				"unitId": _evac_unit_id,
				"x": ac.x,
				"y": ac.y,
				"orientation": _evac_orientation
			})
		return

	var ec := _stage.raycast_board_cell(screen_pos, _stage.enemy_board)
	if ec.x >= 0 and ec.y >= 0:
		_fire_player_shot(ec.x, ec.y)

func _update_hovers() -> void:
	_stage.enemy_board.clear_hover()
	_stage.allied_board.clear_hover()

	if _skill_mode == "EVAC_PLACE" and _hover_allied_cell.x >= 0:
		var my_board: Dictionary = GameState.boards[_viewer_idx()]
		var unit := BoardEngine.find_unit(my_board, _evac_unit_id)
		if not unit.is_empty():
			var ok := BoardEngine.can_place_unit(my_board, unit, _hover_allied_cell.x, _hover_allied_cell.y, _evac_orientation, _evac_unit_id, true)
			_stage.allied_board.show_ghost_unit(unit, String(my_board["commanderId"]), _hover_allied_cell.x, _hover_allied_cell.y, _evac_orientation, ok)
		return

	if _skill_mode == "FOG_CLEAR" and _hover_allied_cell.x >= 0:
		var my_board: Dictionary = GameState.boards[_viewer_idx()]
		var gw := BoardEngine.get_grid_width(my_board)
		var gh := BoardEngine.get_grid_height(my_board)
		var span_w := mini(4, gw)
		var span_h := mini(4, gh)
		var anchor := _get_fog_anchor_from_cell(my_board, _hover_allied_cell)
		var fog_cells: Array = []
		for fy in range(anchor.y, anchor.y + span_h):
			for fx in range(anchor.x, anchor.x + span_w):
				fog_cells.append({"x": fx, "y": fy})
		_stage.allied_board.show_hover_cells(fog_cells, Color("#74C7EC"))
		return

	if _skill_mode == "EVAC_PICK" and _hover_allied_cell.x >= 0:
		_stage.allied_board.show_hover_cells([{"x": _hover_allied_cell.x, "y": _hover_allied_cell.y}], ThemeHelper.COL_CYAN)
		return

	if _hover_enemy_cell.x >= 0 and _hover_enemy_cell.y >= 0:
		var active_mode := _skill_mode if (_skill_mode == "SONAR" or _skill_mode == "FLARE") else _selected_ammo
		var en_board: Dictionary = GameState.boards[_enemy_idx()]
		var blocked_ice := (active_mode == GameConstants.AMMO_STANDARD or active_mode == GameConstants.AMMO_RICOCHET) and BoardEngine.is_terrain_blocked(en_board, _hover_enemy_cell.x, _hover_enemy_cell.y)
		var col := Color("#00F5D4")
		if blocked_ice:
			col = ThemeHelper.COL_CRIMSON
		elif active_mode == "SONAR":
			col = Color("#FFE66D")
		elif active_mode == "FLARE":
			col = Color("#FACC15")
		elif active_mode == GameConstants.AMMO_CLUSTER:
			col = Color("#FF6B35")
		elif active_mode == GameConstants.AMMO_RICOCHET:
			col = Color("#FFE66D")
		_stage.enemy_board.show_target_reticle(_hover_enemy_cell.x, _hover_enemy_cell.y, active_mode, col)

# --- Skill & Firing Execution ---

func _execute_skill(skill_type: String, params: Dictionary) -> void:
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		_clear_targeting_mode()
		if not NetworkManager.send_message("USE_SKILL", {"skillType": skill_type, "params": params}):
			_hud.show_event_banner(Loc.pick("⚠ Mất kết nối máy chủ — không thể dùng kỹ năng!", "⚠ Disconnected — cannot activate skill!"), ThemeHelper.COL_CRIMSON, 2.8)
			_sync_hud()
			return
		_busy = true
		_online_busy_since_ms = Time.get_ticks_msec()
		_sync_hud()
		return

	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	var res := {}
	if skill_type == "FOG":
		res = CommanderSkills.use_fog_skill(GameState.boards[v_idx], GameState.boards[e_idx], int(params.get("x", 0)), int(params.get("y", 0)))
	elif skill_type == "SONAR":
		res = CommanderSkills.use_sonar_skill(GameState.boards[v_idx], GameState.boards[e_idx], int(params["x"]), int(params["y"]))
	elif skill_type == "FLARE":
		res = CommanderSkills.use_flare_skill(GameState.boards[v_idx], GameState.boards[e_idx], int(params["x"]), int(params["y"]))
	elif skill_type == "EVACUATOR":
		res = CommanderSkills.use_evacuator_skill(GameState.boards[v_idx], String(params["unitId"]), int(params["x"]), int(params["y"]), String(params["orientation"]))

	if not bool(res.get("valid", false)):
		_hud.show_event_banner("⚠ " + String(res.get("reason", "Không thể dùng kỹ năng")), ThemeHelper.COL_CRIMSON, 2.4)
		return

	_clear_targeting_mode()
	_busy = true
	await _effects.play_skill_feedback(skill_type, res, true)
	if _exiting or not is_inside_tree():
		return
	_busy = false
	_sync_view()

func _fire_player_shot(x: int, y: int) -> void:
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		_fire_online_shot(x, y)
		return

	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	var shot_res := AmmoSystem.resolve_fire_shot(GameState.boards[v_idx], GameState.boards[e_idx], _selected_ammo, x, y)
	if not bool(shot_res.get("valid", false)):
		_hud.show_event_banner("⚠ " + String(shot_res.get("reason", "Không thể bắn ô này")), ThemeHelper.COL_CRIMSON, 1.8)
		return

	_record_stats(v_idx, shot_res)
	_busy = true
	await _effects.animate_shot_result(shot_res, true, GameState.boards[e_idx])
	if _exiting or not is_inside_tree():
		return
	_sync_view()

	if bool(shot_res.get("gameOver", false)):
		_finish_match(v_idx)
		return
	if bool(shot_res.get("keepTurn", false)):
		_busy = false
		_reset_turn_timer()
		_sync_hud()
		return

	GameState.current_turn = e_idx
	_reset_turn_timer()
	if GameState.game_mode == GameConstants.MODE_PVE_AI:
		_sync_hud()
		await _run_ai_turn()
	elif GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		_busy = false
		_hud.show_privacy_overlay(Loc.pick("CHUYỂN MÁY CHO NGƯỜI CHƠI %d", "PASS DEVICE TO PLAYER %d") % (e_idx + 1))

func _fire_online_shot(x: int, y: int) -> void:
	var en_board: Dictionary = GameState.boards[_enemy_idx()]
	var my_board: Dictionary = GameState.boards[_viewer_idx()]
	var under_fog := int(my_board.get("fogTurnsRemaining", 0)) > 0

	if not under_fog and (_selected_ammo == GameConstants.AMMO_STANDARD or _selected_ammo == GameConstants.AMMO_RICOCHET):
		if bool(en_board["cells"][y][x].get("isShot", false)):
			_hud.show_event_banner(Loc.pick("⚠ Ô này đã bị bắn trước đó!", "⚠ This cell was already targeted!"), ThemeHelper.COL_CRIMSON, 1.8)
			return
	elif _selected_ammo == GameConstants.AMMO_CLUSTER and int(my_board["ammo"].get("CLUSTER", 0)) <= 0:
		_hud.show_event_banner(Loc.pick("⚠ Đã hết Tên Lửa 3x3!", "⚠ Out of 3x3 Missiles!"), ThemeHelper.COL_CRIMSON, 1.8)
		return

	if not NetworkManager.send_message("FIRE_SHOT", {"ammoType": _selected_ammo, "x": x, "y": y}):
		_hud.show_event_banner(Loc.pick("⚠ Mất kết nối máy chủ — không thể khai hỏa!", "⚠ Disconnected — unable to fire!"), ThemeHelper.COL_CRIMSON, 2.8)
		return

	_busy = true
	_online_busy_since_ms = Time.get_ticks_msec()
	_optimistic_sent_ms = _online_busy_since_ms

	if under_fog or _selected_ammo == GameConstants.AMMO_RICOCHET:
		_optimistic_pending = false
		return

	# Optimistic instant launch: fire sound + shell arc start immediately while packet travels
	_optimistic_pending = true
	AudioManager.play_sfx("cannon")
	var origin_w := _stage.allied_board.global_position + Vector3(0, 1.2, 0)
	var target_w := _stage.enemy_board.cell_to_world(x, y, 0.1)
	var shell_c: Color = GameConstants.AMMO_TYPES.get(_selected_ammo, GameConstants.AMMO_TYPES["STANDARD"])["color"]
	if _selected_ammo == GameConstants.AMMO_CLUSTER:
		_stage.spawn_missile_arc(origin_w, target_w, 0.56, false, false)
	else:
		_stage.spawn_projectile_arc(origin_w, target_w, shell_c, 0.36, false, false)

func _run_ai_turn() -> void:
	if not await _wait_sec(0.65):
		return
	var ai_board: Dictionary = GameState.boards[1]
	var pl_board: Dictionary = GameState.boards[0]

	var skill_dec := TacticalAI.choose_ai_skill_action(ai_board, pl_board)
	if not skill_dec.is_empty():
		var sres := TacticalAI.execute_ai_skill(ai_board, pl_board, skill_dec)
		if bool(sres.get("valid", false)):
			await _effects.play_skill_feedback(String(skill_dec["skillType"]), sres, false)
			if _exiting or not is_inside_tree():
				return
			_sync_view()
			if not await _wait_sec(0.55):
				return

	var shot_dec := TacticalAI.choose_ai_shot(ai_board, pl_board)
	var shot_res := AmmoSystem.resolve_fire_shot(
		ai_board,
		pl_board,
		String(shot_dec["ammoType"]),
		int(shot_dec["x"]),
		int(shot_dec["y"])
	)
	if not bool(shot_res.get("valid", false)):
		GameState.current_turn = 0
		_busy = false
		_sync_view()
		return

	_record_stats(1, shot_res)
	await _effects.animate_shot_result(shot_res, false, pl_board)
	if _exiting or not is_inside_tree():
		return
	_sync_view()

	if bool(shot_res.get("gameOver", false)):
		_finish_match(1)
		return
	if bool(shot_res.get("keepTurn", false)):
		await _run_ai_turn()
	else:
		GameState.current_turn = 0
		_busy = false
		_reset_turn_timer()
		_sync_view()

# --- Stats, Streaks, Chat & Match End ---

func _record_stats(shooter_idx: int, shot_res: Dictionary) -> void:
	GameState.match_stats["turnsPlayed"] = int(GameState.match_stats["turnsPlayed"]) + 1
	var impacts: Array = shot_res.get("impacts", [])
	GameState.match_stats["shotsFired"][shooter_idx] += impacts.size()
	for imp in impacts:
		if bool(imp.get("isHit", false)):
			GameState.match_stats["shotsHit"][shooter_idx] += 1

	var decoys: Array = shot_res.get("revealedDecoys", [])
	var phantom_triggered: bool = not decoys.is_empty()
	if bool(shot_res.get("anyHit", false)) and not phantom_triggered:
		_hit_streaks[shooter_idx] += 1
		_hit_streaks[1 - shooter_idx] = 0
		var max_arr: Array = GameState.match_stats.get("maxStreak", [0, 0])
		if _hit_streaks[shooter_idx] > int(max_arr[shooter_idx]):
			max_arr[shooter_idx] = _hit_streaks[shooter_idx]
			GameState.match_stats["maxStreak"] = max_arr
	else:
		_hit_streaks[shooter_idx] = 0
	_refresh_streak_badges(shooter_idx)

func _refresh_streak_badges(pop_shooter_idx: int = -1) -> void:
	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	_hud.update_streak_badges(_hit_streaks[v_idx], _hit_streaks[e_idx], pop_shooter_idx == v_idx, pop_shooter_idx == e_idx, _stage)

func _on_quick_chat_selected(text: String) -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_chat_sent_ms < QUICK_CHAT_COOLDOWN_MS:
		return
	_last_chat_sent_ms = now_ms
	_hud.show_chat_bubble(text, true)

	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		NetworkManager.send_message("QUICK_CHAT", {"text": text})
	elif GameState.game_mode == GameConstants.MODE_PVE_AI and randf() < 0.55:
		var replies := Loc.quick_chat_lines()
		var reply: String = replies[randi() % replies.size()]
		if await _wait_sec(0.85):
			_hud.show_chat_bubble(reply, false)

func _finish_match(winner_idx: int) -> void:
	_match_ended = true
	_busy = true
	AudioManager.stop_countdown_tick()
	GameState.winner_index = winner_idx

	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	_stage.allied_board.clear_hover()
	_stage.enemy_board.clear_hover()
	_stage.allied_board.set_focus_dimmed(false, true)
	_stage.enemy_board.set_focus_dimmed(false, true)
	_stage.allied_board.sync_from_board(GameState.boards[v_idx], true, false)
	_stage.enemy_board.sync_from_board(GameState.boards[e_idx], true, false)

	var banner_text: String
	var banner_col: Color
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		banner_text = Loc.pick("🏆 NGƯỜI CHƠI %d CHIẾN THẮNG! LẬT MỞ TOÀN BỘ SA BÀN!", "🏆 PLAYER %d WINS! REVEALING ALL FLEETS!") % (winner_idx + 1)
		banner_col = ThemeHelper.COL_AMBER
	elif winner_idx == v_idx:
		banner_text = Loc.pick("🏆 CHIẾN THẮNG! ĐÃ LẬT MỞ TOÀN BỘ HẠM ĐỘI ĐỊCH!", "🏆 VICTORY! ENEMY FLEET REVEALED!")
		banner_col = ThemeHelper.COL_AMBER
	else:
		banner_text = Loc.pick("💀 THẤT BẠI! LẬT MỞ VỊ TRÍ HẠM ĐỘI ĐỊCH...", "💀 DEFEAT! REVEALING ENEMY POSITIONS...")
		banner_col = ThemeHelper.COL_CRIMSON
	_hud.show_event_banner(banner_text, banner_col, 2.8)

	if not await _wait_sec(2.6):
		return
	GameState.go_to_scene(GameConstants.SCENE_RESULT)

# --- Online PvP Network Handlers ---

func _apply_online_boards(payload: Dictionary) -> int:
	var my_idx := GameState.get_my_index()
	GameState.current_turn = int(payload.get("currentTurn", GameState.current_turn))
	GameState.boards[my_idx] = BoardEngine.normalize_board(payload.get("myBoard", {}))
	GameState.boards[1 - my_idx] = BoardEngine.normalize_board(payload.get("enemyBoard", {}))
	return my_idx

func _on_net_disconnected() -> void:
	if _match_ended:
		return
	_online_busy_since_ms = 0
	_optimistic_pending = false
	_busy = false
	_hud.show_event_banner(Loc.pick("⚠ Đã mất kết nối tới máy chủ!", "⚠ Disconnected from server!"), ThemeHelper.COL_CRIMSON, 4.5)
	_sync_hud()

func _on_net_message(msg_type: String, payload: Dictionary) -> void:
	if msg_type == "SHOT_RESULT":
		_online_busy_since_ms = 0
		var my_idx := _apply_online_boards(payload)
		var shooter := int(payload.get("shooterIndex", 0))
		var shot_res: Dictionary = payload.get("shotResult", {})
		var target_board_data: Dictionary = GameState.boards[1 - shooter]

		_record_stats(shooter, shot_res)
		var was_opt := _optimistic_pending and shooter == my_idx
		_optimistic_pending = false
		await _effects.animate_shot_result(shot_res, shooter == my_idx, target_board_data, was_opt, _optimistic_sent_ms)
		if _exiting or not is_inside_tree():
			return
		_sync_view()

		if bool(shot_res.get("gameOver", false)):
			_finish_match(int(payload.get("winnerIndex", shooter)))
			return
		_busy = false
		_reset_turn_timer()
		_sync_hud()

	elif msg_type == "TURN_TIMEOUT":
		_online_busy_since_ms = 0
		var my_idx := _apply_online_boards(payload)
		var timed_out_idx := int(payload.get("timedOutPlayerIndex", -1))
		if timed_out_idx == 0 or timed_out_idx == 1:
			_hit_streaks[timed_out_idx] = 0
			_refresh_streak_badges(-1)
		_clear_targeting_mode()
		_optimistic_pending = false
		_busy = false
		_reset_turn_timer()
		if timed_out_idx != my_idx:
			_hud.show_event_banner(Loc.pick("⏳ ĐỐI PHƯƠNG HẾT GIỜ — ĐẾN LƯỢT BẠN!", "⏳ OPPONENT TIMED OUT — YOUR TURN!"), ThemeHelper.COL_CYAN, 3.2)
		_sync_view()

	elif msg_type == "SKILL_USED":
		_online_busy_since_ms = 0
		var my_idx := _apply_online_boards(payload)
		var by_idx := int(payload.get("byPlayerIndex", 0))
		var sres: Dictionary = payload.get("skillResult", {})
		_clear_targeting_mode()
		_busy = true
		await _effects.play_skill_feedback(String(sres.get("skill", "")), sres, by_idx == my_idx)
		if _exiting or not is_inside_tree():
			return
		_busy = false
		_reset_turn_timer()
		_sync_view()

	elif msg_type == "ACTION_ERROR":
		_online_busy_since_ms = 0
		_busy = false
		_optimistic_pending = false
		_hud.show_event_banner("⚠ " + String(payload.get("message", "Hành động không hợp lệ")), ThemeHelper.COL_CRIMSON, 2.4)
		_sync_hud()

	elif msg_type == "QUICK_CHAT":
		var my_idx := GameState.get_my_index()
		var by_idx := int(payload.get("byPlayerIndex", -1))
		var txt := String(payload.get("text", ""))
		if txt != "" and by_idx != my_idx:
			_hud.show_chat_bubble(txt, false)

	elif msg_type == "OPPONENT_LEFT":
		_online_busy_since_ms = 0
		_optimistic_pending = false
		_busy = false
		_hud.show_event_banner(Loc.pick("⚠ Đối phương đã rời khỏi trận đấu!", "⚠ Opponent left the match!"), ThemeHelper.COL_CRIMSON, 4.5)
