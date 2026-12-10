extends Node

var _stage: DioramaStage3D
var _selected_ammo: String = GameConstants.AMMO_STANDARD
var _skill_mode: String = "" # "", "SONAR", "EVAC_PICK", "EVAC_PLACE"
var _evac_unit_id: String = ""
var _evac_orientation: String = "H"
var _busy: bool = false
var _hover_enemy_cell: Vector2i = Vector2i(-1, -1)
var _hover_allied_cell: Vector2i = Vector2i(-1, -1)

# UI refs
var _turn_lbl: Label
var _log_lbl: Label
var _allied_hp_lbl: Label
var _enemy_hp_lbl: Label
var _allied_name_lbl: Label
var _enemy_name_lbl: Label
var _allied_portrait: TextureRect
var _enemy_portrait: TextureRect
var _fog_banner: Label

var _ammo_btns: Dictionary = {}
var _skill_btn: Button
var _privacy_overlay: PanelContainer
var _privacy_lbl: Label

func _ready() -> void:
	AudioManager.play_bgm("battle")
	_stage = DioramaStage3D.new()
	add_child(_stage)
	_stage.setup_layout(DioramaStage3D.StageLayout.DUAL_BATTLE)

	_build_ui()
	_sync_view()

	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		NetworkManager.message_received.connect(_on_net_message)

func _exit_tree() -> void:
	if NetworkManager.message_received.is_connected(_on_net_message):
		NetworkManager.message_received.disconnect(_on_net_message)

func _viewer_idx() -> int:
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		return GameState.current_turn
	return GameState.get_my_index()

func _enemy_idx() -> int:
	return 1 - _viewer_idx()

