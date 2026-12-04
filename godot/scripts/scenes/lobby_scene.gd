extends Node

var _stage: DioramaStage3D
var _server_input: LineEdit
var _name_input: LineEdit
var _code_input: LineEdit
var _status_label: Label
var _room_panel: PanelContainer
var _room_code_lbl: Label
var _players_lbl: Label
var _start_btn: Button
var _quick_panel: PanelContainer
var _action_box: VBoxContainer
var _connect_btn: Button

func _ready() -> void:
	_stage = DioramaStage3D.new()
	add_child(_stage)
	_stage.setup_layout(DioramaStage3D.StageLayout.MENU_SHOWCASE)

	_build_ui()

	NetworkManager.connected.connect(_on_connected)
	NetworkManager.disconnected.connect(_on_disconnected)
	NetworkManager.connection_error.connect(_on_connection_error)
	NetworkManager.message_received.connect(_on_message)

	_connect_now()

func _exit_tree() -> void:
	if NetworkManager.connected.is_connected(_on_connected):
		NetworkManager.connected.disconnect(_on_connected)
	if NetworkManager.disconnected.is_connected(_on_disconnected):
		NetworkManager.disconnected.disconnect(_on_disconnected)
	if NetworkManager.connection_error.is_connected(_on_connection_error):
		NetworkManager.connection_error.disconnect(_on_connection_error)
	if NetworkManager.message_received.is_connected(_on_message):
		NetworkManager.message_received.disconnect(_on_message)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.92), ThemeHelper.COL_PURPLE, 14, 2))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -275
	panel.offset_bottom = 275
	root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := ThemeHelper.make_label("🌐 PHÒNG CHỜ ONLINE PvP", 26, ThemeHelper.COL_PURPLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var back_btn := Button.new()
	back_btn.text = "← Menu"
	ThemeHelper.style_button(back_btn, ThemeHelper.COL_BRASS, false)
	back_btn.pressed.connect(func() -> void:
		NetworkManager.disconnect_from_server(false)
		GameState.go_to_scene("res://scenes/menu_scene.tscn")
	)
	header.add_child(back_btn)

	# Server URL row
	var srv_row := HBoxContainer.new()
	srv_row.add_theme_constant_override("separation", 8)
	vbox.add_child(srv_row)
	srv_row.add_child(ThemeHelper.make_label("Server:", 14, ThemeHelper.COL_TEXT_DIM))
	_server_input = LineEdit.new()
	_server_input.text = NetworkManager.server_url
	_server_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srv_row.add_child(_server_input)
	_connect_btn = Button.new()
	_connect_btn.text = "Kết nối"
	ThemeHelper.style_button(_connect_btn, ThemeHelper.COL_CYAN, false)
	_connect_btn.pressed.connect(_connect_now)
	srv_row.add_child(_connect_btn)

	_status_label = ThemeHelper.make_label("Đang kết nối tới máy chủ WebSocket...", 14, ThemeHelper.COL_AMBER)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(_status_label)

	vbox.add_child(HSeparator.new())

	# Player name
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	vbox.add_child(name_row)
	name_row.add_child(ThemeHelper.make_label("Tên Chỉ Huy:", 14, ThemeHelper.COL_TEXT))
	_name_input = LineEdit.new()
	_name_input.text = GameState.player_name
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_name_input)

	# Room actions
	_action_box = VBoxContainer.new()
	_action_box.add_theme_constant_override("separation", 10)
	vbox.add_child(_action_box)

	var top_btns := HBoxContainer.new()
	top_btns.add_theme_constant_override("separation", 10)
	_action_box.add_child(top_btns)

	var create_btn := Button.new()
	create_btn.text = "➕ TẠO PHÒNG MỚI"
	create_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_btn.custom_minimum_size = Vector2(0, 46)
	ThemeHelper.style_button(create_btn, ThemeHelper.COL_CYAN, true)
	create_btn.pressed.connect(func() -> void:
		GameState.player_name = _name_input.text.strip_edges() if _name_input.text.strip_edges() != "" else "Chỉ Huy 1"
		NetworkManager.send_message("CREATE_ROOM", {"playerName": GameState.player_name})
	)
	top_btns.add_child(create_btn)

	var quick_btn := Button.new()
	quick_btn.text = "⚡ GHÉP NHANH"
	quick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick_btn.custom_minimum_size = Vector2(0, 46)
	ThemeHelper.style_button(quick_btn, ThemeHelper.COL_AMBER, false)
	quick_btn.pressed.connect(func() -> void:
		GameState.player_name = _name_input.text.strip_edges() if _name_input.text.strip_edges() != "" else "Chỉ Huy"
		NetworkManager.send_message("QUICK_MATCH", {"playerName": GameState.player_name})
	)
	top_btns.add_child(quick_btn)

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 10)
	_action_box.add_child(join_row)
	_code_input = LineEdit.new()
	_code_input.placeholder_text = "Nhập mã phòng (VD: AB12)..."
	_code_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_row.add_child(_code_input)
	var join_btn := Button.new()
	join_btn.text = "VÀO PHÒNG"
	join_btn.custom_minimum_size = Vector2(140, 42)
	ThemeHelper.style_button(join_btn, ThemeHelper.COL_PURPLE, true)
	join_btn.pressed.connect(func() -> void:
		GameState.player_name = _name_input.text.strip_edges() if _name_input.text.strip_edges() != "" else "Chỉ Huy 2"
		var code := _code_input.text.strip_edges().to_upper()
		if code == "":
			_status_label.text = "Hãy nhập mã phòng 4 ký tự!"
			return
		NetworkManager.send_message("JOIN_ROOM", {"roomCode": code, "playerName": GameState.player_name})
	)
	join_row.add_child(join_btn)

	# Room Waiting Panel (hidden until joined/created)
	_room_panel = PanelContainer.new()
	_room_panel.visible = false
	_room_panel.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.08, 0.14, 0.24, 0.95), ThemeHelper.COL_CYAN, 10, 2))
	vbox.add_child(_room_panel)

	var rvbox := VBoxContainer.new()
	rvbox.add_theme_constant_override("separation", 10)
	_room_panel.add_child(rvbox)

	_room_code_lbl = ThemeHelper.make_label("MÃ PHÒNG: ----", 26, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	rvbox.add_child(_room_code_lbl)

	_players_lbl = ThemeHelper.make_label("Đang chờ đối thủ...", 15, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	rvbox.add_child(_players_lbl)

	_start_btn = Button.new()
	_start_btn.text = "▶  VÀO GAME"
	_start_btn.custom_minimum_size = Vector2(0, 48)
	_start_btn.disabled = true
	ThemeHelper.style_button(_start_btn, ThemeHelper.COL_CYAN, true)
	_start_btn.pressed.connect(func() -> void:
		NetworkManager.send_message("START_MATCH", {})
	)
	rvbox.add_child(_start_btn)

	# Quick Match Searching Panel (no room code needed!)
	_quick_panel = PanelContainer.new()
	_quick_panel.visible = false
	_quick_panel.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.08, 0.14, 0.24, 0.95), ThemeHelper.COL_AMBER, 10, 2))
	vbox.add_child(_quick_panel)

	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 12)
	_quick_panel.add_child(qv)

	qv.add_child(ThemeHelper.make_label("⚡ ĐANG GHÉP TRẬN NGẪU NHIÊN...", 22, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER))
	qv.add_child(ThemeHelper.make_label("Đang tìm đối thủ cùng bấm Ghép Nhanh.\nTrận đấu sẽ tự động bắt đầu ngay khi tìm thấy!", 14, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER))

	var cancel_quick_btn := Button.new()
	cancel_quick_btn.text = "✕  HỦY TÌM TRẬN"
	cancel_quick_btn.custom_minimum_size = Vector2(0, 44)
	ThemeHelper.style_button(cancel_quick_btn, ThemeHelper.COL_CRIMSON, false)
	cancel_quick_btn.pressed.connect(func() -> void:
		NetworkManager.send_message("CANCEL_QUICK_MATCH", {})
	)
	qv.add_child(cancel_quick_btn)

