extends Node

var _stage: DioramaStage3D
var _result_card: PanelContainer
var _review_overlay: Control
var _rematch_btn: Button
var _status_lbl: Label
var _reviewing_boards: bool = false
var _dual_board_loaded: bool = false

func _ready() -> void:
	AudioManager.play_bgm("menu")
	_stage = DioramaStage3D.new()
	add_child(_stage)
	_stage.setup_layout(DioramaStage3D.StageLayout.MENU_SHOWCASE)

	var my_idx := GameState.get_my_index()
	var i_won := (GameState.winner_index == my_idx) if GameState.game_mode != GameConstants.MODE_LOCAL_PVP else true
	var win_cmd_id := String(GameState.boards[GameState.winner_index].get("commanderId", GameState.commanders[GameState.winner_index]))

	var display_cmd_id := win_cmd_id
	if not i_won:
		display_cmd_id = String(GameState.boards[my_idx].get("commanderId", GameState.commanders[my_idx]))

	if i_won:
		AudioManager.play_sfx("victory")
		AudioManager.play_commander_voice(win_cmd_id, "win")
	else:
		AudioManager.play_commander_voice(display_cmd_id, "lose")

	_build_ui(i_won, display_cmd_id)

	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		NetworkManager.message_received.connect(_on_net_message)

func _exit_tree() -> void:
	if NetworkManager.message_received.is_connected(_on_net_message):
		NetworkManager.message_received.disconnect(_on_net_message)

func _unhandled_input(event: InputEvent) -> void:
	if _reviewing_boards and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_set_review_mode(false)