func _is_my_turn() -> bool:
	if _busy or _privacy_overlay.visible:
		return false
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		return true
	return GameState.current_turn == GameState.get_my_index()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	# TOP HUD BAR
	var top_bar := PanelContainer.new()
	top_bar.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.90), ThemeHelper.COL_BRASS, 10, 2))
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 14
	top_bar.offset_right = -14
	top_bar.offset_top = 10
	top_bar.offset_bottom = 86
	root.add_child(top_bar)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 14)
	top_bar.add_child(th)

	# Allied Info (Left)
	var allied_frame := ThemeHelper.make_avatar_frame("", ThemeHelper.COL_CYAN, Vector2(60, 60))
	_allied_portrait = allied_frame.get_node("PortraitTex") as TextureRect
	th.add_child(allied_frame)

	var av := VBoxContainer.new()
	th.add_child(av)
	_allied_name_lbl = ThemeHelper.make_label("HẠM ĐỘI TA", 15, ThemeHelper.COL_CYAN)
	av.add_child(_allied_name_lbl)
	_allied_hp_lbl = ThemeHelper.make_label("Còn lại: 22/22 ô", 14, ThemeHelper.COL_TEXT)
	av.add_child(_allied_hp_lbl)

	# Center Turn & Combat Log
	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(cv)
	_turn_lbl = ThemeHelper.make_label("LƯỢT CỦA BẠN", 20, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	cv.add_child(_turn_lbl)
	_log_lbl = ThemeHelper.make_label("Chọn tọa độ trên vùng biển địch để khai hỏa!", 13, ThemeHelper.COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	cv.add_child(_log_lbl)

	# Enemy Info (Right)
	var ev := VBoxContainer.new()
	th.add_child(ev)
	_enemy_name_lbl = ThemeHelper.make_label("HẠM ĐỘI ĐỊCH", 15, ThemeHelper.COL_CRIMSON, HORIZONTAL_ALIGNMENT_RIGHT)
	ev.add_child(_enemy_name_lbl)
	_enemy_hp_lbl = ThemeHelper.make_label("Còn lại: 22/22 ô", 14, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	ev.add_child(_enemy_hp_lbl)

	var enemy_frame := ThemeHelper.make_avatar_frame("", ThemeHelper.COL_CRIMSON, Vector2(60, 60))
	_enemy_portrait = enemy_frame.get_node("PortraitTex") as TextureRect
	th.add_child(enemy_frame)

	var menu_btn := Button.new()
	menu_btn.text = "✕"
	menu_btn.custom_minimum_size = Vector2(38, 38)
	ThemeHelper.style_button(menu_btn, ThemeHelper.COL_CRIMSON, false)
	menu_btn.pressed.connect(func() -> void:
		NetworkManager.disconnect_from_server(false)
		GameState.go_to_scene("res://scenes/menu_scene.tscn")
	)
	th.add_child(menu_btn)

	# Fog warning pill
	_fog_banner = ThemeHelper.make_label("", 15, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_fog_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_fog_banner.offset_left = -240
	_fog_banner.offset_right = 240
	_fog_banner.offset_top = 92
	_fog_banner.offset_bottom = 118
	root.add_child(_fog_banner)

	# BOTTOM TACTICAL ARSENAL & SKILL BAR
	var bot_bar := PanelContainer.new()
	bot_bar.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.92), ThemeHelper.COL_BRASS, 12, 2))
	bot_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bot_bar.offset_left = -490
	bot_bar.offset_right = 490
	bot_bar.offset_top = -82
	bot_bar.offset_bottom = -12
	root.add_child(bot_bar)

	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 12)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_bar.add_child(bh)

	var ammo_icons := {
		GameConstants.AMMO_STANDARD: 0,
		GameConstants.AMMO_CLUSTER: 1,
		GameConstants.AMMO_RICOCHET: 2
	}
	for ammo_id in [GameConstants.AMMO_STANDARD, GameConstants.AMMO_CLUSTER, GameConstants.AMMO_RICOCHET]:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(205, 50)
		btn.add_theme_font_size_override("font_size", 14)
		btn.expand_icon = true
		btn.icon = ThemeHelper.get_arsenal_icon(int(ammo_icons[ammo_id]))
		btn.pressed.connect(func() -> void:
			_skill_mode = ""
			_selected_ammo = ammo_id
			_sync_hud()
		)
		bh.add_child(btn)
		_ammo_btns[ammo_id] = btn

	bh.add_child(VSeparator.new())

	_skill_btn = Button.new()
	_skill_btn.custom_minimum_size = Vector2(265, 50)
	_skill_btn.add_theme_font_size_override("font_size", 14)
	_skill_btn.expand_icon = true
	_skill_btn.icon = ThemeHelper.get_arsenal_icon(3)
	_skill_btn.pressed.connect(_on_skill_button_pressed)
	bh.add_child(_skill_btn)

	# Local PvP Pass-Device Privacy Overlay
	_privacy_overlay = PanelContainer.new()
	_privacy_overlay.visible = false
	_privacy_overlay.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.03, 0.06, 0.11, 0.98), ThemeHelper.COL_AMBER, 16, 3))
	_privacy_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_privacy_overlay)

	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 20)
	_privacy_overlay.add_child(pv)

	_privacy_lbl = ThemeHelper.make_label("CHUYỂN MÁY CHO NGƯỜI CHƠI 2", 30, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	pv.add_child(_privacy_lbl)

	var p_btn := Button.new()
	p_btn.text = "▶  TÔI ĐÃ SẴN SÀNG"
	p_btn.custom_minimum_size = Vector2(280, 56)
	p_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ThemeHelper.style_button(p_btn, ThemeHelper.COL_CYAN, true)
	p_btn.pressed.connect(func() -> void:
		_privacy_overlay.visible = false
		_sync_view()
	)
	pv.add_child(p_btn)

func _sync_view() -> void:
	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	var my_board: Dictionary = GameState.boards[v_idx]
	var en_board: Dictionary = GameState.boards[e_idx]
	var under_fog := int(my_board.get("fogTurnsRemaining", 0)) > 0

	var p_title := "HẠM ĐỘI P%d" % (v_idx + 1) if GameState.game_mode == GameConstants.MODE_LOCAL_PVP else "HẠM ĐỘI TA"
	var e_title := "VÙNG BIỂN P%d" % (e_idx + 1) if GameState.game_mode == GameConstants.MODE_LOCAL_PVP else "VÙNG BIỂN ĐỊCH"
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

	var my_cmd := GameConstants.get_commander(String(my_board.get("commanderId", "SPLITTER")))
	var en_cmd := GameConstants.get_commander(String(en_board.get("commanderId", "SONAR")))

	_allied_portrait.texture = ThemeHelper.load_texture_safe(String(my_cmd["portraitPath"]))
	_enemy_portrait.texture = ThemeHelper.load_texture_safe(String(en_cmd["portraitPath"]))

	_allied_name_lbl.text = String(my_cmd["name"])
	_allied_name_lbl.add_theme_color_override("font_color", my_cmd["accentColor"])
	_enemy_name_lbl.text = String(en_cmd["name"])

	var my_hp := BoardEngine.get_remaining_real_cells(my_board)
	var en_hp := BoardEngine.get_remaining_real_cells(en_board)
	_allied_hp_lbl.text = "Còn lại: %d / 22 ô" % my_hp
	_enemy_hp_lbl.text = "Còn lại: %d / 22 ô" % en_hp

	var fog_left := int(my_board.get("fogTurnsRemaining", 0))
	_fog_banner.text = "☁ SƯƠNG MÙ BẮC CỰC CHE PHỦ RADAR (%d LƯỢT)" % fog_left if fog_left > 0 else ""

	var my_turn := _is_my_turn()
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		_turn_lbl.text = "⚔ LƯỢT NGƯỜI CHƠI %d (%s)" % [v_idx + 1, my_cmd["name"]]
		_turn_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)
	elif my_turn:
		_turn_lbl.text = "⚔ LƯỢT CỦA BẠN — CHỌN MỤC TIÊU"
		_turn_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)
	else:
		_turn_lbl.text = "⏳ LƯỢT ĐỐI THỦ ĐANG HÀNH ĐỘNG..."
		_turn_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)

	# Auto-fallback to STANDARD if current special ammo is 0
	if _selected_ammo != GameConstants.AMMO_STANDARD and int(my_board["ammo"].get(_selected_ammo, 0)) <= 0:
		_selected_ammo = GameConstants.AMMO_STANDARD

	for ammo_id in _ammo_btns.keys():
		var btn: Button = _ammo_btns[ammo_id]
		var info: Dictionary = GameConstants.AMMO_TYPES[ammo_id]
		var charges: int = int(my_board["ammo"].get(ammo_id, 0))
		var count_txt := "∞" if ammo_id == GameConstants.AMMO_STANDARD else str(charges)
		btn.text = "%s [%s]" % [info["shortName"], count_txt]
		btn.disabled = (not my_turn) or (ammo_id != GameConstants.AMMO_STANDARD and charges <= 0)
		var active: bool = (_skill_mode == "" and _selected_ammo == String(ammo_id))
		ThemeHelper.style_button(btn, info["color"], active)

	# Commander active skill button
	var cid := String(my_board.get("commanderId", ""))
	var is_battle_skill := cid == "EVACUATOR" or cid == "SONAR" or cid == "FOG"
	var used := bool(my_board.get("skillUsed", false))
	if is_battle_skill:
		_skill_btn.disabled = (not my_turn) or used
		if used:
			_skill_btn.text = "✓ %s (ĐÃ DÙNG)" % my_cmd["skillName"]
		elif _skill_mode != "":
			_skill_btn.text = "✕ HỦY %s" % my_cmd["skillName"]
		else:
			_skill_btn.text = "★ %s" % my_cmd["skillName"]
		ThemeHelper.style_button(_skill_btn, my_cmd["accentColor"], _skill_mode != "")
	else:
		_skill_btn.disabled = true
		_skill_btn.text = "★ %s (Dàn trận)" % my_cmd["skillName"]
		ThemeHelper.style_button(_skill_btn, ThemeHelper.COL_TEXT_DIM, false)

