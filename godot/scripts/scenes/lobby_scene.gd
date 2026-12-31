extends Node

var _stage: DioramaStage3D
var _server_input: LineEdit
var _name_input: LineEdit
var _room_name_input: LineEdit
var _room_pass_input: LineEdit
var _code_input: LineEdit
var _status_label: Label

var _main_columns: HBoxContainer
var _rooms_list_box: VBoxContainer
var _room_panel: PanelContainer
var _room_title_lbl: Label
var _room_code_lbl: Label
var _copy_invite_btn: Button
var _room_versus: VersusBannerWidget
var _start_btn: Button
var _quick_panel: PanelContainer
var _quick_title_lbl: Label
var _quick_sub_lbl: Label
var _quick_versus: VersusBannerWidget
var _cancel_quick_btn: Button
var _pass_modal: PanelContainer
var _pass_modal_lbl: Label
var _pass_modal_input: LineEdit
var _pass_modal_room_code: String = ""

var _pending_msg_type: String = ""
var _pending_payload: Dictionary = {}
var _list_refresh_timer: float = 0.0
var _last_room_players_count: int = 0
var _transitioning_match: bool = false
var _last_join_room_code: String = ""

func _process(delta: float) -> void:
	if _main_columns != null and _main_columns.visible and NetworkManager.is_connected_to_server():
		_list_refresh_timer += delta
		if _list_refresh_timer >= 3.5:
			_list_refresh_timer = 0.0
			NetworkManager.send_message("LIST_ROOMS", {})
	else:
		_list_refresh_timer = 0.0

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

	if GameState.pending_invite_room_code != "":
		var invite_code := GameState.pending_invite_room_code
		GameState.pending_invite_room_code = ""
		_code_input.text = invite_code
		_last_join_room_code = invite_code
		GameState.player_name = _get_player_name("Chỉ Huy 2")
		_status_label.text = Loc.pick("🌐 Đang tự động vào phòng %s từ link mời...", "🌐 Joining room %s from invite link...") % invite_code
		_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)
		_send_or_queue("JOIN_ROOM", {
			"roomCode": invite_code,
			"playerName": GameState.player_name,
			"password": ""
		})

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
	panel.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.94), ThemeHelper.COL_PURPLE, 14, 2))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -470
	panel.offset_right = 470
	panel.offset_top = -310
	panel.offset_bottom = 310
	root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)
	var title := ThemeHelper.make_label(Loc.pick("🌐 PHÒNG CHỜ ONLINE PvP", "🌐 ONLINE PvP LOBBY"), 24, ThemeHelper.COL_PURPLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var name_lbl := ThemeHelper.make_label(Loc.pick("Tên Chỉ Huy:", "Commander:"), 13, ThemeHelper.COL_TEXT_DIM)
	header.add_child(name_lbl)
	_name_input = LineEdit.new()
	_name_input.text = GameState.player_name if not (Loc.is_en() and GameState.player_name == "Chỉ Huy") else "Commander"
	_name_input.custom_minimum_size = Vector2(165, 34)
	header.add_child(_name_input)

	var back_btn := Button.new()
	back_btn.text = "← Menu"
	ThemeHelper.style_button(back_btn, ThemeHelper.COL_BRASS, false)
	back_btn.pressed.connect(func() -> void:
		GameState.return_to_menu(false)
	)
	header.add_child(back_btn)

	# Server bar (visible on local/desktop builds only; hidden on deployed Web builds)
	var srv_row := HBoxContainer.new()
	srv_row.add_theme_constant_override("separation", 8)
	srv_row.visible = not OS.has_feature("web")
	vbox.add_child(srv_row)
	srv_row.add_child(ThemeHelper.make_label("Server:", 13, ThemeHelper.COL_TEXT_DIM))
	_server_input = LineEdit.new()
	_server_input.text = NetworkManager.server_url
	_server_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srv_row.add_child(_server_input)
	var connect_btn := Button.new()
	connect_btn.text = Loc.pick("Kết nối", "Connect")
	ThemeHelper.style_button(connect_btn, ThemeHelper.COL_CYAN, false)
	connect_btn.pressed.connect(_connect_now)
	srv_row.add_child(connect_btn)

	_status_label = ThemeHelper.make_label(Loc.pick("Đang kết nối tới máy chủ WebSocket...", "Connecting to WebSocket server..."), 13, ThemeHelper.COL_AMBER)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(_status_label)

	vbox.add_child(HSeparator.new())

	# MAIN 2-COLUMN LOBBY AREA
	_main_columns = HBoxContainer.new()
	_main_columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main_columns.add_theme_constant_override("separation", 16)
	vbox.add_child(_main_columns)

	# LEFT COLUMN: Waiting Rooms List
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.25
	left_col.add_theme_constant_override("separation", 8)
	_main_columns.add_child(left_col)

	var list_hdr := HBoxContainer.new()
	left_col.add_child(list_hdr)
	var lh_lbl := ThemeHelper.make_label(Loc.pick("📋 PHÒNG ĐANG CHỜ", "📋 OPEN ROOMS"), 16, ThemeHelper.COL_CYAN)
	lh_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_hdr.add_child(lh_lbl)
	var refresh_btn := Button.new()
	refresh_btn.text = Loc.pick("↻ Làm mới", "↻ Refresh")
	ThemeHelper.style_button(refresh_btn, ThemeHelper.COL_BRASS, false)
	refresh_btn.pressed.connect(func() -> void:
		_send_or_queue("LIST_ROOMS", {})
	)
	list_hdr.add_child(refresh_btn)

	var list_frame := PanelContainer.new()
	list_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_frame.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.04, 0.07, 0.13, 0.90), Color(0.25, 0.35, 0.48, 0.6), 10, 1))
	left_col.add_child(list_frame)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_frame.add_child(scroll)

	_rooms_list_box = VBoxContainer.new()
	_rooms_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rooms_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_rooms_list_box)
	_render_room_list([])

	# RIGHT COLUMN: Quick Match + Create Room + Join by Code
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 0.95
	right_col.add_theme_constant_override("separation", 10)
	_main_columns.add_child(right_col)

	var quick_btn := Button.new()
	quick_btn.text = Loc.pick("⚡  GHÉP NHANH (TỰ ĐỘNG)", "⚡  QUICK MATCH (AUTO)")
	quick_btn.custom_minimum_size = Vector2(0, 48)
	quick_btn.add_theme_font_size_override("font_size", 15)
	ThemeHelper.style_button(quick_btn, ThemeHelper.COL_AMBER, true)
	quick_btn.pressed.connect(func() -> void:
		GameState.player_name = _get_player_name(Loc.pick("Chỉ Huy", "Commander"))
		_send_or_queue("QUICK_MATCH", {"playerName": GameState.player_name})
	)
	right_col.add_child(quick_btn)

	right_col.add_child(HSeparator.new())
	right_col.add_child(ThemeHelper.make_label(Loc.pick("➕ TẠO PHÒNG MỚI", "➕ CREATE ROOM"), 15, ThemeHelper.COL_CYAN))

	_room_name_input = LineEdit.new()
	_room_name_input.placeholder_text = Loc.pick("Tên phòng (VD: Hạm đội Sài Gòn)...", "Room name (e.g. Pacific Fleet)...")
	right_col.add_child(_room_name_input)

	_room_pass_input = LineEdit.new()
	_room_pass_input.placeholder_text = Loc.pick("Mật khẩu (để trống nếu công khai)...", "Password (blank for public)...")
	_room_pass_input.secret = true
	right_col.add_child(_room_pass_input)

	var create_btn := Button.new()
	create_btn.text = Loc.pick("TẠO PHÒNG", "CREATE ROOM")
	create_btn.custom_minimum_size = Vector2(0, 44)
	ThemeHelper.style_button(create_btn, ThemeHelper.COL_CYAN, true)
	create_btn.pressed.connect(func() -> void:
		GameState.player_name = _get_player_name(Loc.pick("Chỉ Huy 1", "Commander 1"))
		_send_or_queue("CREATE_ROOM", {
			"playerName": GameState.player_name,
			"roomName": _room_name_input.text.strip_edges(),
			"password": _room_pass_input.text.strip_edges()
		})
	)
	right_col.add_child(create_btn)

	right_col.add_child(HSeparator.new())
	right_col.add_child(ThemeHelper.make_label(Loc.pick("🔑 VÀO NHANH BẰNG MÃ", "🔑 JOIN BY CODE"), 14, ThemeHelper.COL_PURPLE))

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	right_col.add_child(join_row)
	_code_input = LineEdit.new()
	_code_input.placeholder_text = Loc.pick("Mã phòng (VD: AB12)", "Room code (e.g. AB12)")
	_code_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_row.add_child(_code_input)
	var join_btn := Button.new()
	join_btn.text = Loc.pick("VÀO", "JOIN")
	join_btn.custom_minimum_size = Vector2(90, 38)
	ThemeHelper.style_button(join_btn, ThemeHelper.COL_PURPLE, true)
	join_btn.pressed.connect(func() -> void:
		var code := _code_input.text.strip_edges().to_upper()
		if code == "":
			_status_label.text = Loc.pick("⚠ Hãy nhập mã phòng!", "⚠ Please enter a room code!")
			return
		_last_join_room_code = code
		GameState.player_name = _get_player_name(Loc.pick("Chỉ Huy 2", "Commander 2"))
		_send_or_queue("JOIN_ROOM", {
			"roomCode": code,
			"playerName": GameState.player_name,
			"password": ""
		})
	)
	join_row.add_child(join_btn)

	# WAITING ROOM PANEL (when inside a created/joined room)
	_room_panel = PanelContainer.new()
	_room_panel.visible = false
	_room_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_room_panel.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.08, 0.14, 0.24, 0.95), ThemeHelper.COL_CYAN, 12, 2))
	vbox.add_child(_room_panel)

	var rvbox := VBoxContainer.new()
	rvbox.alignment = BoxContainer.ALIGNMENT_CENTER
	rvbox.add_theme_constant_override("separation", 14)
	_room_panel.add_child(rvbox)

	_room_title_lbl = ThemeHelper.make_label(Loc.pick("PHÒNG CHỜ", "WAITING ROOM"), 24, ThemeHelper.COL_CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	rvbox.add_child(_room_title_lbl)

	var code_row := HBoxContainer.new()
	code_row.alignment = BoxContainer.ALIGNMENT_CENTER
	code_row.add_theme_constant_override("separation", 12)
	rvbox.add_child(code_row)

	_room_code_lbl = ThemeHelper.make_label(Loc.pick("MÃ PHÒNG: ----", "ROOM CODE: ----"), 20, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	code_row.add_child(_room_code_lbl)

	_copy_invite_btn = Button.new()
	_copy_invite_btn.text = Loc.pick("📋 Copy Link Mời", "📋 Copy Invite Link")
	_copy_invite_btn.custom_minimum_size = Vector2(158, 34)
	ThemeHelper.style_button(_copy_invite_btn, ThemeHelper.COL_CYAN, false)
	_copy_invite_btn.pressed.connect(_copy_invite_link)
	code_row.add_child(_copy_invite_btn)

	_room_versus = VersusBannerWidget.new()
	_room_versus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rvbox.add_child(_room_versus)

	var room_btns := HBoxContainer.new()
	room_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	room_btns.add_theme_constant_override("separation", 12)
	rvbox.add_child(room_btns)

	_start_btn = Button.new()
	_start_btn.text = Loc.pick("▶  VÀO GAME", "▶  START MATCH")
	_start_btn.custom_minimum_size = Vector2(240, 48)
	_start_btn.disabled = true
	ThemeHelper.style_button(_start_btn, ThemeHelper.COL_CYAN, true)
	_start_btn.pressed.connect(func() -> void:
		NetworkManager.send_message("START_MATCH", {})
	)
	room_btns.add_child(_start_btn)

	var leave_btn := Button.new()
	leave_btn.text = Loc.pick("← Rời phòng", "← Leave Room")
	leave_btn.custom_minimum_size = Vector2(140, 48)
	ThemeHelper.style_button(leave_btn, ThemeHelper.COL_CRIMSON, false)
	leave_btn.pressed.connect(func() -> void:
		NetworkManager.send_message("LEAVE_ROOM", {})
	)
	room_btns.add_child(leave_btn)

	# QUICK MATCH SEARCHING PANEL
	_quick_panel = PanelContainer.new()
	_quick_panel.visible = false
	_quick_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_quick_panel.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.08, 0.14, 0.24, 0.95), ThemeHelper.COL_AMBER, 12, 2))
	vbox.add_child(_quick_panel)

	var qv := VBoxContainer.new()
	qv.alignment = BoxContainer.ALIGNMENT_CENTER
	qv.add_theme_constant_override("separation", 14)
	_quick_panel.add_child(qv)

	_quick_title_lbl = ThemeHelper.make_label(Loc.pick("⚡ ĐANG GHÉP TRẬN NGẪU NHIÊN...", "⚡ SEARCHING FOR QUICK MATCH..."), 24, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	qv.add_child(_quick_title_lbl)

	_quick_versus = VersusBannerWidget.new()
	_quick_versus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qv.add_child(_quick_versus)

	_quick_sub_lbl = ThemeHelper.make_label(Loc.pick("Đang tìm đối thủ... Trận đấu sẽ tự động bắt đầu ngay khi ghép được!", "Finding an opponent... Match starts automatically when paired!"), 15, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	qv.add_child(_quick_sub_lbl)

	_cancel_quick_btn = Button.new()
	_cancel_quick_btn.text = Loc.pick("✕  HỦY TÌM TRẬN", "✕  CANCEL SEARCH")
	_cancel_quick_btn.custom_minimum_size = Vector2(220, 46)
	_cancel_quick_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ThemeHelper.style_button(_cancel_quick_btn, ThemeHelper.COL_CRIMSON, false)
	_cancel_quick_btn.pressed.connect(func() -> void:
		NetworkManager.send_message("CANCEL_QUICK_MATCH", {})
	)
	qv.add_child(_cancel_quick_btn)

	# PASSWORD MODAL OVERLAY (for joining locked rooms)
	_pass_modal = PanelContainer.new()
	_pass_modal.visible = false
	_pass_modal.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.17, 0.98), ThemeHelper.COL_AMBER, 12, 2))
	_pass_modal.set_anchors_preset(Control.PRESET_CENTER)
	_pass_modal.offset_left = -210
	_pass_modal.offset_right = 210
	_pass_modal.offset_top = -95
	_pass_modal.offset_bottom = 95
	root.add_child(_pass_modal)

	var pmv := VBoxContainer.new()
	pmv.add_theme_constant_override("separation", 10)
	_pass_modal.add_child(pmv)

	_pass_modal_lbl = ThemeHelper.make_label(Loc.pick("🔒 Nhập mật khẩu phòng", "🔒 Enter Room Password"), 17, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	pmv.add_child(_pass_modal_lbl)

	_pass_modal_input = LineEdit.new()
	_pass_modal_input.placeholder_text = Loc.pick("Mật khẩu...", "Password...")
	_pass_modal_input.secret = true
	pmv.add_child(_pass_modal_input)

	var pm_btns := HBoxContainer.new()
	pm_btns.add_theme_constant_override("separation", 10)
	pmv.add_child(pm_btns)

	var pm_ok := Button.new()
	pm_ok.text = Loc.pick("Vào phòng", "Join Room")
	pm_ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeHelper.style_button(pm_ok, ThemeHelper.COL_CYAN, true)
	pm_ok.pressed.connect(func() -> void:
		var pw := _pass_modal_input.text.strip_edges()
		_pass_modal.visible = false
		GameState.player_name = _get_player_name(Loc.pick("Chỉ Huy 2", "Commander 2"))
		_send_or_queue("JOIN_ROOM", {
			"roomCode": _pass_modal_room_code,
			"playerName": GameState.player_name,
			"password": pw
		})
	)
	pm_btns.add_child(pm_ok)

	var pm_cancel := Button.new()
	pm_cancel.text = Loc.pick("Hủy", "Cancel")
	pm_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeHelper.style_button(pm_cancel, ThemeHelper.COL_CRIMSON, false)
	pm_cancel.pressed.connect(func() -> void:
		_pass_modal.visible = false
	)
	pm_btns.add_child(pm_cancel)

func _get_player_name(fallback: String) -> String:
	var n := _name_input.text.strip_edges()
	return n if n != "" else fallback

func _copy_invite_link() -> void:
	var code := GameState.online_room_code.strip_edges().to_upper()
	if code == "":
		return
	var invite_text := code
	if OS.has_feature("web"):
		var base_url = JavaScriptBridge.eval("window.location.origin + window.location.pathname")
		if base_url != null and String(base_url) != "":
			invite_text = String(base_url) + "?room=" + code
		var safe_js := invite_text.replace("\\", "\\\\").replace("'", "\\'")
		JavaScriptBridge.eval("try { if (navigator.clipboard && navigator.clipboard.writeText) { navigator.clipboard.writeText('%s'); } } catch(e) {}" % safe_js)
	DisplayServer.clipboard_set(invite_text)
	_status_label.text = Loc.pick("✓ Đã copy link mời phòng %s! Gửi cho bạn bè để vào thẳng phòng.", "✓ Copied invite link for room %s! Share with a friend to join.") % code
	_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)
	if is_instance_valid(_copy_invite_btn):
		_copy_invite_btn.text = Loc.pick("✓ Đã copy!", "✓ Copied!")
		await get_tree().create_timer(1.8).timeout
		if is_instance_valid(_copy_invite_btn):
			_copy_invite_btn.text = Loc.pick("📋 Copy Link Mời", "📋 Copy Invite Link")

