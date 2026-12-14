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

	if i_won:
		AudioManager.play_sfx("victory")
		AudioManager.play_commander_voice(win_cmd_id, "win")
	else:
		var my_cmd_id := String(GameState.boards[my_idx].get("commanderId", GameState.commanders[my_idx]))
		AudioManager.play_commander_voice(my_cmd_id, "lose")

	_build_ui(i_won, win_cmd_id)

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
	card.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.92), border_col, 16, 3))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -310
	card.offset_right = 310
	card.offset_top = -230
	card.offset_bottom = 230
	root.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	var headline := ""
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		headline = "🏆 NGƯỜI CHƠI %d CHIẾN THẮNG!" % (GameState.winner_index + 1)
	elif i_won:
		headline = "🏆 CHIẾN THẮNG VẺ VANG!"
	else:
		headline = "💥 HẠM ĐỘI ĐÃ THẤT THỦ"

	v.add_child(ThemeHelper.make_label(headline, 32, border_col, HORIZONTAL_ALIGNMENT_CENTER))

	var win_cmd := GameConstants.get_commander(win_cmd_id)
	var avatar_box := ThemeHelper.make_avatar_frame(String(win_cmd["portraitPath"]), win_cmd["accentColor"], Vector2(132, 132))
	avatar_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(avatar_box)

	v.add_child(ThemeHelper.make_label("Chỉ huy chiến thắng: %s (%s)" % [win_cmd["name"], win_cmd["title"]], 16, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER))

	var fired: Array = GameState.match_stats.get("shotsFired", [0, 0])
	var hits: Array = GameState.match_stats.get("shotsHit", [0, 0])
	var acc0 := int(round(float(hits[0]) / maxf(1.0, float(fired[0])) * 100.0))
	var acc1 := int(round(float(hits[1]) / maxf(1.0, float(fired[1])) * 100.0))
	var stats_txt := "Tổng lượt bắn: %d\nBên 1: %d phát (%d%% trúng)  •  Bên 2: %d phát (%d%% trúng)" % [
		int(GameState.match_stats.get("turnsPlayed", 0)),
		int(fired[0]), acc0,
		int(fired[1]), acc1
	]
	v.add_child(ThemeHelper.make_label(stats_txt, 14, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER))

	_status_lbl = ThemeHelper.make_label("", 13, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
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
		NetworkManager.send_message("REQUEST_REMATCH", {})
	else:
		var mode := GameState.game_mode
		GameState.reset_match(mode)
		GameState.go_to_scene("res://scenes/commander_scene.tscn")

func _on_net_message(msg_type: String, payload: Dictionary) -> void:
	if msg_type == "MATCH_STARTED":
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