func _on_skill_button_pressed() -> void:
	if not _is_my_turn():
		return
	var my_board: Dictionary = GameState.boards[_viewer_idx()]
	var cid := String(my_board.get("commanderId", ""))
	if bool(my_board.get("skillUsed", false)):
		return

	if _skill_mode != "":
		_skill_mode = ""
		_evac_unit_id = ""
		_stage.allied_board.clear_hover()
		_stage.enemy_board.clear_hover()
		_log_lbl.text = "Đã hủy chế độ kỹ năng."
		_sync_hud()
		return

	if cid == "FOG":
		_execute_skill("FOG", {})
	elif cid == "SONAR":
		_skill_mode = "SONAR"
		_log_lbl.text = "📡 ĐẠN DÒ TÌM: Click vào vùng biển địch để quét khu vực 3x3!"
		_sync_hud()
	elif cid == "EVACUATOR":
		_skill_mode = "EVAC_PICK"
		_evac_unit_id = ""
		_log_lbl.text = "⚓ DI TẢN: Click vào 1 tàu CHƯA BỊ TRÚNG ĐẠN trên bảng bên trái!"
		_sync_hud()

func _unhandled_input(event: InputEvent) -> void:
	if not _is_my_turn():
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R and _skill_mode == "EVAC_PLACE":
			_evac_orientation = "V" if _evac_orientation == "H" else "H"
			_update_hovers()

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

		if event.button_index != MOUSE_BUTTON_LEFT:
			return

		if _skill_mode == "SONAR":
			var ec := _stage.raycast_board_cell(event.position, _stage.enemy_board)
			if ec.x >= 0 and ec.y >= 0:
				_execute_skill("SONAR", {"x": ec.x, "y": ec.y})
			return

		if _skill_mode == "EVAC_PICK":
			var ac := _stage.raycast_board_cell(event.position, _stage.allied_board)
			if ac.x >= 0 and ac.y >= 0:
				var my_board: Dictionary = GameState.boards[_viewer_idx()]
				var uid = my_board["cells"][ac.y][ac.x].get("unitId", null)
				if uid != null and String(uid) != "":
					var unit := BoardEngine.find_unit(my_board, String(uid))
					if not unit.is_empty() and unit["hitCells"].is_empty() and not bool(unit.get("isSunk", false)):
						_evac_unit_id = String(uid)
						_evac_orientation = String(unit.get("orientation", "H"))
						_skill_mode = "EVAC_PLACE"
						_log_lbl.text = "⚓ Đang di dời %s — Click ô mới bên trái ([R] để xoay)!" % unit["shortName"]
						_update_hovers()
					else:
						_log_lbl.text = "⚠ Tàu này đã bị trúng đạn, không thể di tản!"
			return

		if _skill_mode == "EVAC_PLACE":
			var ac := _stage.raycast_board_cell(event.position, _stage.allied_board)
			if ac.x >= 0 and ac.y >= 0:
				_execute_skill("EVACUATOR", {
					"unitId": _evac_unit_id,
					"x": ac.x,
					"y": ac.y,
					"orientation": _evac_orientation
				})
			return

		# Standard / Cluster / Ricochet firing on Enemy Board
		var ec := _stage.raycast_board_cell(event.position, _stage.enemy_board)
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

	if _skill_mode == "EVAC_PICK" and _hover_allied_cell.x >= 0:
		_stage.allied_board.show_hover_cells([{"x": _hover_allied_cell.x, "y": _hover_allied_cell.y}], ThemeHelper.COL_CYAN)
		return

	if _hover_enemy_cell.x >= 0 and _hover_enemy_cell.y >= 0:
		if _skill_mode == "SONAR" or _selected_ammo == GameConstants.AMMO_CLUSTER:
			var area: Array = []
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					area.append({"x": _hover_enemy_cell.x + dx, "y": _hover_enemy_cell.y + dy})
			var col := Color("#FFE66D") if _skill_mode == "SONAR" else Color("#FF6B35")
			_stage.enemy_board.show_hover_cells(area, col)
		else:
			var col := Color("#FFE66D") if _selected_ammo == GameConstants.AMMO_RICOCHET else Color("#00F5D4")
			_stage.enemy_board.show_hover_cells([{"x": _hover_enemy_cell.x, "y": _hover_enemy_cell.y}], col)