func _render_room_list(rooms_arr: Array) -> void:
	for child in _rooms_list_box.get_children():
		child.queue_free()

	if rooms_arr.is_empty():
		var empty_lbl := ThemeHelper.make_label(
			Loc.pick("Chưa có phòng nào đang chờ.\nHãy tạo phòng mới bên phải hoặc bấm ⚡ Ghép Nhanh!", "No open rooms yet.\nCreate a room on the right or press ⚡ Quick Match!"),
			14,
			ThemeHelper.COL_TEXT_DIM,
			HORIZONTAL_ALIGNMENT_CENTER
		)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		_rooms_list_box.add_child(empty_lbl)
		return

	for r in rooms_arr:
		var code := String(r.get("roomCode", ""))
		var rname := String(r.get("roomName", Loc.pick("Phòng ", "Room ") + code))
		var host := String(r.get("hostName", Loc.pick("Chỉ Huy", "Commander")))
		var locked := bool(r.get("hasPassword", false))

		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.08, 0.14, 0.23, 0.92), ThemeHelper.COL_AMBER if locked else ThemeHelper.COL_CYAN, 8, 1))
		_rooms_list_box.add_child(row_panel)

		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 10)
		row_panel.add_child(rh)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(info_v)

		var icon := "🔒 " if locked else "🌐 "
		info_v.add_child(ThemeHelper.make_label(icon + rname, 15, ThemeHelper.COL_TEXT))
		info_v.add_child(ThemeHelper.make_label(Loc.pick("Chủ phòng: %s  •  Mã: %s  •  1/2", "Host: %s  •  Code: %s  •  1/2") % [host, code], 12, ThemeHelper.COL_TEXT_DIM))

		var join_b := Button.new()
		join_b.text = Loc.pick("VÀO", "JOIN")
		join_b.custom_minimum_size = Vector2(78, 36)
		ThemeHelper.style_button(join_b, ThemeHelper.COL_AMBER if locked else ThemeHelper.COL_CYAN, true)
		join_b.pressed.connect(func() -> void:
			if locked:
				_pass_modal_room_code = code
				_pass_modal_lbl.text = Loc.pick("🔒 Mật khẩu phòng: %s", "🔒 Password for: %s") % rname
				_pass_modal_input.text = ""
				_pass_modal.visible = true
				_pass_modal_input.grab_focus()
			else:
				GameState.player_name = _get_player_name(Loc.pick("Chỉ Huy 2", "Commander 2"))
				_send_or_queue("JOIN_ROOM", {
					"roomCode": code,
					"playerName": GameState.player_name,
					"password": ""
				})
		)
		rh.add_child(join_b)

