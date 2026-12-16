extends Node

var _stage: DioramaStage3D
var _rematch_btn: Button
var _status_lbl: Label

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

func _build_ui(i_won: bool, win_cmd_id: String) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var card := PanelContainer.new()
	var border_col := ThemeHelper.COL_CYAN if i_won else ThemeHelper.COL_CRIMSON
	card.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.94), border_col, 12, 3))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -280
	card.offset_right = 280
	card.offset_top = -245
	card.offset_bottom = 245
	root.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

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
			headline = "⚡ NGƯỜI CHƠI %d TOÀN THẮNG!" % (winner_idx + 1)
			title_col = ThemeHelper.COL_AMBER
		else:
			headline = "🏆 NGƯỜI CHƠI %d CHIẾN THẮNG!" % (winner_idx + 1)
	elif i_won:
		if loser_never_acted:
			headline = "⚡ CHIẾN THẮNG TUYỆT ĐỐI!"
			title_col = ThemeHelper.COL_AMBER
		else:
			headline = "🏆 CHIẾN THẮNG!"
	else:
		if enemy_sunk_real == 0:
			headline = "💀 THẢM BẠI TOÀN DIỆN!"
		else:
			headline = "💥 THẤT BẠI!"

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

	cmd_box.add_child(ThemeHelper.make_label(String(disp_cmd["name"]), 20, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER))

	# 3. Thống kê trận chiến (dạng gạch đầu dòng)
	var my_f := int(fired[my_idx])
	var my_h := int(hits[my_idx])
	var en_f := int(fired[en_idx])
	var en_h := int(hits[en_idx])
	var my_acc := int(round(float(my_h) / maxf(1.0, float(my_f)) * 100.0))
	var en_acc := int(round(float(en_h) / maxf(1.0, float(en_f)) * 100.0))

	var lbl_side_a := "Người chơi 1" if GameState.game_mode == GameConstants.MODE_LOCAL_PVP else "Hạm đội ta"
	var lbl_side_b := "Người chơi 2" if GameState.game_mode == GameConstants.MODE_LOCAL_PVP else "Hạm đội địch"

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
		"• Tổng số lượt: %d" % int(GameState.match_stats.get("turnsPlayed", 0)),
		"• %s: %d phát bắn — %d trúng (%d%%)" % [lbl_side_a, my_f, my_h, my_acc],
		"• %s: %d phát bắn — %d trúng (%d%%)" % [lbl_side_b, en_f, en_h, en_acc],
		"• Chuỗi trúng dài nhất: %s %d×  |  %s %d×" % [lbl_side_a, int(max_streaks[my_idx]), lbl_side_b, int(max_streaks[en_idx])]
	]
	for line in bullet_lines:
		stats_v.add_child(ThemeHelper.make_label(line, 14, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_LEFT))

	_status_lbl = ThemeHelper.make_label("", 13, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_status_lbl.visible = false
	v.add_child(_status_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(btn_row)

	_rematch_btn = Button.new()
	_rematch_btn.text = "↻  TÁI ĐẤU"
	_rematch_btn.custom_minimum_size = Vector2(200, 48)
	ThemeHelper.style_button(_rematch_btn, ThemeHelper.COL_CYAN, true)
	_rematch_btn.pressed.connect(_on_rematch)
	btn_row.add_child(_rematch_btn)

	var menu_btn := Button.new()
	menu_btn.text = "⌂  MENU CHÍNH"
	menu_btn.custom_minimum_size = Vector2(200, 48)
	ThemeHelper.style_button(menu_btn, ThemeHelper.COL_BRASS, false)
	menu_btn.pressed.connect(func() -> void:
		NetworkManager.disconnect_from_server(false)
		GameState.go_to_scene("res://scenes/menu_scene.tscn")
	)
	btn_row.add_child(menu_btn)

func _on_rematch() -> void:
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		if _rematch_btn != null:
			_rematch_btn.disabled = true
		if _status_lbl != null:
			_status_lbl.text = "⏳ Đang gửi yêu cầu tái đấu..."
			_status_lbl.visible = true
		NetworkManager.send_message("REQUEST_REMATCH", {})
	else:
		var mode := GameState.game_mode
		GameState.reset_match(mode)
		GameState.go_to_scene("res://scenes/commander_scene.tscn")

func _on_net_message(msg_type: String, payload: Dictionary) -> void:
	if msg_type == "MATCH_STARTED":
		AudioManager.play_sfx("match_found", 1.0, -3.0)
		var saved_room := GameState.online_room_code
		var saved_idx := int(payload.get("playerIndex", GameState.online_player_index))
		GameState.reset_match(GameConstants.MODE_ONLINE_PVP)
		GameState.online_room_code = saved_room
		GameState.online_player_index = saved_idx
		GameState.go_to_scene("res://scenes/commander_scene.tscn")
	elif msg_type == "OPPONENT_LEFT":
		if _rematch_btn != null:
			_rematch_btn.disabled = true
		if _status_lbl != null:
			_status_lbl.text = "⚠ Đối phương đã rời khỏi phòng."
			_status_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)
			_status_lbl.visible = true