func _execute_skill(skill_type: String, params: Dictionary) -> void:
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		_busy = true
		NetworkManager.send_message("USE_SKILL", {"skillType": skill_type, "params": params})
		return

	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	var res := {}
	if skill_type == "FOG":
		res = CommanderSkills.use_fog_skill(GameState.boards[v_idx], GameState.boards[e_idx])
	elif skill_type == "SONAR":
		res = CommanderSkills.use_sonar_skill(GameState.boards[v_idx], GameState.boards[e_idx], int(params["x"]), int(params["y"]))
	elif skill_type == "EVACUATOR":
		res = CommanderSkills.use_evacuator_skill(GameState.boards[v_idx], String(params["unitId"]), int(params["x"]), int(params["y"]), String(params["orientation"]))

	if not bool(res.get("valid", false)):
		_log_lbl.text = "⚠ " + String(res.get("reason", "Không thể dùng kỹ năng"))
		return

	_skill_mode = ""
	_evac_unit_id = ""
	_busy = true
	await _play_skill_feedback(skill_type, res, true)
	_busy = false
	_sync_view()

func _play_skill_feedback(skill_type: String, res: Dictionary, by_me: bool) -> void:
	if skill_type == "FOG":
		AudioManager.play_sfx("smoke")
		_log_lbl.text = "☁ SƯƠNG MÙ KÍCH HOẠT! Che phủ tầm nhìn đối phương 2 lượt!" if by_me else "☁ ĐỊCH TUNG SƯƠNG MÙ! Radar của bạn bị che 2 lượt!"
	elif skill_type == "SONAR":
		AudioManager.play_sfx("cannon", 1.55, -7.0)
		var cx := int(res.get("centerX", 4))
		var cy := int(res.get("centerY", 4))
		var from_board := _stage.allied_board if by_me else _stage.enemy_board
		var target_board := _stage.enemy_board if by_me else _stage.allied_board
		var scanned: Array = res.get("scannedCells", [])
		_log_lbl.text = "✈ PHI CƠ TRINH SÁT AWACS đang bay quét khu vực %s..." % GameConstants.coord_label(cx, cy) if by_me else "✈ Phi cơ trinh sát địch đang bay quét vùng biển của bạn!"
		_stage.play_awacs_sonar_flyby(from_board, target_board, cx, cy, scanned)
		await get_tree().create_timer(0.95).timeout
		AudioManager.play_sfx("splash", 1.85, -6.0)
		await get_tree().create_timer(0.55).timeout
		var detected: Array = res.get("detectedCells", [])
		var found: int = detected.size()
		_log_lbl.text = "📡 SONAR QUÉT %s: Phát hiện %d ô mục tiêu!" % [GameConstants.coord_label(cx, cy), found] if by_me else "📡 Địch vừa quét Sonar vùng biển của bạn!"
	elif skill_type == "EVACUATOR":
		AudioManager.play_sfx("splash", 1.2)
		_log_lbl.text = "⚓ ĐÃ DI TẢN THÀNH CÔNG sang tọa độ an toàn!" if by_me else "⚓ Đối phương vừa kích hoạt Di Tản hạm đội!"