func _send_or_queue(msg_type: String, payload: Dictionary) -> void:
	if NetworkManager.is_connected_to_server():
		NetworkManager.send_message(msg_type, payload)
		return
	_pending_msg_type = msg_type
	_pending_payload = payload
	_status_label.text = Loc.pick("⏳ Đang kết nối máy chủ (Render có thể mất 15–30s đánh thức)...", "⏳ Connecting to server (Render may take 15–30s to wake)...")
	_status_label.add_theme_color_override("font_color", ThemeHelper.COL_AMBER)
	var target_url := _server_input.text.strip_edges()
	if not NetworkManager.is_connecting() or target_url != NetworkManager.server_url:
		NetworkManager.connect_to_server(target_url)

func _connect_now() -> void:
	_status_label.text = Loc.pick("Đang kết nối tới %s...", "Connecting to %s...") % _server_input.text.strip_edges()
	_status_label.add_theme_color_override("font_color", ThemeHelper.COL_AMBER)
	NetworkManager.connect_to_server(_server_input.text.strip_edges())

func _on_connected() -> void:
	_status_label.text = Loc.pick("✓ Đã kết nối máy chủ Online PvP! Chọn phòng đang chờ, tạo phòng hoặc Ghép Nhanh.", "✓ Connected to Online PvP server! Join a room, create one, or Quick Match.")
	_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)
	_list_refresh_timer = 0.0
	NetworkManager.send_message("LIST_ROOMS", {})
	if _pending_msg_type != "":
		var t := _pending_msg_type
		var p := _pending_payload
		_pending_msg_type = ""
		_pending_payload = {}
		NetworkManager.send_message(t, p)