func _build_ui(i_won: bool, win_cmd_id: String) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	_result_card = PanelContainer.new()
	var border_col := ThemeHelper.COL_CYAN if i_won else ThemeHelper.COL_CRIMSON
	_result_card.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.94), border_col, 12, 3))
	_result_card.set_anchors_preset(Control.PRESET_CENTER)
	_result_card.offset_left = -280
	_result_card.offset_right = 280
	_result_card.offset_top = -270
	_result_card.offset_bottom = 270
	root.add_child(_result_card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	_result_card.add_child(v)

	# 1. Tiêu đề (có biến thể đặc biệt khi thắng áp đảo / thua trắng)
	var my_idx := GameState.get_my_index()
	var en_idx := 1 - my_idx
	var winner_idx := GameState.winner_index
	var loser_idx := 1 - winner_idx
	var fired: Array = GameState.match_stats.get("shotsFired", [0, 0])
	var hits: Array = GameState.match_stats.get("shotsHit", [0, 0])

	var loser_never_acted := int(fired[loser_idx]) == 0
	var enemy_sunk_real := 0
	for u in GameState.boards[en_idx].get("units", []):
		if not bool(u.get("isDecoy", false)) and bool(u.get("isSunk", false)):
			enemy_sunk_real += 1

	var headline := ""
	var title_col := border_col
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		if loser_never_acted:
			headline = Loc.pick("⚡ NGƯỜI CHƠI %d TOÀN THẮNG!", "⚡ PLAYER %d FLAWLESS VICTORY!") % (winner_idx + 1)
			title_col = ThemeHelper.COL_AMBER
		else:
			headline = Loc.pick("🏆 NGƯỜI CHƠI %d CHIẾN THẮNG!", "🏆 PLAYER %d WINS!") % (winner_idx + 1)
	elif i_won:
		if loser_never_acted:
			headline = Loc.pick("⚡ CHIẾN THẮNG TUYỆT ĐỐI!", "⚡ FLAWLESS VICTORY!")
			title_col = ThemeHelper.COL_AMBER
		else:
			headline = Loc.pick("🏆 CHIẾN THẮNG!", "🏆 VICTORY!")
	else:
		if enemy_sunk_real == 0:
			headline = Loc.pick("💀 THẢM BẠI TOÀN DIỆN!", "💀 TOTAL DEFEAT!")
		else:
			headline = Loc.pick("💥 THẤT BẠI!", "💥 DEFEAT!")

	v.add_child(ThemeHelper.make_title_label(headline, 32, title_col))

	# 2. Avatar & Tên chỉ huy
	var cmd_box := VBoxContainer.new()
	cmd_box.alignment = BoxContainer.ALIGNMENT_CENTER
	cmd_box.add_theme_constant_override("separation", 8)
	v.add_child(cmd_box)

	var disp_cmd := GameConstants.get_commander(win_cmd_id)
	var avatar_box := ThemeHelper.make_avatar_frame(String(disp_cmd["portraitPath"]), ThemeHelper.COL_BRASS, Vector2(128, 128))
	avatar_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cmd_box.add_child(avatar_box)

	cmd_box.add_child(ThemeHelper.make_label(Loc.commander_field(win_cmd_id, "name"), 20, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER))

	# 3. Thống kê trận chiến (dạng gạch đầu dòng)
	var my_f := int(fired[my_idx])
	var my_h := int(hits[my_idx])
	var en_f := int(fired[en_idx])
	var en_h := int(hits[en_idx])
	var my_acc := int(round(float(my_h) / maxf(1.0, float(my_f)) * 100.0))
	var en_acc := int(round(float(en_h) / maxf(1.0, float(en_f)) * 100.0))

	var lbl_side_a := Loc.pick("Người chơi 1", "Player 1") if GameState.game_mode == GameConstants.MODE_LOCAL_PVP else Loc.pick("Hạm đội ta", "Allied Fleet")
	var lbl_side_b := Loc.pick("Người chơi 2", "Player 2") if GameState.game_mode == GameConstants.MODE_LOCAL_PVP else Loc.pick("Hạm đội địch", "Enemy Fleet")

	var stats_panel := PanelContainer.new()
	var sp_sb := StyleBoxFlat.new()
	sp_sb.bg_color = Color(0.06, 0.09, 0.13, 0.78)
	sp_sb.border_color = Color(0.45, 0.55, 0.65, 0.35)
	sp_sb.set_border_width_all(1)
	sp_sb.set_corner_radius_all(4)
	sp_sb.content_margin_left = 18
	sp_sb.content_margin_right = 18
	sp_sb.content_margin_top = 10
	sp_sb.content_margin_bottom = 10
	stats_panel.add_theme_stylebox_override("panel", sp_sb)
	v.add_child(stats_panel)

	var stats_v := VBoxContainer.new()
	stats_v.add_theme_constant_override("separation", 5)
	stats_panel.add_child(stats_v)

	var max_streaks: Array = GameState.match_stats.get("maxStreak", [0, 0])
	var bullet_lines := [
		Loc.pick("• Tổng số lượt: %d", "• Total Turns: %d") % int(GameState.match_stats.get("turnsPlayed", 0)),
		Loc.pick("• %s: %d phát bắn — %d trúng (%d%%)", "• %s: %d shots — %d hits (%d%%)") % [lbl_side_a, my_f, my_h, my_acc],
		Loc.pick("• %s: %d phát bắn — %d trúng (%d%%)", "• %s: %d shots — %d hits (%d%%)") % [lbl_side_b, en_f, en_h, en_acc],
		Loc.pick("• Chuỗi trúng dài nhất: %s %d×  |  %s %d×", "• Best Hit Streak: %s %d×  |  %s %d×") % [lbl_side_a, int(max_streaks[my_idx]), lbl_side_b, int(max_streaks[en_idx])]
	]
	for line in bullet_lines:
		stats_v.add_child(ThemeHelper.make_label(line, 14, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_LEFT))

	_status_lbl = ThemeHelper.make_label("", 13, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_status_lbl.visible = false
	v.add_child(_status_lbl)

	var review_btn := Button.new()
	review_btn.text = Loc.pick("🗺  XEM LẠI THẾ TRẬN 2 BÊN", "🗺  REVIEW FINAL BOARDS")
	review_btn.custom_minimum_size = Vector2(412, 44)
	review_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ThemeHelper.style_button(review_btn, ThemeHelper.COL_AMBER, false)
	review_btn.pressed.connect(func() -> void: _set_review_mode(true))
	v.add_child(review_btn)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(btn_row)

	_rematch_btn = Button.new()
	_rematch_btn.text = Loc.pick("↻  TÁI ĐẤU", "↻  REMATCH")
	_rematch_btn.custom_minimum_size = Vector2(200, 48)
	ThemeHelper.style_button(_rematch_btn, ThemeHelper.COL_CYAN, true)
	_rematch_btn.pressed.connect(_on_rematch)
	btn_row.add_child(_rematch_btn)

	var menu_btn := Button.new()
	menu_btn.text = Loc.pick("⌂  MENU CHÍNH", "⌂  MAIN MENU")
	menu_btn.custom_minimum_size = Vector2(200, 48)
	ThemeHelper.style_button(menu_btn, ThemeHelper.COL_BRASS, false)
	menu_btn.pressed.connect(func() -> void:
		GameState.return_to_menu(false)
	)
	btn_row.add_child(menu_btn)

	# Full-board review overlay (hidden until user clicks "Xem lại thế trận 2 bên")
	_review_overlay = Control.new()
	_review_overlay.visible = false
	_review_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_review_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_review_overlay)

	var top_pill := PanelContainer.new()
	top_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_pill.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.92), ThemeHelper.COL_BRASS, 10, 2))
	top_pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top_pill.offset_left = -330
	top_pill.offset_right = 330
	top_pill.offset_top = 14
	top_pill.offset_bottom = 62
	_review_overlay.add_child(top_pill)

	var top_title := Loc.pick("THẾ TRẬN CUỐI TRẬN — %s (TRÁI)  |  %s (PHẢI)", "FINAL BATTLEFIELD — %s (LEFT)  |  %s (RIGHT)") % [lbl_side_a.to_upper(), lbl_side_b.to_upper()]
	var top_lbl := ThemeHelper.make_label(top_title, 15, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	top_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_pill.add_child(top_lbl)

	var back_bar := PanelContainer.new()
	back_bar.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.94), ThemeHelper.COL_CYAN, 12, 2))
	back_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	back_bar.offset_left = -210
	back_bar.offset_right = 210
	back_bar.offset_top = -82
	back_bar.offset_bottom = -16
	_review_overlay.add_child(back_bar)

	var back_btn := Button.new()
	back_btn.text = Loc.pick("←  QUAY LẠI BẢNG KẾT QUẢ [Esc]", "←  BACK TO RESULTS [Esc]")
	back_btn.custom_minimum_size = Vector2(360, 46)
	ThemeHelper.style_button(back_btn, ThemeHelper.COL_CYAN, true)
	back_btn.pressed.connect(func() -> void: _set_review_mode(false))
	back_bar.add_child(back_btn)