func _fire_player_shot(x: int, y: int) -> void:
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		_busy = true
		NetworkManager.send_message("FIRE_SHOT", {"ammoType": _selected_ammo, "x": x, "y": y})
		return

	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	var shot_res := AmmoSystem.resolve_fire_shot(GameState.boards[v_idx], GameState.boards[e_idx], _selected_ammo, x, y)
	if not bool(shot_res.get("valid", false)):
		_log_lbl.text = "⚠ " + String(shot_res.get("reason", "Không thể bắn ô này"))
		return

	_record_stats(v_idx, shot_res)
	_busy = true
	await _animate_shot_result(shot_res, true)
	_sync_view()

	if bool(shot_res.get("gameOver", false)):
		_finish_match(v_idx)
		return

	if bool(shot_res.get("keepTurn", false)):
		_busy = false
		_log_lbl.text = "🔥 BẮN TRÚNG! Bạn được thưởng thêm lượt bắn!"
		_sync_hud()
		return

	# Switch turn
	GameState.current_turn = e_idx
	if GameState.game_mode == GameConstants.MODE_PVE_AI:
		_sync_hud()
		await _run_ai_turn()
	elif GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		_busy = false
		_privacy_lbl.text = "CHUYỂN MÁY CHO NGƯỜI CHƠI %d" % (e_idx + 1)
		_privacy_overlay.visible = true

