extends Node

var _stage: DioramaStage3D
var _board: Dictionary = {}
var _player_idx: int = 0
var _selected_unit_id: String = ""
var _last_focused_unit_id: String = ""
var _picked_origin: Dictionary = {} # {id, x, y, ori} when lifted off the 3D board
var _orientation: String = "H"
var _hover_cell: Vector2i = Vector2i(-1, -1)
var _waiting_online: bool = false
var _trap_mode: bool = false
var _planned_traps: Array = []

var _header_lbl: Label
var _status_lbl: Label
var _ori_btn: Button
var _skill_btn: Button
var _ready_btn: Button
var _unit_list_box: VBoxContainer
var _unit_buttons: Dictionary = {}
var _waiting_overlay: PanelContainer

func _ready() -> void:
	_player_idx = GameState.active_setup_player
	var cmd_id: String = GameState.commanders[_player_idx]
	# Generate fresh randomized icebergs when entering fleet deployment (offline P1 / PvE)
	if GameState.game_mode != GameConstants.MODE_ONLINE_PVP and _player_idx == 0:
		GameState.map_seed = randi() & 0x7FFFFFFF
	var side_idx := GameState.online_player_index if GameState.game_mode == GameConstants.MODE_ONLINE_PVP else _player_idx
	_board = BoardEngine.create_player_board(cmd_id, GameState.selected_map_id, GameState.map_seed, side_idx)
	var mcfg := GameState.get_map_config()
	var m_size_lbl := String(mcfg.get("sizeLabel", "12 × 12"))

	_stage = DioramaStage3D.new()
	add_child(_stage)
	_stage.setup_layout(DioramaStage3D.StageLayout.SINGLE_DEPLOY)
	_stage.allied_board.configure(false, Loc.pick("TRIỂN KHAI HẠM ĐỘI (%s)", "DEPLOY FLEET (%s)") % m_size_lbl, true)

	_build_ui()
	_select_first_unplaced()
	_refresh_all()

	if GameState.commander_was_random[_player_idx]:
		GameState.commander_was_random[_player_idx] = false
		var cmd := GameConstants.get_commander(cmd_id)
		AudioManager.play_commander_voice(cmd_id, "select")
		_status_lbl.text = Loc.pick("🎲 CHỈ HUY BÍ ẨN LỘ DIỆN: %s (%s)!", "🎲 MYSTERY COMMANDER REVEALED: %s (%s)!") % [Loc.commander_field(cmd_id, "name"), Loc.commander_field(cmd_id, "title")]

	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		NetworkManager.message_received.connect(_on_net_message)
		NetworkManager.disconnected.connect(_on_net_disconnected)