func _connect_now() -> void:
	_status_label.text = "Đang kết nối tới %s..." % _server_input.text.strip_edges()
	_status_label.add_theme_color_override("font_color", ThemeHelper.COL_AMBER)
	NetworkManager.connect_to_server(_server_input.text.strip_edges())

func _on_connected() -> void:
	_status_label.text = "✓ Đã kết nối máy chủ Online PvP! Hãy tạo hoặc vào phòng."
	_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)

func _on_disconnected() -> void:
	_status_label.text = "Đã ngắt kết nối khỏi máy chủ."
	_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)
	_room_panel.visible = false
	_quick_panel.visible = false
	_action_box.visible = true

func _on_connection_error(reason: String) -> void:
	_status_label.text = "⚠ " + reason
	_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)

func _on_message(msg_type: String, payload: Dictionary) -> void:
	if msg_type == "ROOM_CREATED" or msg_type == "ROOM_JOINED":
		GameState.online_room_code = String(payload.get("roomCode", ""))
		GameState.online_player_index = int(payload.get("playerIndex", 0))
		GameState.online_is_host = bool(payload.get("isHost", false))
		_action_box.visible = false
		_room_panel.visible = true
		_room_code_lbl.text = "MÃ PHÒNG: %s" % GameState.online_room_code

	elif msg_type == "ROOM_UPDATED":
		var count := int(payload.get("playersCount", 1))
		var players: Array = payload.get("players", [])
		GameState.online_players = players
		var p1 := String(players[0]["name"]) if players.size() > 0 and players[0] != null else "Trống"
		var p2 := String(players[1]["name"]) if players.size() > 1 and players[1] != null else "Đang chờ..."
		_players_lbl.text = "Người chơi 1 (Chủ phòng): %s\nNgười chơi 2: %s" % [p1, p2]
		if GameState.online_is_host:
			_start_btn.visible = true
			_start_btn.disabled = count < 2
			_start_btn.text = "▶  VÀO GAME" if count >= 2 else "Đang chờ người chơi thứ 2..."
		else:
			_start_btn.visible = true
			_start_btn.disabled = true
			_start_btn.text = "Đang chờ Chủ phòng bấm Bắt đầu..."

	elif msg_type == "ROOM_ERROR":
		_status_label.text = "⚠ " + String(payload.get("message", "Lỗi phòng"))
		_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)

	elif msg_type == "QUICK_MATCH_WAITING":
		_action_box.visible = false
		_room_panel.visible = false
		_quick_panel.visible = true
		_status_label.text = "⚡ Đang tìm đối thủ Ghép Nhanh..."
		_status_label.add_theme_color_override("font_color", ThemeHelper.COL_AMBER)

	elif msg_type == "QUICK_MATCH_CANCELLED":
		_quick_panel.visible = false
		_action_box.visible = true
		_status_label.text = "Đã hủy tìm trận. Chọn chế độ khác hoặc bấm Ghép Nhanh lại!"
		_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)

	elif msg_type == "MATCH_STARTED":
		GameState.online_room_code = String(payload.get("roomCode", GameState.online_room_code))
		GameState.online_player_index = int(payload.get("playerIndex", GameState.online_player_index))
		GameState.go_to_scene("res://scenes/commander_scene.tscn")

	elif msg_type == "OPPONENT_LEFT":
		_status_label.text = "⚠ " + String(payload.get("message", "Đối phương đã rời phòng."))
		_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)
		_room_panel.visible = false
		_quick_panel.visible = false
		_action_box.visible = true