func _set_review_mode(active: bool) -> void:
	_reviewing_boards = active
	if active and not _dual_board_loaded:
		_dual_board_loaded = true
		var my_idx := GameState.get_my_index()
		var en_idx := 1 - my_idx
		_stage.setup_layout(DioramaStage3D.StageLayout.DUAL_BATTLE)
		_stage.allied_board.set_focus_dimmed(false, true)
		_stage.enemy_board.set_focus_dimmed(false, true)
		var p_title := Loc.pick("HẠM ĐỘI P1", "P1 FLEET") if GameState.game_mode == GameConstants.MODE_LOCAL_PVP else Loc.pick("HẠM ĐỘI TA", "ALLIED FLEET")
		var e_title := Loc.pick("VÙNG BIỂN P2", "P2 WATERS") if GameState.game_mode == GameConstants.MODE_LOCAL_PVP else Loc.pick("VÙNG BIỂN ĐỊCH", "ENEMY WATERS")
		_stage.allied_board.configure(false, p_title, true)
		_stage.enemy_board.configure(true, e_title, true)
		if GameState.boards[my_idx] is Dictionary and not GameState.boards[my_idx].is_empty():
			_stage.allied_board.sync_from_board(GameState.boards[my_idx], true, false)
			_stage.allied_board.show_post_match_tactical_highlights(GameState.boards[my_idx])
		if GameState.boards[en_idx] is Dictionary and not GameState.boards[en_idx].is_empty():
			_stage.enemy_board.sync_from_board(GameState.boards[en_idx], true, false)
			_stage.enemy_board.show_post_match_tactical_highlights(GameState.boards[en_idx])

	if _result_card != null:
		_result_card.visible = not active
	if _review_overlay != null:
		_review_overlay.visible = active

func _on_rematch() -> void:
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		if _rematch_btn != null:
			_rematch_btn.disabled = true
		if _status_lbl != null:
			_status_lbl.text = Loc.pick("⏳ Đang gửi yêu cầu tái đấu...", "⏳ Sending rematch request...")
			_status_lbl.visible = true
		NetworkManager.send_message("REQUEST_REMATCH", {})
	else:
		var mode := GameState.game_mode
		GameState.reset_match(mode)
		GameState.go_to_scene(GameConstants.SCENE_MAP_SELECT)

func _on_net_message(msg_type: String, payload: Dictionary) -> void:
	if msg_type == "MATCH_STARTED":
		AudioManager.play_sfx("match_found", 1.0, -3.0)
		var saved_room := GameState.online_room_code
		var saved_idx := int(payload.get("playerIndex", GameState.online_player_index))
		GameState.reset_match(GameConstants.MODE_ONLINE_PVP)
		GameState.online_room_code = saved_room
		GameState.online_player_index = saved_idx
		GameState.online_is_host = (saved_idx == 0)
		GameState.online_is_quick_match = bool(payload.get("isQuickMatch", false))
		GameState.set_selected_map(
			String(payload.get("mapId", GameConstants.DEFAULT_MAP_ID)),
			int(payload.get("mapSeed", randi() & 0x7FFFFFFF))
		)
		GameState.go_to_scene(GameConstants.SCENE_MAP_SELECT)
	elif msg_type == "OPPONENT_LEFT":
		if _rematch_btn != null:
			_rematch_btn.disabled = true
		if _status_lbl != null:
			_status_lbl.text = Loc.pick("⚠ Đối phương đã rời khỏi phòng.", "⚠ Opponent left the room.")
			_status_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)
			_status_lbl.visible = true