func _exit_tree() -> void:
	if NetworkManager.message_received.is_connected(_on_net_message):
		NetworkManager.message_received.disconnect(_on_net_message)
	if NetworkManager.disconnected.is_connected(_on_net_disconnected):
		NetworkManager.disconnected.disconnect(_on_net_disconnected)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	# Top bar (confined to the left area above the 3D board, zero overlap with right menu)
	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.90), ThemeHelper.COL_BRASS, 10, 2))
	top_panel.anchor_left = 0.0
	top_panel.anchor_right = 1.0
	top_panel.anchor_top = 0.0
	top_panel.anchor_bottom = 0.0
	top_panel.offset_left = 16
	top_panel.offset_top = 12
	top_panel.offset_right = -366
	top_panel.offset_bottom = 68
	root.add_child(top_panel)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 12)
	top_panel.add_child(th)

	var cmd_id := String(_board["commanderId"])
	var cmd := GameConstants.get_commander(cmd_id)
	var title_prefix := (Loc.pick("NGƯỜI CHƠI %d — ", "PLAYER %d — ") % (_player_idx + 1)) if GameState.game_mode == GameConstants.MODE_LOCAL_PVP else ""
	_header_lbl = ThemeHelper.make_label(
		"%s%s" % [title_prefix, Loc.pick("THIẾT KẾ ĐỘI HÌNH", "FLEET DEPLOYMENT")],
		19,
		cmd["accentColor"]
	)
	th.add_child(_header_lbl)

	_status_lbl = ThemeHelper.make_label(Loc.pick("Click tàu trên bàn cờ để nhấc lên • [R]/Chuột phải xoay • [Esc] hủy", "Click a ship to lift • [R]/Right-click to rotate • [Esc] cancel"), 13, ThemeHelper.COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(_status_lbl)

	# Right Side Command Panel (cleanly docked on the right, never overlapping the 10x10 board)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.94), cmd["accentColor"], 12, 2))
	side.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	side.offset_left = -350
	side.offset_right = -14
	side.offset_top = 12
	side.offset_bottom = -12
	root.add_child(side)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	side.add_child(sv)

	# Commander Avatar + Faction Header
	var cmd_row := HBoxContainer.new()
	cmd_row.add_theme_constant_override("separation", 10)
	sv.add_child(cmd_row)

	var avatar_frame := ThemeHelper.make_avatar_frame(String(cmd["portraitPath"]), cmd["accentColor"], Vector2(72, 72))
	cmd_row.add_child(avatar_frame)

	var cmd_info := VBoxContainer.new()
	cmd_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmd_info.alignment = BoxContainer.ALIGNMENT_CENTER
	cmd_row.add_child(cmd_info)
	cmd_info.add_child(ThemeHelper.make_label(Loc.commander_field(cmd_id, "name"), 17, cmd["accentColor"]))
	cmd_info.add_child(ThemeHelper.make_label(Loc.commander_field(cmd_id, "faction"), 12, ThemeHelper.COL_TEXT_DIM))
	cmd_info.add_child(ThemeHelper.make_label("★ %s" % Loc.commander_field(cmd_id, "skillName"), 13, ThemeHelper.COL_AMBER))

	var exit_btn := Button.new()
	exit_btn.text = "✕"
	exit_btn.tooltip_text = Loc.pick("Thoát về Menu", "Return to Menu")
	exit_btn.custom_minimum_size = Vector2(38, 38)
	exit_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ThemeHelper.style_button(exit_btn, ThemeHelper.COL_CRIMSON, false)
	exit_btn.pressed.connect(_on_exit_pressed)
	cmd_row.add_child(exit_btn)

	sv.add_child(HSeparator.new())
	sv.add_child(ThemeHelper.make_label(Loc.pick("DANH SÁCH ĐƠN VỊ (22 Ô):", "FLEET ROSTER (22 CELLS):"), 13, ThemeHelper.COL_BRASS))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv.add_child(scroll)

	_unit_list_box = VBoxContainer.new()
	_unit_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_unit_list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_unit_list_box)

	# Deploy Skill Button (for Kael Vance SPLITTER, Vespera Noctis PHANTOM, or Trần Đại Nghĩa TRAPPER)
	var cid := String(_board["commanderId"])
	if GameConstants.is_deploy_skill_commander(cid):
		_skill_btn = Button.new()
		_skill_btn.custom_minimum_size = Vector2(0, 42)
		if cid == "SPLITTER":
			_skill_btn.text = Loc.pick("⚡ PHÂN TÁCH ĐƠN VỊ ĐANG CHỌN", "⚡ SPLIT SELECTED UNIT")
		elif cid == "PHANTOM":
			_skill_btn.text = Loc.pick("👻 TRIỆU HỒI THUYỀN MA (3 Ô)", "👻 SUMMON PHANTOM SHIP (3 CELLS)")
		else:
			_skill_btn.text = Loc.pick("★ ĐẶT BẪY CẢM BIẾN (0/%d)", "★ PLACE SENSOR TRAPS (0/%d)") % GameConstants.TRAP_MAX_COUNT
		ThemeHelper.style_button(_skill_btn, cmd["accentColor"], false)
		_skill_btn.pressed.connect(_on_use_deploy_skill)
		sv.add_child(_skill_btn)

	# Controls row
	_ori_btn = Button.new()
	_ori_btn.text = Loc.pick("↻ Hướng đặt [R]: NGANG (H)", "↻ Orientation [R]: HORIZ (H)")
	ThemeHelper.style_button(_ori_btn, ThemeHelper.COL_BRASS, false)
	_ori_btn.pressed.connect(_toggle_orientation)
	sv.add_child(_ori_btn)

	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 8)
	sv.add_child(util_row)

	var auto_btn := Button.new()
	auto_btn.text = Loc.pick("🎲 Xếp Tự Động", "🎲 Auto-Place")
	auto_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeHelper.style_button(auto_btn, ThemeHelper.COL_CYAN, false)
	auto_btn.pressed.connect(func() -> void:
		if _trap_mode:
			_auto_pick_traps()
			return
		_picked_origin.clear()
		BoardEngine.auto_place_fleet(_board, true)
		_selected_unit_id = ""
		_status_lbl.text = Loc.pick("✓ Đã xếp tự động! Click thẳng vào tàu trên bàn cờ để nhấc lên chỉnh lại.", "✓ Auto-placed! Click any ship on the board to lift & adjust.")
		_refresh_all()
	)
	util_row.add_child(auto_btn)

	var clear_btn := Button.new()
	clear_btn.text = Loc.pick("🗑 Xóa Hết", "🗑 Clear All")
	clear_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeHelper.style_button(clear_btn, ThemeHelper.COL_CRIMSON, false)
	clear_btn.pressed.connect(func() -> void:
		if _trap_mode:
			_planned_traps.clear()
			_board["plannedTraps"] = []
			_board["skillUsed"] = false
			_status_lbl.text = Loc.pick("Đã xóa toàn bộ bẫy cảm biến. Click chọn lại tối đa %d ô!", "Cleared all traps. Click up to %d cells to place!") % GameConstants.TRAP_MAX_COUNT
			_refresh_all()
			return
		_picked_origin.clear()
		BoardEngine.clear_all_placements(_board)
		_select_first_unplaced()
		_refresh_all()
	)
	util_row.add_child(clear_btn)

	_ready_btn = Button.new()
	_ready_btn.text = Loc.pick("⚔  SẴN SÀNG CHIẾN ĐẤU →", "⚔  READY FOR BATTLE →")
	_ready_btn.custom_minimum_size = Vector2(0, 50)
	_ready_btn.add_theme_font_size_override("font_size", 16)
	ThemeHelper.style_button(_ready_btn, ThemeHelper.COL_CYAN, true)
	_ready_btn.pressed.connect(_on_ready_pressed)
	sv.add_child(_ready_btn)

	# Online waiting overlay
	_waiting_overlay = PanelContainer.new()
	_waiting_overlay.visible = false
	_waiting_overlay.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.04, 0.08, 0.14, 0.94), ThemeHelper.COL_PURPLE, 14, 2))
	_waiting_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_waiting_overlay.offset_left = -260
	_waiting_overlay.offset_right = 260
	_waiting_overlay.offset_top = -95
	_waiting_overlay.offset_bottom = 95
	root.add_child(_waiting_overlay)

	var wbox := VBoxContainer.new()
	wbox.alignment = BoxContainer.ALIGNMENT_CENTER
	wbox.add_theme_constant_override("separation", 14)
	_waiting_overlay.add_child(wbox)

	var wlbl := ThemeHelper.make_label(Loc.pick("✓ ĐÃ GỬI ĐỘI HÌNH!\nĐang chờ đối thủ hoàn tất dàn trận...", "✓ FLEET SUBMITTED!\nWaiting for opponent to finish deployment..."), 18, ThemeHelper.COL_CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	wlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wbox.add_child(wlbl)

	var wait_exit_btn := Button.new()
	wait_exit_btn.text = Loc.pick("← Thoát ra Menu", "← Return to Menu")
	wait_exit_btn.custom_minimum_size = Vector2(180, 40)
	wait_exit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ThemeHelper.style_button(wait_exit_btn, ThemeHelper.COL_CRIMSON, false)
	wait_exit_btn.pressed.connect(_on_exit_pressed)
	wbox.add_child(wait_exit_btn)

func _on_exit_pressed() -> void:
	GameState.return_to_menu(true)

func _rebuild_unit_list() -> void:
	for child in _unit_list_box.get_children():
		child.queue_free()
	_unit_buttons.clear()

	for u in _board["units"]:
		var uid := String(u["id"])
		var placed := bool(u["placed"])
		var btn := Button.new()
		var mark := "✓ " if placed else "○ "
		var tag := Loc.pick(" [Mồi]", " [Decoy]") if bool(u.get("isDecoy", false)) else ""
		var uname := Loc.unit_name(uid, true, String(u["shortName"]))
		btn.text = "%s%s (%d %s)%s" % [mark, uname, int(u["size"]), Loc.pick("ô", "c"), tag]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var col := ThemeHelper.COL_PURPLE if bool(u.get("isDecoy", false)) else (ThemeHelper.COL_CYAN if placed else ThemeHelper.COL_AMBER)
		ThemeHelper.style_button(btn, col, uid == _selected_unit_id or (_selected_unit_id == "" and uid == _last_focused_unit_id))
		btn.pressed.connect(func() -> void:
			_pickup_or_select_unit(uid, false)
		)
		_unit_list_box.add_child(btn)
		_unit_buttons[uid] = btn

func _select_first_unplaced() -> void:
	for u in _board["units"]:
		if not bool(u["placed"]):
			_selected_unit_id = String(u["id"])
			_last_focused_unit_id = _selected_unit_id
			return
	# All units placed -> empty hand so player can freely click & lift any ship on the 3D board
	_selected_unit_id = ""
	if not _board["units"].is_empty() and _last_focused_unit_id == "":
		_last_focused_unit_id = String(_board["units"][0]["id"])

func _pickup_or_select_unit(unit_id: String, from_board: bool) -> void:
	if _trap_mode:
		_trap_mode = false
		_commit_traps_to_board()
	# If currently carrying another ship that was picked up from the board, restore it first
	if _selected_unit_id != "" and _selected_unit_id != unit_id and not _picked_origin.is_empty():
		_restore_picked_unit()

	var unit := BoardEngine.find_unit(_board, unit_id)
	if unit.is_empty():
		return

	_picked_origin.clear()
	if bool(unit.get("placed", false)):
		_picked_origin = {
			"id": unit_id,
			"x": int(unit["anchorX"]),
			"y": int(unit["anchorY"]),
			"ori": String(unit["orientation"])
		}
		_orientation = String(unit["orientation"])
		_ori_btn.text = Loc.pick("↻ Hướng đặt [R]: DỌC (V)", "↻ Orientation [R]: VERT (V)") if _orientation == "V" else Loc.pick("↻ Hướng đặt [R]: NGANG (H)", "↻ Orientation [R]: HORIZ (H)")
		BoardEngine.remove_unit_from_grid(_board, unit_id)

	_selected_unit_id = unit_id
	_last_focused_unit_id = unit_id
	AudioManager.play_sfx("splash", 1.65, -12.0)
	_status_lbl.text = Loc.pick("⚓ Đang nhấc %s — Click ô mới để thả • [R]/Chuột phải xoay • [Esc] hủy", "⚓ Lifting %s — Click to place • [R]/Right-click rotate • [Esc] cancel") % Loc.unit_name(unit_id, true, String(unit["shortName"]))
	_refresh_all(from_board)

func _restore_picked_unit() -> void:
	if _picked_origin.is_empty():
		_selected_unit_id = ""
		_refresh_all()
		return
	var oid := String(_picked_origin["id"])
	BoardEngine.place_unit_on_grid(_board, oid, int(_picked_origin["x"]), int(_picked_origin["y"]), String(_picked_origin["ori"]))
	_picked_origin.clear()
	_selected_unit_id = ""
	_status_lbl.text = Loc.pick("Đã trả tàu về vị trí cũ.", "Ship returned to previous position.")
	_refresh_all()

func _toggle_orientation() -> void:
	_orientation = "V" if _orientation == "H" else "H"
	_ori_btn.text = Loc.pick("↻ Hướng đặt [R]: DỌC (V)", "↻ Orientation [R]: VERT (V)") if _orientation == "V" else Loc.pick("↻ Hướng đặt [R]: NGANG (H)", "↻ Orientation [R]: HORIZ (H)")
	_update_hover_preview(false)

func _refresh_all(animate_lift: bool = false) -> void:
	var cid := String(_board["commanderId"])
	if _trap_mode:
		_stage.allied_board.configure(true, Loc.pick("ĐẶT BẪY LÊN BÀN ĐỊCH (%d/%d)", "PLACE TRAPS ON ENEMY GRID (%d/%d)") % [_planned_traps.size(), GameConstants.TRAP_MAX_COUNT], false)
		_stage.allied_board.show_trap_planning(_planned_traps)
	else:
		_stage.allied_board.configure(false, Loc.pick("TRIỂN KHAI HẠM ĐỘI 10x10", "DEPLOY FLEET 10x10"), true)
		_stage.allied_board.sync_from_board(_board, true, false)
	_rebuild_unit_list()
	_ready_btn.disabled = not BoardEngine.are_all_units_placed(_board) or _waiting_online
	if _skill_btn != null:
		if cid == "TRAPPER":
			var cmd := GameConstants.get_commander("TRAPPER")
			_skill_btn.disabled = _waiting_online
			if _trap_mode:
				_skill_btn.text = Loc.pick("✓ XONG ĐẶT BẪY (%d/%d)", "✓ DONE TRAPS (%d/%d)") % [_planned_traps.size(), GameConstants.TRAP_MAX_COUNT]
			else:
				_skill_btn.text = Loc.pick("★ ĐẶT BẪY CẢM BIẾN (%d/%d)", "★ PLACE SENSOR TRAPS (%d/%d)") % [_planned_traps.size(), GameConstants.TRAP_MAX_COUNT]
			ThemeHelper.style_button(_skill_btn, cmd["accentColor"], _trap_mode)
		else:
			_skill_btn.disabled = bool(_board.get("skillUsed", false)) or _waiting_online
			if bool(_board.get("skillUsed", false)):
				_skill_btn.text = Loc.pick("✓ KỸ NĂNG ĐÃ KÍCH HOẠT", "✓ SKILL ACTIVATED")
	_update_hover_preview(animate_lift)

func _unhandled_input(event: InputEvent) -> void:
	if _waiting_online:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R and not _trap_mode:
			_toggle_orientation()
		elif event.keycode == KEY_ESCAPE:
			if _trap_mode:
				_trap_mode = false
				_commit_traps_to_board()
				_status_lbl.text = Loc.pick("Đã quay lại dàn trận hạm đội.", "Returned to fleet deployment.")
				_refresh_all()
			elif _selected_unit_id != "":
				_restore_picked_unit()

	elif event is InputEventMouseMotion:
		var cell := _stage.raycast_board_cell(event.position, _stage.allied_board)
		if cell != _hover_cell:
			_hover_cell = cell
			_update_hover_preview(false)

	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if _selected_unit_id != "":
				_toggle_orientation()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var cell := _stage.raycast_board_cell(event.position, _stage.allied_board)
			if cell.x < 0 or cell.y < 0:
				return

			if _trap_mode:
				_toggle_trap_cell(cell.x, cell.y)
				return

			var clicked_uid = _board["cells"][cell.y][cell.x].get("unitId", null)

			# Case 1: Empty hand -> clicking any placed ship lifts it straight into the air!
			if _selected_unit_id == "":
				if clicked_uid != null and String(clicked_uid) != "":
					_pickup_or_select_unit(String(clicked_uid), true)
				return

			# Case 2: Holding a ship -> try placing it down onto the ocean with drop splash!
			var placed_id := _selected_unit_id
			var ok := BoardEngine.place_unit_on_grid(_board, placed_id, cell.x, cell.y, _orientation)
			if ok:
				_picked_origin.clear()
				AudioManager.play_sfx("splash", 1.30, -9.0)
				_stage.spawn_impact_burst(_stage.allied_board.cell_to_world(cell.x, cell.y, 0.08), false)
				_select_first_unplaced()
				_refresh_all(false)
				_stage.allied_board.play_unit_drop_animation(placed_id, 0.94)
				if _selected_unit_id == "":
					_status_lbl.text = Loc.pick("✓ Đã đặt đủ đội hình! Click bất kỳ tàu nào trên bàn cờ để nhấc lên chỉnh lại.", "✓ Fleet deployed! Click any ship on the board to lift & adjust.")
			elif clicked_uid != null and String(clicked_uid) != "":
				# Clicked directly on another placed ship -> swap & lift that ship right off the board!
				_pickup_or_select_unit(String(clicked_uid), true)
			else:
				_status_lbl.text = Loc.pick("⚠ Không thể thả tàu tại %s!", "⚠ Cannot place ship at %s!") % GameConstants.coord_label(cell.x, cell.y)

func _update_hover_preview(animate_lift: bool = false) -> void:
	if _hover_cell.x < 0 or _hover_cell.y < 0:
		_stage.allied_board.clear_hover()
		return

	if _trap_mode:
		_stage.allied_board.show_hover_cells([ {"x": _hover_cell.x, "y": _hover_cell.y}], Color("#FACC15"))
		return

	# Empty hand: highlight hovered placed ship on the 3D board so user knows they can click to lift it
	if _selected_unit_id == "":
		var hovered_uid = _board["cells"][_hover_cell.y][_hover_cell.x].get("unitId", null)
		if hovered_uid != null and String(hovered_uid) != "":
			var hu := BoardEngine.find_unit(_board, String(hovered_uid))
			if not hu.is_empty():
				_stage.allied_board.show_hover_cells(hu["cells"], ThemeHelper.COL_CYAN)
				_status_lbl.text = Loc.pick("👆 Click để nhấc %s lên di chuyển", "👆 Click to lift %s and move") % Loc.unit_name(String(hovered_uid), true, String(hu["shortName"]))
				return
		_stage.allied_board.clear_hover()
		return

	var unit := BoardEngine.find_unit(_board, _selected_unit_id)
	if unit.is_empty():
		_stage.allied_board.clear_hover()
		return
	var valid := BoardEngine.can_place_unit(_board, unit, _hover_cell.x, _hover_cell.y, _orientation)
	_stage.allied_board.show_ghost_unit(
		unit,
		String(_board["commanderId"]),
		_hover_cell.x,
		_hover_cell.y,
		_orientation,
		valid,
		animate_lift
	)

func _on_use_deploy_skill() -> void:
	var cid := String(_board["commanderId"])
	if cid == "SPLITTER":
		var target_id := _selected_unit_id if _selected_unit_id != "" else _last_focused_unit_id
		if target_id == "":
			return
		_picked_origin.clear()
		var res := CommanderSkills.use_splitter_skill(_board, target_id)
		if bool(res.get("valid", false)):
			AudioManager.play_commander_voice("SPLITTER", "skill")
			_status_lbl.text = Loc.pick("✓ Đã phân tách đơn vị thành 2 phần độc lập!", "✓ Unit split into 2 independent vessels!")
			_select_first_unplaced()
			_refresh_all()
		else:
			_status_lbl.text = "⚠ " + String(res.get("reason", ""))
	elif cid == "PHANTOM":
		var res := CommanderSkills.use_phantom_skill(_board, false)
		if bool(res.get("valid", false)):
			AudioManager.play_commander_voice("PHANTOM", "skill")
			_status_lbl.text = Loc.pick("👻 Đã triệu hồi Thuyền Ma 3 ô! Hãy đặt lên sa bàn.", "👻 Summoned 3-cell Phantom Ship! Place it on the board.")
			_selected_unit_id = "phantom_decoy"
			_refresh_all()
		else:
			_status_lbl.text = "⚠ " + String(res.get("reason", ""))
	elif cid == "TRAPPER":
		if _trap_mode:
			_trap_mode = false
			_commit_traps_to_board()
			_status_lbl.text = Loc.pick("✓ Đã lưu %d/%d bẫy cảm biến! Tiếp tục xếp hạm đội.", "✓ Saved %d/%d sensor traps! Continue deploying fleet.") % [_planned_traps.size(), GameConstants.TRAP_MAX_COUNT]
		else:
			if not _picked_origin.is_empty():
				_restore_picked_unit()
			AudioManager.play_commander_voice("TRAPPER", "skill")
			_trap_mode = true
			_status_lbl.text = Loc.pick("★ Click chọn tối đa %d ô trên bản đồ địch để đặt Bẫy Cảm Biến 1x1!", "★ Click up to %d cells on the enemy grid to arm 1x1 Sensor Traps!") % GameConstants.TRAP_MAX_COUNT
		_refresh_all()

func _toggle_trap_cell(x: int, y: int) -> void:
	for i in range(_planned_traps.size()):
		if int(_planned_traps[i]["x"]) == x and int(_planned_traps[i]["y"]) == y:
			_planned_traps.remove_at(i)
			AudioManager.play_sfx("splash", 1.5, -12.0)
			_commit_traps_to_board()
			_status_lbl.text = Loc.pick("Đã gỡ bẫy tại %s (%d/%d).", "Removed trap at %s (%d/%d).") % [GameConstants.coord_label(x, y), _planned_traps.size(), GameConstants.TRAP_MAX_COUNT]
			_refresh_all()
			return
	if _planned_traps.size() >= GameConstants.TRAP_MAX_COUNT:
		_status_lbl.text = Loc.pick("⚠ Đã đặt đủ %d bẫy! Click vào ô đã đặt để gỡ bớt.", "⚠ All %d traps placed! Click a trap to remove it.") % GameConstants.TRAP_MAX_COUNT
		return
	_planned_traps.append({"x": x, "y": y})
	AudioManager.play_sfx("cannon", 1.8, -10.0)
	_commit_traps_to_board()
	_status_lbl.text = Loc.pick("★ Đã đặt bẫy tại %s (%d/%d).", "★ Armed trap at %s (%d/%d).") % [GameConstants.coord_label(x, y), _planned_traps.size(), GameConstants.TRAP_MAX_COUNT]
	_refresh_all()

func _auto_pick_traps() -> void:
	_planned_traps.clear()
	var pool: Array = []
	var gw := BoardEngine.get_grid_width(_board)
	var gh := BoardEngine.get_grid_height(_board)
	for y in range(gh):
		for x in range(gw):
			pool.append({"x": x, "y": y})
	for _i in range(GameConstants.TRAP_MAX_COUNT):
		var idx := randi_range(0, pool.size() - 1)
		_planned_traps.append(pool[idx])
		pool.remove_at(idx)
	_commit_traps_to_board()
	AudioManager.play_sfx("cannon", 1.7, -9.0)
	_status_lbl.text = Loc.pick("✓ Đã rải ngẫu nhiên %d bẫy cảm biến!", "✓ Randomly armed %d sensor traps!") % _planned_traps.size()
	_refresh_all()

func _commit_traps_to_board() -> void:
	if _planned_traps.is_empty():
		_board["plannedTraps"] = []
		_board["skillUsed"] = false
	else:
		CommanderSkills.use_trapper_skill(_board, _planned_traps)

func _on_ready_pressed() -> void:
	if not BoardEngine.are_all_units_placed(_board):
		return
	if String(_board.get("commanderId", "")) == "TRAPPER":
		_trap_mode = false
		if _planned_traps.is_empty():
			_auto_pick_traps()
		else:
			_commit_traps_to_board()

	if GameState.game_mode == GameConstants.MODE_PVE_AI:
		GameState.boards[0] = _board
		GameState.boards[1] = TacticalAI.setup_ai_board(GameState.commanders[1], null, GameState.selected_map_id, GameState.map_seed, 1)
		GameState.apply_planned_traps_for_match()
		GameState.current_turn = randi() % 2
		GameState.go_to_scene(GameConstants.SCENE_BATTLE)

	elif GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		GameState.boards[_player_idx] = _board
		if _player_idx == 0:
			GameState.active_setup_player = 1
			GameState.go_to_scene(GameConstants.SCENE_DEPLOY)
		else:
			GameState.apply_planned_traps_for_match()
			GameState.current_turn = randi() % 2
			GameState.go_to_scene(GameConstants.SCENE_BATTLE)

	elif GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		if not NetworkManager.send_message("SUBMIT_FLEET", {"board": _board}):
			_status_lbl.text = Loc.pick("⚠ Mất kết nối máy chủ — không thể gửi đội hình!", "⚠ Disconnected from server — unable to submit fleet!")
			return
		_waiting_online = true
		_waiting_overlay.visible = true
		_ready_btn.disabled = true

func _on_net_disconnected() -> void:
	_waiting_online = false
	_waiting_overlay.visible = false
	_status_lbl.text = Loc.pick("⚠ Đã mất kết nối tới máy chủ!", "⚠ Disconnected from server!")
	_refresh_all()

func _on_net_message(msg_type: String, payload: Dictionary) -> void:
	if msg_type == "BATTLE_START":
		AudioManager.play_sfx("match_found", 1.0, -3.0)
		var my_idx := int(payload.get("playerIndex", GameState.online_player_index))
		GameState.online_player_index = my_idx
		GameState.current_turn = int(payload.get("currentTurn", 0))
		if payload.has("mapId"):
			GameState.set_selected_map(String(payload.get("mapId", GameState.selected_map_id)), int(payload.get("mapSeed", GameState.map_seed)))
		GameState.boards[my_idx] = BoardEngine.normalize_board(payload.get("myBoard", {}))
		GameState.boards[1 - my_idx] = BoardEngine.normalize_board(payload.get("enemyBoard", {}))
		GameState.go_to_scene(GameConstants.SCENE_BATTLE)
	elif msg_type == "OPPONENT_LEFT":
		_waiting_online = false
		_waiting_overlay.visible = false
		_status_lbl.text = Loc.pick("⚠ Đối phương đã rời trận!", "⚠ Opponent left the match!")
		_refresh_all()