func _run_ai_turn() -> void:
	await get_tree().create_timer(0.65).timeout
	var ai_board: Dictionary = GameState.boards[1]
	var pl_board: Dictionary = GameState.boards[0]

	var skill_dec := TacticalAI.choose_ai_skill_action(ai_board, pl_board)
	if not skill_dec.is_empty():
		var sres := TacticalAI.execute_ai_skill(ai_board, pl_board, skill_dec)
		if bool(sres.get("valid", false)):
			await _play_skill_feedback(String(skill_dec["skillType"]), sres, false)
			_sync_view()
			await get_tree().create_timer(0.55).timeout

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
	await _animate_shot_result(shot_res, false)
	_sync_view()

	if bool(shot_res.get("gameOver", false)):
		_finish_match(1)
		return

	if bool(shot_res.get("keepTurn", false)):
		_log_lbl.text = "💥 AI BẮN TRÚNG! Địch được bắn tiếp..."
		await _run_ai_turn()
	else:
		GameState.current_turn = 0
		_busy = false
		_log_lbl.text = "Địch bắn trượt! Đến lượt bạn phản công."
		_sync_view()

func _animate_shot_result(shot_res: Dictionary, fired_by_viewer: bool) -> void:
	AudioManager.play_sfx("cannon")
	var from_board := _stage.allied_board if fired_by_viewer else _stage.enemy_board
	var to_board := _stage.enemy_board if fired_by_viewer else _stage.allied_board
	var origin_world := from_board.global_position + Vector3(0, 1.2, 0)

	var ammo_type := String(shot_res.get("ammoType", GameConstants.AMMO_STANDARD))
	var shell_col: Color = GameConstants.AMMO_TYPES.get(ammo_type, GameConstants.AMMO_TYPES["STANDARD"])["color"]
	var impacts: Array = shot_res.get("impacts", [])

	var prev_world := origin_world
	for i in range(impacts.size()):
		var imp: Dictionary = impacts[i]
		var target_world := to_board.cell_to_world(int(imp["x"]), int(imp["y"]), 0.1)
		var is_hit := bool(imp.get("isHit", false))
		var launch_from := prev_world if (ammo_type == GameConstants.AMMO_RICOCHET and i > 0) else origin_world
		var dur := 0.28 if (ammo_type == GameConstants.AMMO_RICOCHET and i > 0) else 0.36
		_stage.spawn_projectile_arc(launch_from, target_world, shell_col, dur, is_hit)
		prev_world = target_world
		if ammo_type == GameConstants.AMMO_RICOCHET:
			await get_tree().create_timer(0.24).timeout
		elif ammo_type == GameConstants.AMMO_CLUSTER and i < impacts.size() - 1:
			await get_tree().create_timer(0.05).timeout

	await get_tree().create_timer(0.42).timeout

	var sunk_units: Array = shot_res.get("sunkUnits", [])
	var decoys: Array = shot_res.get("revealedDecoys", [])

	# Ship hit recoil feedback on visible ships
	for imp in impacts:
		if bool(imp.get("isHit", false)) and imp.get("unitId", null) != null:
			to_board.play_unit_hit_recoil(String(imp["unitId"]))

	if not sunk_units.is_empty():
		AudioManager.play_sfx("sunk")
		_stage.add_camera_shake(0.55)
		_log_lbl.text = "💀 ĐÃ ĐÁNH CHÌM: %s!" % String(sunk_units[0].get("name", "Tàu địch"))
		var target_board_idx := _enemy_idx() if fired_by_viewer else _viewer_idx()
		var target_board_data: Dictionary = GameState.boards[target_board_idx]
		var target_cmd_id := String(target_board_data.get("commanderId", "SPLITTER"))
		# Reveal sunken ship (on enemy board too!), trigger chained explosions & sinking tilt animation
		for su in sunk_units:
			var su_id := String(su.get("id", ""))
			var full_unit := BoardEngine.find_unit(target_board_data, su_id)
			if full_unit.is_empty():
				full_unit = su
			if su_id != "":
				to_board.play_unit_sink_animation(su_id, full_unit, target_cmd_id)
			for pt in su.get("cells", []):
				var wpos := to_board.cell_to_world(int(pt["x"]), int(pt["y"]), 0.15)
				_stage.spawn_impact_burst(wpos, true)
		await get_tree().create_timer(0.98).timeout
	elif not decoys.is_empty():
		AudioManager.play_sfx("smoke")
		_log_lbl.text = "👻 PHÁT HIỆN THUYỀN MA MỒI NHỬ!"
	elif bool(shot_res.get("anyHit", false)):
		AudioManager.play_sfx("cannon", 0.8)
	else:
		AudioManager.play_sfx("splash")