func _on_disconnected() -> void:
	_pending_msg_type = ""
	_pending_payload = {}
	_last_room_players_count = 0
	_transitioning_match = false
	_status_label.text = Loc.pick("Đã ngắt kết nối khỏi máy chủ.", "Disconnected from server.")
	_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)
	_room_panel.visible = false
	_quick_panel.visible = false
	_pass_modal.visible = false
	_main_columns.visible = true

func _on_connection_error(reason: String) -> void:
	_pending_msg_type = ""
	_pending_payload = {}
	_status_label.text = "⚠ " + reason
	_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)

func _on_message(msg_type: String, payload: Dictionary) -> void:
	var host_role := Loc.pick("CHỦ PHÒNG", "HOST")
	var chal_role := Loc.pick("NGƯỜI THÁCH ĐẤU", "CHALLENGER")
	if msg_type == "ROOM_LIST":
		_render_room_list(payload.get("rooms", []))

	elif msg_type == "ROOM_CREATED" or msg_type == "ROOM_JOINED":
		_last_room_players_count = 1 if msg_type == "ROOM_CREATED" else 0
		GameState.online_room_code = String(payload.get("roomCode", ""))
		GameState.online_player_index = int(payload.get("playerIndex", 0))
		GameState.online_is_host = bool(payload.get("isHost", false))
		var rname := String(payload.get("roomName", Loc.pick("Phòng ", "Room ") + GameState.online_room_code))
		var locked := bool(payload.get("hasPassword", false))
		_main_columns.visible = false
		_quick_panel.visible = false
		_pass_modal.visible = false
		_room_panel.visible = true
		_room_title_lbl.text = ("🔒 " if locked else "🌐 ") + rname
		_room_code_lbl.text = Loc.pick("MÃ PHÒNG: %s  (%s)", "ROOM CODE: %s  (%s)") % [GameState.online_room_code, Loc.pick("Có mật khẩu", "Locked") if locked else Loc.pick("Công khai", "Public")]
		if msg_type == "ROOM_CREATED":
			_room_versus.set_waiting(GameState.player_name, host_role, chal_role)

	elif msg_type == "ROOM_UPDATED":
		var count := int(payload.get("playersCount", 1))
		var players: Array = payload.get("players", [])
		GameState.online_players = players
		var p1 := String(players[0].get("name", Loc.pick("Chỉ Huy 1", "Commander 1"))) if players.size() > 0 and players[0] is Dictionary else Loc.pick("Chỉ Huy 1", "Commander 1")
		var p2 := String(players[1].get("name", Loc.pick("Chỉ Huy 2", "Commander 2"))) if players.size() > 1 and players[1] is Dictionary else ""
		var just_matched := _last_room_players_count < 2 and count >= 2
		_last_room_players_count = count
		if count >= 2:
			_room_versus.set_matched(p1, p2, just_matched, host_role, chal_role)
			if just_matched:
				AudioManager.play_sfx("match_found", 1.0, -2.0)
		else:
			_room_versus.set_waiting(p1, host_role, chal_role)
		if GameState.online_is_host:
			_start_btn.visible = true
			_start_btn.disabled = count < 2
			_start_btn.text = Loc.pick("▶  VÀO GAME", "▶  START MATCH") if count >= 2 else Loc.pick("Đang chờ người chơi thứ 2...", "Waiting for Player 2...")
		else:
			_start_btn.visible = true
			_start_btn.disabled = true
			_start_btn.text = Loc.pick("Đang chờ Chủ phòng bấm Bắt đầu...", "Waiting for Host to start...")

	elif msg_type == "ROOM_LEFT":
		_last_room_players_count = 0
		_room_panel.visible = false
		_quick_panel.visible = false
		_main_columns.visible = true
		_status_label.text = Loc.pick("Đã rời phòng. Chọn phòng khác hoặc tạo phòng mới!", "Left room. Join another room or create a new one!")
		_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)
		NetworkManager.send_message("LIST_ROOMS", {})

	elif msg_type == "ROOM_ERROR":
		var err_msg := String(payload.get("message", Loc.pick("Lỗi phòng", "Room error")))
		_status_label.text = "⚠ " + err_msg
		_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)
		if err_msg.to_lower().find("mật khẩu") != -1 and _last_join_room_code != "" and not _pass_modal.visible:
			_pass_modal_room_code = _last_join_room_code
			_pass_modal_lbl.text = Loc.pick("🔒 Nhập mật khẩu phòng: %s", "🔒 Enter password for: %s") % _last_join_room_code
			_pass_modal_input.text = ""
			_pass_modal.visible = true
			_pass_modal_input.grab_focus()

	elif msg_type == "QUICK_MATCH_WAITING":
		_main_columns.visible = false
		_room_panel.visible = false
		_quick_panel.visible = true
		_quick_title_lbl.text = Loc.pick("⚡ ĐANG GHÉP TRẬN NGẪU NHIÊN...", "⚡ SEARCHING FOR QUICK MATCH...")
		_quick_sub_lbl.text = Loc.pick("Đang tìm đối thủ... Trận đấu sẽ tự động bắt đầu ngay khi ghép được!", "Finding an opponent... Match starts automatically when paired!")
		_cancel_quick_btn.visible = true
		_cancel_quick_btn.disabled = false
		_quick_versus.set_waiting(GameState.player_name, host_role, chal_role)
		_status_label.text = Loc.pick("⚡ Đang tìm đối thủ Ghép Nhanh...", "⚡ Searching for Quick Match opponent...")
		_status_label.add_theme_color_override("font_color", ThemeHelper.COL_AMBER)

	elif msg_type == "QUICK_MATCH_CANCELLED":
		_quick_panel.visible = false
		_main_columns.visible = true
		_status_label.text = Loc.pick("Đã hủy tìm trận.", "Match search cancelled.")
		_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)

	elif msg_type == "MATCH_STARTED":
		if _transitioning_match:
			return
		_transitioning_match = true
		GameState.online_room_code = String(payload.get("roomCode", GameState.online_room_code))
		GameState.online_player_index = int(payload.get("playerIndex", GameState.online_player_index))
		GameState.online_is_host = (GameState.online_player_index == 0)
		GameState.online_is_quick_match = bool(payload.get("isQuickMatch", false))
		GameState.set_selected_map(
			String(payload.get("mapId", GameConstants.DEFAULT_MAP_ID)),
			int(payload.get("mapSeed", randi() & 0x7FFFFFFF))
		)
		var players: Array = payload.get("players", GameState.online_players)
		if not players.is_empty():
			GameState.online_players = players
		AudioManager.play_sfx("match_found", 1.0, -2.0)

		if bool(payload.get("isQuickMatch", false)):
			var p1 := String(players[0].get("name", Loc.pick("Chỉ Huy 1", "Commander 1"))) if players.size() > 0 and players[0] is Dictionary else Loc.pick("Chỉ Huy 1", "Commander 1")
			var p2 := String(players[1].get("name", Loc.pick("Chỉ Huy 2", "Commander 2"))) if players.size() > 1 and players[1] is Dictionary else Loc.pick("Chỉ Huy 2", "Commander 2")
			_main_columns.visible = false
			_room_panel.visible = false
			_pass_modal.visible = false
			_quick_panel.visible = true
			_quick_title_lbl.text = Loc.pick("⚔  ĐÃ TÌM THẤY ĐỐI THỦ!", "⚔  OPPONENT FOUND!")
			_quick_sub_lbl.text = Loc.pick("Chuẩn bị bước vào giai đoạn Chọn Bản Đồ...", "Entering Map Selection...")
			_cancel_quick_btn.disabled = true
			_quick_versus.set_matched(p1, p2, true, host_role, chal_role)
			await get_tree().create_timer(1.35).timeout
			if not is_inside_tree():
				return
		GameState.go_to_scene(GameConstants.SCENE_MAP_SELECT)

	elif msg_type == "OPPONENT_LEFT":
		_last_room_players_count = 0
		_status_label.text = "⚠ " + String(payload.get("message", Loc.pick("Đối phương đã rời phòng.", "Opponent left the room.")))
		_status_label.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)
		_room_panel.visible = false
		_quick_panel.visible = false
		_main_columns.visible = true