func _record_stats(shooter_idx: int, shot_res: Dictionary) -> void:
	GameState.match_stats["turnsPlayed"] = int(GameState.match_stats["turnsPlayed"]) + 1
	var impacts: Array = shot_res.get("impacts", [])
	GameState.match_stats["shotsFired"][shooter_idx] += impacts.size()
	for imp in impacts:
		if bool(imp.get("isHit", false)):
			GameState.match_stats["shotsHit"][shooter_idx] += 1

func _finish_match(winner_idx: int) -> void:
	GameState.winner_index = winner_idx
	await get_tree().create_timer(0.75).timeout
	GameState.go_to_scene("res://scenes/result_scene.tscn")

func _on_net_message(msg_type: String, payload: Dictionary) -> void:
	if msg_type == "SHOT_RESULT":
		var my_idx := GameState.get_my_index()
		var shooter := int(payload.get("shooterIndex", 0))
		var shot_res: Dictionary = payload.get("shotResult", {})
		GameState.current_turn = int(payload.get("currentTurn", 0))
		GameState.boards[my_idx] = BoardEngine.normalize_board(payload.get("myBoard", {}))
		GameState.boards[1 - my_idx] = BoardEngine.normalize_board(payload.get("enemyBoard", {}))

		_record_stats(shooter, shot_res)
		await _animate_shot_result(shot_res, shooter == my_idx)
		_sync_view()

		if bool(shot_res.get("gameOver", false)):
			_finish_match(int(payload.get("winnerIndex", shooter)))
			return
		_busy = false
		_sync_hud()

	elif msg_type == "SKILL_USED":
		var my_idx := GameState.get_my_index()
		var by_idx := int(payload.get("byPlayerIndex", 0))
		var sres: Dictionary = payload.get("skillResult", {})
		GameState.current_turn = int(payload.get("currentTurn", 0))
		GameState.boards[my_idx] = BoardEngine.normalize_board(payload.get("myBoard", {}))
		GameState.boards[1 - my_idx] = BoardEngine.normalize_board(payload.get("enemyBoard", {}))
		_skill_mode = ""
		_evac_unit_id = ""
		_busy = true
		await _play_skill_feedback(String(sres.get("skill", "")), sres, by_idx == my_idx)
		_busy = false
		_sync_view()

	elif msg_type == "ACTION_ERROR":
		_busy = false
		_log_lbl.text = "⚠ " + String(payload.get("message", "Hành động không hợp lệ"))
		_sync_hud()

	elif msg_type == "OPPONENT_LEFT":
		_busy = false
		_log_lbl.text = "⚠ Đối phương đã rời khỏi trận đấu!"
