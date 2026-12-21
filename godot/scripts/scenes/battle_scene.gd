extends Node

var _stage: DioramaStage3D
var _selected_ammo: String = GameConstants.AMMO_STANDARD
var _skill_mode: String = "" # "", "SONAR", "EVAC_PICK", "EVAC_PLACE"
var _evac_unit_id: String = ""
var _evac_orientation: String = "H"
var _busy: bool = false
var _hover_enemy_cell: Vector2i = Vector2i(-1, -1)
var _hover_allied_cell: Vector2i = Vector2i(-1, -1)
var _optimistic_pending: bool = false
var _optimistic_sent_ms: int = 0
var _optimistic_cell: Vector2i = Vector2i(-1, -1)
var _online_busy_since_ms: int = 0

const TURN_TIME_LIMIT := 15.0
const QUICK_CHAT_LINES := [
	"🫡 Hay lắm!",
	"🔥 Căng đấy!",
	"😅 Hú hồn!",
	"🎯 Trúng phóc!",
	"😎 Quá dễ!",
	"🏆 GG!",
	"😤 Không phụt!",
	"😏 Yếu vậy sao?",
	"😱 Ôi bạn ơi!"
]
var _turn_time_left: float = TURN_TIME_LIMIT
var _last_tick_sec: int = 6
var _turn_stopwatch: StopwatchWidget
var _enemy_dots_lbl: Label
var _enemy_dots_timer: float = 0.0
var _match_ended: bool = false
var _exiting: bool = false
var _coin_toss_active: bool = false
var _ui_root: Control
var _chat_popup: PanelContainer
var _allied_chat_bubble: PanelContainer
var _allied_chat_lbl: Label
var _allied_chat_tween: Tween = null
var _enemy_chat_bubble: PanelContainer
var _enemy_chat_lbl: Label
var _enemy_chat_tween: Tween = null
var _last_chat_sent_ms: int = 0

# UI refs
var _turn_lbl: Label
var _allied_hp_lbl: Label
var _enemy_hp_lbl: Label
var _allied_hp_bar: FleetHealthBar
var _enemy_hp_bar: FleetHealthBar
var _last_hud_viewer_idx: int = -1
var _allied_name_lbl: Label
var _enemy_name_lbl: Label
var _allied_portrait: TextureRect
var _enemy_portrait: TextureRect
var _fog_banner: Label

var _ammo_btns: Dictionary = {}
var _flare_btn: Button
var _skill_btn: Button
var _event_banner: PanelContainer
var _event_banner_lbl: Label
var _event_banner_tween: Tween = null
var _hit_streaks: Array[int] = [0, 0]
var _allied_streak_lbl: Label
var _enemy_streak_lbl: Label
var _allied_streak_tween: Tween = null
var _enemy_streak_tween: Tween = null
var _privacy_overlay: PanelContainer
var _privacy_lbl: Label

func _ready() -> void:
	AudioManager.play_bgm("battle")
	_stage = DioramaStage3D.new()
	add_child(_stage)
	_stage.setup_layout(DioramaStage3D.StageLayout.DUAL_BATTLE)

	_build_ui()
	_reset_turn_timer()
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		NetworkManager.message_received.connect(_on_net_message)

	# Hide Local PvP ships behind privacy screen until opening coin toss finishes
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		_privacy_lbl.text = "CHUYỂN MÁY CHO NGƯỜI CHƠI %d" % (GameState.current_turn + 1)
		_privacy_overlay.visible = true
	_sync_view()
	_play_opening_coin_toss()

func _play_opening_coin_toss() -> void:
	_coin_toss_active = true
	_busy = true

	var front_idx := 0 if GameState.game_mode == GameConstants.MODE_LOCAL_PVP else GameState.get_my_index()
	var back_idx := 1 - front_idx
	var front_cmd_id := String(GameState.boards[front_idx].get("commanderId", GameState.commanders[front_idx]))
	var back_cmd_id := String(GameState.boards[back_idx].get("commanderId", GameState.commanders[back_idx]))

	var front_lbl := "BẠN"
	var back_lbl := "ĐỐI PHƯƠNG"
	var front_wins := true
	var res_text := ""
	var res_col := ThemeHelper.COL_CYAN

	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		front_lbl = "P1"
		back_lbl = "P2"
		front_wins = GameState.current_turn == 0
		res_text = "NGƯỜI CHƠI 1 ĐI TRƯỚC!" if front_wins else "NGƯỜI CHƠI 2 ĐI TRƯỚC!"
		res_col = ThemeHelper.COL_CYAN if front_wins else ThemeHelper.COL_AMBER
	else:
		front_wins = GameState.current_turn == front_idx
		if front_wins:
			res_text = "BẠN ĐI TRƯỚC!"
			res_col = ThemeHelper.COL_CYAN
		else:
			res_text = "ĐỐI PHƯƠNG ĐI TRƯỚC!"
			res_col = ThemeHelper.COL_CRIMSON

	var coin := CoinTossWidget.new()
	_ui_root.add_child(coin)
	coin.play_toss(front_cmd_id, back_cmd_id, front_lbl, back_lbl, front_wins, res_text, res_col)
	await coin.toss_finished
	if _exiting or not is_inside_tree():
		return

	_coin_toss_active = false
	_reset_turn_timer()
	_sync_view()

	var en_b: Dictionary = GameState.boards[_enemy_idx()]
	var triggered_count := 0
	for row in en_b.get("cells", []):
		for c in row:
			if bool(c.get("trapTriggered", false)) and not bool(c.get("isShot", false)):
				triggered_count += 1
	if triggered_count > 0:
		_show_event_banner("★ BẪY CẢM BIẾN: Phát hiện %d ô đơn vị địch đã giẫm bẫy!" % triggered_count, ThemeHelper.COL_AMBER, 4.0)

	if GameState.game_mode == GameConstants.MODE_PVE_AI and GameState.current_turn == 1:
		await _run_ai_turn()
	else:
		_busy = false
		_sync_hud()

func _exit_tree() -> void:
	_exiting = true
	AudioManager.stop_countdown_tick()
	if NetworkManager.message_received.is_connected(_on_net_message):
		NetworkManager.message_received.disconnect(_on_net_message)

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

func _process(delta: float) -> void:
	if _match_ended or _coin_toss_active or _turn_stopwatch == null:
		AudioManager.stop_countdown_tick()
		return
	# Safety watchdog: never let an unacknowledged online packet freeze the player forever
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP and _busy and _online_busy_since_ms > 0:
		if Time.get_ticks_msec() - _online_busy_since_ms > 6000:
			_busy = false
			_optimistic_pending = false
			_online_busy_since_ms = 0
			_show_event_banner("⚠ Máy chủ không phản hồi kịp — đã mở khóa điều khiển!", ThemeHelper.COL_CRIMSON, 3.0)
			_sync_hud()
	if _is_enemy_turn_visual():
		AudioManager.stop_countdown_tick()
		_turn_stopwatch.visible = false
		if _enemy_dots_lbl != null:
			_enemy_dots_lbl.visible = true
			_enemy_dots_timer += delta
			var dot_count := int(floor(_enemy_dots_timer / 0.38)) % 3 + 1
			_enemy_dots_lbl.text = ".".repeat(dot_count)
	else:
		_turn_stopwatch.visible = true
		if _enemy_dots_lbl != null:
			_enemy_dots_lbl.visible = false
			_enemy_dots_timer = 0.0
		if _is_my_turn():
			_turn_time_left = maxf(0.0, _turn_time_left - delta)
			_update_timer_label()
			if _turn_time_left > 0.0 and _turn_time_left <= 5.0:
				AudioManager.start_countdown_tick()
			else:
				AudioManager.stop_countdown_tick()
			if _turn_time_left <= 0.0:
				AudioManager.stop_countdown_tick()
				_on_turn_timeout()
		else:
			AudioManager.stop_countdown_tick()
			_update_timer_label()

func _is_enemy_turn_visual() -> bool:
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		return false
	return GameState.current_turn != GameState.get_my_index()

func _reset_turn_timer() -> void:
	_turn_time_left = TURN_TIME_LIMIT
	_last_tick_sec = 6
	_update_timer_label()

func _update_timer_label() -> void:
	if _turn_stopwatch == null:
		return
	_turn_stopwatch.set_timer_state(_turn_time_left, TURN_TIME_LIMIT, _is_my_turn())

func _on_turn_timeout() -> void:
	if _busy or _match_ended:
		return
	_skill_mode = ""
	_evac_unit_id = ""
	_stage.allied_board.clear_hover()
	_stage.enemy_board.clear_hover()

	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		_busy = true
		_show_event_banner("⏳ HẾT GIỜ 15 GIÂY — CHUYỂN LƯỢT!", ThemeHelper.COL_CRIMSON, 3.0)
		NetworkManager.send_message("TURN_TIMEOUT", {})
		return

	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	var my_board: Dictionary = GameState.boards[v_idx]
	if int(my_board.get("fogTurnsRemaining", 0)) > 0:
		my_board["fogTurnsRemaining"] = maxi(0, int(my_board["fogTurnsRemaining"]) - 1)

	_show_event_banner("⏳ HẾT GIỜ 15 GIÂY — MẤT LƯỢT BẮN!", ThemeHelper.COL_CRIMSON, 3.2)
	_hit_streaks[v_idx] = 0
	_update_streak_badges(-1)
	GameState.current_turn = e_idx
	_reset_turn_timer()

	if GameState.game_mode == GameConstants.MODE_PVE_AI:
		_busy = true
		_sync_hud()
		await _run_ai_turn()
	elif GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		_busy = false
		_privacy_lbl.text = "HẾT GIỜ! CHUYỂN MÁY CHO NGƯỜI CHƠI %d" % (e_idx + 1)
		_privacy_overlay.visible = true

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
	_ui_root = root

	# TOP HUD BAR
	var top_bar := PanelContainer.new()
	top_bar.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.90), ThemeHelper.COL_BRASS, 10, 2))
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 14
	top_bar.offset_right = -14
	top_bar.offset_top = 10
	top_bar.offset_bottom = 82
	root.add_child(top_bar)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 14)
	top_bar.add_child(th)

	# Allied Info (Left)
	var allied_frame := ThemeHelper.make_avatar_frame("", ThemeHelper.COL_CYAN, Vector2(56, 56))
	allied_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_allied_portrait = allied_frame.get_node("PortraitTex") as TextureRect
	th.add_child(allied_frame)

	var av := VBoxContainer.new()
	av.custom_minimum_size = Vector2(216, 0)
	av.alignment = BoxContainer.ALIGNMENT_CENTER
	av.add_theme_constant_override("separation", 6)
	th.add_child(av)
	var a_hdr := HBoxContainer.new()
	a_hdr.add_theme_constant_override("separation", 8)
	av.add_child(a_hdr)
	_allied_name_lbl = ThemeHelper.make_label("HẠM ĐỘI TA", 15, ThemeHelper.COL_CYAN)
	_allied_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a_hdr.add_child(_allied_name_lbl)
	_allied_hp_lbl = ThemeHelper.make_label("22 / 22", 14, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	a_hdr.add_child(_allied_hp_lbl)
	_allied_hp_bar = FleetHealthBar.new()
	_allied_hp_bar.configure(false, 22)
	_allied_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	av.add_child(_allied_hp_bar)

	# Center Turn Indicator & Stopwatch (vertically centered cleanly)
	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	th.add_child(cv)
	var turn_row := HBoxContainer.new()
	turn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	turn_row.add_theme_constant_override("separation", 14)
	cv.add_child(turn_row)
	_turn_lbl = ThemeHelper.make_label("LƯỢT CỦA BẠN", 21, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	turn_row.add_child(_turn_lbl)
	_enemy_dots_lbl = ThemeHelper.make_label("...", 21, ThemeHelper.COL_CRIMSON, HORIZONTAL_ALIGNMENT_LEFT)
	_enemy_dots_lbl.custom_minimum_size = Vector2(28, 0)
	_enemy_dots_lbl.visible = false
	turn_row.add_child(_enemy_dots_lbl)
	_turn_stopwatch = StopwatchWidget.new()
	_turn_stopwatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	turn_row.add_child(_turn_stopwatch)

	# Enemy Info (Right)
	var ev := VBoxContainer.new()
	ev.custom_minimum_size = Vector2(216, 0)
	ev.alignment = BoxContainer.ALIGNMENT_CENTER
	ev.add_theme_constant_override("separation", 6)
	th.add_child(ev)
	var e_hdr := HBoxContainer.new()
	e_hdr.add_theme_constant_override("separation", 8)
	ev.add_child(e_hdr)
	_enemy_hp_lbl = ThemeHelper.make_label("22 / 22", 14, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	e_hdr.add_child(_enemy_hp_lbl)
	_enemy_name_lbl = ThemeHelper.make_label("HẠM ĐỘI ĐỊCH", 15, ThemeHelper.COL_CRIMSON, HORIZONTAL_ALIGNMENT_RIGHT)
	_enemy_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e_hdr.add_child(_enemy_name_lbl)
	_enemy_hp_bar = FleetHealthBar.new()
	_enemy_hp_bar.configure(true, 22)
	_enemy_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev.add_child(_enemy_hp_bar)

	var enemy_frame := ThemeHelper.make_avatar_frame("", ThemeHelper.COL_CRIMSON, Vector2(56, 56))
	enemy_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_enemy_portrait = enemy_frame.get_node("PortraitTex") as TextureRect
	th.add_child(enemy_frame)

	var menu_btn := Button.new()
	menu_btn.text = "✕"
	menu_btn.custom_minimum_size = Vector2(38, 38)
	menu_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ThemeHelper.style_button(menu_btn, ThemeHelper.COL_CRIMSON, false)
	menu_btn.pressed.connect(func() -> void:
		NetworkManager.disconnect_from_server(false)
		GameState.go_to_scene("res://scenes/menu_scene.tscn")
	)
	th.add_child(menu_btn)

	# Floating Hit-Streak Callouts (positioned above each board, rising from below & fading out)
	_allied_streak_lbl = ThemeHelper.make_title_label("", 20, ThemeHelper.COL_AMBER)
	_allied_streak_lbl.visible = false
	_allied_streak_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_allied_streak_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_allied_streak_lbl.size = Vector2(420, 36)
	root.add_child(_allied_streak_lbl)

	_enemy_streak_lbl = ThemeHelper.make_title_label("", 20, ThemeHelper.COL_CRIMSON)
	_enemy_streak_lbl.visible = false
	_enemy_streak_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_streak_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_enemy_streak_lbl.size = Vector2(420, 36)
	root.add_child(_enemy_streak_lbl)

	# Fog warning pill
	_fog_banner = ThemeHelper.make_label("", 15, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_fog_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_fog_banner.offset_left = -240
	_fog_banner.offset_right = 240
	_fog_banner.offset_top = 86
	_fog_banner.offset_bottom = 110
	root.add_child(_fog_banner)

	# Event Toast Banner (for Command Base Skill Recovery & Flare Recon results)
	_event_banner = PanelContainer.new()
	_event_banner.visible = false
	_event_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_banner.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.06, 0.12, 0.22, 0.95), ThemeHelper.COL_AMBER, 10, 2))
	_event_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_event_banner.offset_left = -360
	_event_banner.offset_right = 360
	_event_banner.offset_top = 114
	_event_banner.offset_bottom = 158
	root.add_child(_event_banner)

	_event_banner_lbl = ThemeHelper.make_label("", 16, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_event_banner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_event_banner.add_child(_event_banner_lbl)

	# BOTTOM TACTICAL ARSENAL & SKILL BAR
	var bot_bar := PanelContainer.new()
	bot_bar.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.92), ThemeHelper.COL_BRASS, 12, 2))
	bot_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bot_bar.offset_left = -595
	bot_bar.offset_right = 595
	bot_bar.offset_top = -82
	bot_bar.offset_bottom = -12
	root.add_child(bot_bar)

	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_bar.add_child(bh)

	var ammo_icons := {
		GameConstants.AMMO_STANDARD: 0,
		GameConstants.AMMO_CLUSTER: 1,
		GameConstants.AMMO_RICOCHET: 2
	}
	for ammo_id in [GameConstants.AMMO_STANDARD, GameConstants.AMMO_CLUSTER, GameConstants.AMMO_RICOCHET]:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(185, 50)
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

	_flare_btn = Button.new()
	_flare_btn.custom_minimum_size = Vector2(215, 50)
	_flare_btn.add_theme_font_size_override("font_size", 14)
	_flare_btn.expand_icon = true
	_flare_btn.icon = ThemeHelper.get_arsenal_icon(4)
	_flare_btn.pressed.connect(_on_flare_button_pressed)
	bh.add_child(_flare_btn)

	_skill_btn = Button.new()
	_skill_btn.custom_minimum_size = Vector2(245, 50)
	_skill_btn.add_theme_font_size_override("font_size", 14)
	_skill_btn.expand_icon = true
	_skill_btn.icon = ThemeHelper.get_arsenal_icon(3)
	_skill_btn.pressed.connect(_on_skill_button_pressed)
	bh.add_child(_skill_btn)

	# Quick Chat / Exclamations Toggle Button
	var chat_btn := Button.new()
	chat_btn.text = "💬"
	chat_btn.tooltip_text = "Câu chat nhanh"
	chat_btn.custom_minimum_size = Vector2(50, 50)
	chat_btn.add_theme_font_size_override("font_size", 20)
	ThemeHelper.style_button(chat_btn, ThemeHelper.COL_BRASS, false)
	chat_btn.pressed.connect(func() -> void:
		if _chat_popup != null:
			_chat_popup.visible = not _chat_popup.visible
	)
	bh.add_child(chat_btn)

	# Quick Chat Popup Menu (3x3 grid floating cleanly above bottom right of arsenal bar)
	_chat_popup = PanelContainer.new()
	_chat_popup.visible = false
	_chat_popup.z_index = 25
	_chat_popup.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.04, 0.08, 0.14, 0.96), ThemeHelper.COL_BRASS, 10, 2))
	_chat_popup.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_chat_popup.offset_left = 70
	_chat_popup.offset_right = 540
	_chat_popup.offset_top = -234
	_chat_popup.offset_bottom = -90
	root.add_child(_chat_popup)

	var chat_grid := GridContainer.new()
	chat_grid.columns = 3
	chat_grid.add_theme_constant_override("h_separation", 8)
	chat_grid.add_theme_constant_override("v_separation", 8)
	_chat_popup.add_child(chat_grid)

	for line in QUICK_CHAT_LINES:
		var qbtn := Button.new()
		qbtn.text = line
		qbtn.custom_minimum_size = Vector2(142, 36)
		qbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qbtn.add_theme_font_size_override("font_size", 13)
		ThemeHelper.style_button(qbtn, ThemeHelper.COL_CYAN, false)
		qbtn.pressed.connect(_on_quick_chat_selected.bind(line))
		chat_grid.add_child(qbtn)

	# Speech bubbles beside Allied (left) & Enemy (right) commander avatars
	_allied_chat_bubble = PanelContainer.new()
	_allied_chat_bubble.visible = false
	_allied_chat_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_allied_chat_bubble.z_index = 24
	_allied_chat_bubble.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.12, 0.20, 0.95), ThemeHelper.COL_CYAN, 10, 2))
	_allied_chat_bubble.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_allied_chat_bubble.offset_left = 20
	_allied_chat_bubble.offset_right = 270
	_allied_chat_bubble.offset_top = 92
	_allied_chat_bubble.offset_bottom = 136
	root.add_child(_allied_chat_bubble)
	_allied_chat_lbl = ThemeHelper.make_label("", 15, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_allied_chat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_allied_chat_bubble.add_child(_allied_chat_lbl)

	_enemy_chat_bubble = PanelContainer.new()
	_enemy_chat_bubble.visible = false
	_enemy_chat_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_chat_bubble.z_index = 24
	_enemy_chat_bubble.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.18, 0.06, 0.09, 0.95), ThemeHelper.COL_CRIMSON, 10, 2))
	_enemy_chat_bubble.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_enemy_chat_bubble.offset_left = -270
	_enemy_chat_bubble.offset_right = -20
	_enemy_chat_bubble.offset_top = 92
	_enemy_chat_bubble.offset_bottom = 136
	root.add_child(_enemy_chat_bubble)
	_enemy_chat_lbl = ThemeHelper.make_label("", 15, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_enemy_chat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_chat_bubble.add_child(_enemy_chat_lbl)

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
		_reset_turn_timer()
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

	var viewer_changed := _last_hud_viewer_idx != v_idx
	_last_hud_viewer_idx = v_idx

	var my_hp := BoardEngine.get_remaining_real_cells(my_board)
	var en_hp := BoardEngine.get_remaining_real_cells(en_board)
	_allied_hp_lbl.text = "%d / 22" % my_hp
	_allied_hp_lbl.add_theme_color_override("font_color",
		ThemeHelper.COL_CRIMSON if my_hp <= 5 else (ThemeHelper.COL_AMBER if my_hp <= 11 else ThemeHelper.COL_TEXT))
	_enemy_hp_lbl.text = "%d / 22" % en_hp
	_enemy_hp_lbl.add_theme_color_override("font_color",
		ThemeHelper.COL_AMBER if en_hp <= 5 else ThemeHelper.COL_TEXT)
	if _allied_hp_bar != null:
		_allied_hp_bar.set_hp(my_hp, viewer_changed)
	if _enemy_hp_bar != null:
		_enemy_hp_bar.set_hp(en_hp, viewer_changed)
	if viewer_changed:
		_update_streak_badges(-1)

	var fog_left := int(my_board.get("fogTurnsRemaining", 0))
	_fog_banner.text = "☁ SƯƠNG MÙ BẮC CỰC CHE PHỦ RADAR (%d LƯỢT)" % fog_left if fog_left > 0 else ""

	var my_turn := _is_my_turn()
	var enemy_turn_vis := _is_enemy_turn_visual()
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		_turn_lbl.text = "⚔ LƯỢT NGƯỜI CHƠI %d (%s)" % [v_idx + 1, my_cmd["name"]]
		_turn_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)
	elif not enemy_turn_vis:
		_turn_lbl.text = "⚔ LƯỢT CỦA BẠN"
		_turn_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)
	else:
		_turn_lbl.text = "⏳ ĐỐI THỦ ĐANG TÍNH TOÁN"
		_turn_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)

	if _turn_stopwatch != null:
		_turn_stopwatch.visible = not enemy_turn_vis
	if _enemy_dots_lbl != null:
		_enemy_dots_lbl.visible = enemy_turn_vis

	if _stage != null:
		var focus_enemy := (not enemy_turn_vis) and _skill_mode != "EVAC_PICK" and _skill_mode != "EVAC_PLACE"
		_stage.set_turn_focus(focus_enemy, viewer_changed)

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

	# Universal Flare Recon 3x3 button (blocked while under thick Arctic Fog)
	var flare_charges := int(my_board["ammo"].get("FLARE", 0))
	var flare_blocked_by_fog := fog_left > 0
	if flare_blocked_by_fog and _skill_mode == "FLARE":
		_skill_mode = ""
	_flare_btn.disabled = (not my_turn) or flare_blocked_by_fog or (flare_charges <= 0 and _skill_mode != "FLARE")
	if flare_blocked_by_fog:
		_flare_btn.text = "☁ Pháo Sáng (Bị Mù)"
		ThemeHelper.style_button(_flare_btn, ThemeHelper.COL_TEXT_DIM, false)
	elif _skill_mode == "FLARE":
		_flare_btn.text = "✕ HỦY PHÁO SÁNG"
		ThemeHelper.style_button(_flare_btn, Color("#FACC15"), true)
	else:
		_flare_btn.text = "Pháo Sáng 3x3 [%d]" % flare_charges
		ThemeHelper.style_button(_flare_btn, Color("#FACC15"), false)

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

func _show_event_banner(text: String, accent: Color = ThemeHelper.COL_AMBER, duration: float = 4.2) -> void:
	if _event_banner == null or _event_banner_lbl == null:
		return
	if _event_banner_tween != null and _event_banner_tween.is_valid():
		_event_banner_tween.kill()
	_event_banner.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.10, 0.18, 0.96), accent, 10, 2))
	_event_banner_lbl.text = text
	_event_banner_lbl.add_theme_color_override("font_color", accent)
	_event_banner.modulate = Color(1, 1, 1, 1)
	_event_banner.visible = true
	_event_banner_tween = create_tween()
	_event_banner_tween.tween_interval(duration)
	_event_banner_tween.tween_property(_event_banner, "modulate:a", 0.0, 0.5)
	_event_banner_tween.tween_callback(func() -> void:
		_event_banner.visible = false
	)

func _get_skill_button_for_id(skill_id: String) -> Button:
	if skill_id == "CLUSTER":
		return _ammo_btns.get(GameConstants.AMMO_CLUSTER, null)
	if skill_id == "RICOCHET":
		return _ammo_btns.get(GameConstants.AMMO_RICOCHET, null)
	if skill_id == "FLARE":
		return _flare_btn
	if skill_id == "COMMANDER_SKILL":
		return _skill_btn
	return null

func _play_skill_restore_animation(skill_id: String, skill_label: String, is_mine: bool) -> void:
	if not is_mine or _ui_root == null:
		_show_event_banner("★ HẠ ĐÀI CHỈ HUY — ĐỐI PHƯƠNG HỒI PHỤC: %s!" % skill_label.to_upper(), ThemeHelper.COL_AMBER, 4.2)
		return

	var target_btn := _get_skill_button_for_id(skill_id)
	if target_btn == null or not is_instance_valid(target_btn):
		_show_event_banner("★ HẠ ĐÀI CHỈ HUY — BẠN HỒI PHỤC: %s!" % skill_label.to_upper(), ThemeHelper.COL_CYAN, 4.2)
		_sync_hud()
		return

	# 1. Spawn glowing floating notification pill near upper-center of viewport
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.06, 0.14, 0.24, 0.96), Color("#FFD166"), 12, 2))
	var lbl := ThemeHelper.make_label("★ HẠ ĐÀI CHỈ HUY — HỒI PHỤC: %s!" % skill_label.to_upper(), 18, Color("#FFE66D"), HORIZONTAL_ALIGNMENT_CENTER)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(lbl)
	_ui_root.add_child(pill)

	# Wait 1 frame so pill computes its true layout size before centering & animating
	await get_tree().process_frame
	if not is_instance_valid(pill) or not is_instance_valid(target_btn):
		return

	var vp_size := _ui_root.get_viewport_rect().size
	var psize := pill.size
	pill.pivot_offset = psize * 0.5
	pill.global_position = Vector2((vp_size.x - psize.x) * 0.5, 132.0)
	pill.scale = Vector2(0.75, 0.75)
	pill.modulate = Color(1.0, 1.0, 1.0, 0.0)

	# Pop in & hold briefly so player reads the restored skill clearly
	var tw_in := create_tween()
	tw_in.set_parallel(true)
	tw_in.tween_property(pill, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_in.tween_property(pill, "modulate:a", 1.0, 0.18)
	await tw_in.finished
	if not await _wait_sec(0.82):
		if is_instance_valid(pill):
			pill.queue_free()
		return

	if not is_instance_valid(pill) or not is_instance_valid(target_btn):
		return

	# 2. Shrink & fly the notification text directly into the target skill button!
	var btn_rect := target_btn.get_global_rect()
	var btn_center := btn_rect.position + btn_rect.size * 0.5
	var target_pos := btn_center - psize * 0.5

	var tw_fly := create_tween()
	tw_fly.set_parallel(true)
	tw_fly.tween_property(pill, "global_position", target_pos, 0.46).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw_fly.tween_property(pill, "scale", Vector2(0.16, 0.16), 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw_fly.tween_property(pill, "modulate:a", 0.25, 0.46).set_ease(Tween.EASE_IN)
	await tw_fly.finished
	if is_instance_valid(pill):
		pill.queue_free()

	# 3. Impact on button: update HUD count & flash the skill slot brightly!
	_sync_hud()
	AudioManager.play_sfx("victory", 1.55, -10.0)
	if not is_instance_valid(target_btn):
		return

	target_btn.pivot_offset = target_btn.size * 0.5
	target_btn.modulate = Color(2.2, 2.1, 1.6, 1.0)
	var tw_btn := create_tween()
	tw_btn.set_parallel(true)
	tw_btn.tween_property(target_btn, "scale", Vector2(1.16, 1.16), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_btn.tween_property(target_btn, "modulate", Color.WHITE, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_btn.chain().tween_property(target_btn, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	# Expanding bright golden-cyan flash halo around the skill button
	var flash := Panel.new()
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(1.0, 0.94, 0.65, 0.78)
	fsb.border_color = Color("#00F5D4")
	fsb.set_border_width_all(3)
	fsb.set_corner_radius_all(10)
	flash.add_theme_stylebox_override("panel", fsb)
	flash.size = btn_rect.size
	flash.pivot_offset = btn_rect.size * 0.5
	flash.global_position = btn_rect.position
	_ui_root.add_child(flash)

	var tw_f := create_tween()
	tw_f.set_parallel(true)
	tw_f.tween_property(flash, "scale", Vector2(1.32, 1.48), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_f.tween_property(flash, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_OUT)
	tw_f.chain().tween_callback(flash.queue_free)

func _on_flare_button_pressed() -> void:
	if not _is_my_turn():
		return
	var my_board: Dictionary = GameState.boards[_viewer_idx()]
	if _skill_mode == "FLARE":
		_skill_mode = ""
		_stage.enemy_board.clear_hover()
		_sync_hud()
		return
	if int(my_board["ammo"].get("FLARE", 0)) <= 0:
		return
	_skill_mode = "FLARE"
	_evac_unit_id = ""
	_show_event_banner("★ PHÁO SÁNG 3x3: Click vùng biển địch để soi!", ThemeHelper.COL_AMBER, 2.6)
	_sync_hud()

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
		_sync_hud()
		return

	if cid == "FOG":
		_execute_skill("FOG", {})
	elif cid == "SONAR":
		_skill_mode = "SONAR"
		_show_event_banner("📡 QUÉT SONAR: Click vùng biển địch để quét 3x3!", ThemeHelper.COL_CYAN, 2.6)
		_sync_hud()
	elif cid == "EVACUATOR":
		_skill_mode = "EVAC_PICK"
		_evac_unit_id = ""
		_show_event_banner("⚓ DI TẢN: Click tàu chưa chìm bên trái để di dời!", ThemeHelper.COL_AMBER, 2.8)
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

		if _skill_mode == "FLARE":
			var ec := _stage.raycast_board_cell(event.position, _stage.enemy_board)
			if ec.x >= 0 and ec.y >= 0:
				_execute_skill("FLARE", {"x": ec.x, "y": ec.y})
			return

		if _skill_mode == "EVAC_PICK":
			var ac := _stage.raycast_board_cell(event.position, _stage.allied_board)
			if ac.x >= 0 and ac.y >= 0:
				var my_board: Dictionary = GameState.boards[_viewer_idx()]
				var uid = my_board["cells"][ac.y][ac.x].get("unitId", null)
				if uid != null and String(uid) != "":
					var unit := BoardEngine.find_unit(my_board, String(uid))
					if not unit.is_empty() and not bool(unit.get("isSunk", false)):
						_evac_unit_id = String(uid)
						_evac_orientation = String(unit.get("orientation", "H"))
						_skill_mode = "EVAC_PLACE"
						_show_event_banner("⚓ Di dời %s — Click ô trống bên trái ([R] xoay)!" % unit["shortName"], ThemeHelper.COL_AMBER, 2.8)
						_update_hovers()
					else:
						_show_event_banner("⚠ Tàu này đã bị đánh chìm, không thể di tản!", ThemeHelper.COL_CRIMSON, 2.4)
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
		_stage.allied_board.show_hover_cells([ {"x": _hover_allied_cell.x, "y": _hover_allied_cell.y}], ThemeHelper.COL_CYAN)
		return

	if _hover_enemy_cell.x >= 0 and _hover_enemy_cell.y >= 0:
		var active_mode := _skill_mode if (_skill_mode == "SONAR" or _skill_mode == "FLARE") else _selected_ammo
		var col := Color("#00F5D4")
		if active_mode == "SONAR":
			col = Color("#FFE66D")
		elif active_mode == "FLARE":
			col = Color("#FACC15")
		elif active_mode == GameConstants.AMMO_CLUSTER:
			col = Color("#FF6B35")
		elif active_mode == GameConstants.AMMO_RICOCHET:
			col = Color("#FFE66D")
		_stage.enemy_board.show_target_reticle(_hover_enemy_cell.x, _hover_enemy_cell.y, active_mode, col)

func _execute_skill(skill_type: String, params: Dictionary) -> void:
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		_skill_mode = ""
		_evac_unit_id = ""
		_stage.enemy_board.clear_hover()
		_stage.allied_board.clear_hover()
		if not NetworkManager.send_message("USE_SKILL", {"skillType": skill_type, "params": params}):
			_show_event_banner("⚠ Mất kết nối máy chủ — không thể dùng kỹ năng!", ThemeHelper.COL_CRIMSON, 2.8)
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
		res = CommanderSkills.use_fog_skill(GameState.boards[v_idx], GameState.boards[e_idx])
	elif skill_type == "SONAR":
		res = CommanderSkills.use_sonar_skill(GameState.boards[v_idx], GameState.boards[e_idx], int(params["x"]), int(params["y"]))
	elif skill_type == "FLARE":
		res = CommanderSkills.use_flare_skill(GameState.boards[v_idx], GameState.boards[e_idx], int(params["x"]), int(params["y"]))
	elif skill_type == "EVACUATOR":
		res = CommanderSkills.use_evacuator_skill(GameState.boards[v_idx], String(params["unitId"]), int(params["x"]), int(params["y"]), String(params["orientation"]))

	if not bool(res.get("valid", false)):
		_show_event_banner("⚠ " + String(res.get("reason", "Không thể dùng kỹ năng")), ThemeHelper.COL_CRIMSON, 2.4)
		return

	_skill_mode = ""
	_evac_unit_id = ""
	_busy = true
	await _play_skill_feedback(skill_type, res, true)
	_busy = false
	_sync_view()

func _play_skill_feedback(skill_type: String, res: Dictionary, by_me: bool) -> void:
	if skill_type == "FOG":
		AudioManager.play_commander_voice("FOG", "skill")
		AudioManager.play_sfx("smoke")
		_show_event_banner("☁ SƯƠNG MÙ KÍCH HOẠT — CHE DẤU VẾT & LÀM LỆCH ĐẠN ĐỊCH (2 LƯỢT)!" if by_me else "☁ ĐỊCH TUNG SƯƠNG MÙ — MẤT TẦM NHÌN & LỆCH ĐẠN (2 LƯỢT)!", ThemeHelper.COL_PURPLE, 3.2)
		if not await _wait_sec(0.50):
			return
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
				_show_event_banner("★ PHÁO SÁNG 3x3 [%s]: CÓ ĐỊCH TRONG KHU VỰC!" % GameConstants.coord_label(cx, cy), ThemeHelper.COL_CRIMSON, 3.6)
			else:
				_show_event_banner("★ PHÁO SÁNG 3x3 [%s]: KHÔNG CÓ ĐỊCH TRONG KHU VỰC!" % GameConstants.coord_label(cx, cy), ThemeHelper.COL_CYAN, 3.2)
		if not await _wait_sec(0.55):
			return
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
		var found: int = detected.size()
		if by_me:
			_show_event_banner("📡 QUÉT SONAR [%s]: Phát hiện %d ô mục tiêu!" % [GameConstants.coord_label(cx, cy), found], ThemeHelper.COL_CYAN, 3.0)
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
		_show_event_banner("⚓ ĐÃ DI TẢN THÀNH CÔNG!" if by_me else "⚓ Đối phương vừa kích hoạt Di Tản!", ThemeHelper.COL_AMBER, 2.6)
		if not await _wait_sec(0.50):
			return

func _fire_player_shot(x: int, y: int) -> void:
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		var en_board: Dictionary = GameState.boards[_enemy_idx()]
		var my_board: Dictionary = GameState.boards[_viewer_idx()]
		var under_fog := int(my_board.get("fogTurnsRemaining", 0)) > 0
		if not under_fog and (_selected_ammo == GameConstants.AMMO_STANDARD or _selected_ammo == GameConstants.AMMO_RICOCHET):
			if bool(en_board["cells"][y][x].get("isShot", false)):
				_show_event_banner("⚠ Ô này đã bị bắn trước đó!", ThemeHelper.COL_CRIMSON, 1.8)
				return
		elif _selected_ammo == GameConstants.AMMO_CLUSTER:
			if int(my_board["ammo"].get("CLUSTER", 0)) <= 0:
				_show_event_banner("⚠ Đã hết Tên Lửa 3x3!", ThemeHelper.COL_CRIMSON, 1.8)
				return
		_busy = true
		_online_busy_since_ms = Time.get_ticks_msec()
		_optimistic_sent_ms = Time.get_ticks_msec()
		_optimistic_cell = Vector2i(x, y)
		NetworkManager.send_message("FIRE_SHOT", {"ammoType": _selected_ammo, "x": x, "y": y})
		if under_fog or _selected_ammo == GameConstants.AMMO_RICOCHET:
			# Under Fog of War (deflected) or Splitting Torpedo (needs all 3 target coords), wait for server result
			_optimistic_pending = false
			return
		_optimistic_pending = true
		# Optimistic instant launch: fire sound + shell arc start immediately at 0ms while packet travels!
		AudioManager.play_sfx("cannon")
		var origin_w := _stage.allied_board.global_position + Vector3(0, 1.2, 0)
		var target_w := _stage.enemy_board.cell_to_world(x, y, 0.1)
		var shell_c: Color = GameConstants.AMMO_TYPES.get(_selected_ammo, GameConstants.AMMO_TYPES["STANDARD"])["color"]
		if _selected_ammo == GameConstants.AMMO_CLUSTER:
			_stage.spawn_missile_arc(origin_w, target_w, 0.56, false, false)
		else:
			_stage.spawn_projectile_arc(origin_w, target_w, shell_c, 0.36, false, false)
		return

	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	var shot_res := AmmoSystem.resolve_fire_shot(GameState.boards[v_idx], GameState.boards[e_idx], _selected_ammo, x, y)
	if not bool(shot_res.get("valid", false)):
		_show_event_banner("⚠ " + String(shot_res.get("reason", "Không thể bắn ô này")), ThemeHelper.COL_CRIMSON, 1.8)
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
		_reset_turn_timer()
		_sync_hud()
		return

	# Switch turn
	GameState.current_turn = e_idx
	_reset_turn_timer()
	if GameState.game_mode == GameConstants.MODE_PVE_AI:
		_sync_hud()
		await _run_ai_turn()
	elif GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		_busy = false
		_privacy_lbl.text = "CHUYỂN MÁY CHO NGƯỜI CHƠI %d" % (e_idx + 1)
		_privacy_overlay.visible = true

func _run_ai_turn() -> void:
	if not await _wait_sec(0.65):
		return
	var ai_board: Dictionary = GameState.boards[1]
	var pl_board: Dictionary = GameState.boards[0]

	var skill_dec := TacticalAI.choose_ai_skill_action(ai_board, pl_board)
	if not skill_dec.is_empty():
		var sres := TacticalAI.execute_ai_skill(ai_board, pl_board, skill_dec)
		if bool(sres.get("valid", false)):
			await _play_skill_feedback(String(skill_dec["skillType"]), sres, false)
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
	await _animate_shot_result(shot_res, false)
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

func _animate_shot_result(shot_res: Dictionary, fired_by_viewer: bool, used_optimistic: bool = false) -> void:
	if bool(shot_res.get("fogDeflected", false)):
		_show_event_banner("☁ SƯƠNG MÙ LÀM LỆCH ĐƯỜNG ĐẠN!" if fired_by_viewer else "☁ ĐẠN ĐỊCH BỊ SƯƠNG MÙ LÀM LỆCH!", ThemeHelper.COL_PURPLE, 2.4)
	var from_board := _stage.allied_board if fired_by_viewer else _stage.enemy_board
	var to_board := _stage.enemy_board if fired_by_viewer else _stage.allied_board
	var origin_world := from_board.global_position + Vector3(0, 1.2, 0)

	var ammo_type := String(shot_res.get("ammoType", GameConstants.AMMO_STANDARD))
	var shell_col: Color = GameConstants.AMMO_TYPES.get(ammo_type, GameConstants.AMMO_TYPES["STANDARD"])["color"]
	var impacts: Array = shot_res.get("impacts", [])

	if ammo_type == GameConstants.AMMO_RICOCHET:
		AudioManager.play_sfx("splash", 0.95, -4.0)
		var torpedo_targets: Array = []
		for imp in impacts:
			torpedo_targets.append({
				"pos": to_board.cell_to_world(int(imp["x"]), int(imp["y"]), 0.1),
				"is_hit": bool(imp.get("isHit", false))
			})
		_stage.spawn_torpedo_split_salvo(from_board.global_position, to_board.global_position, torpedo_targets)
		if not await _wait_sec(0.88):
			return
	elif used_optimistic:
		# Primary shell was already launched at click time — wait only the remaining flight time
		var elapsed := float(Time.get_ticks_msec() - _optimistic_sent_ms) / 1000.0
		var rem := maxf(0.0, (0.52 if ammo_type == GameConstants.AMMO_CLUSTER else 0.34) - elapsed)
		if rem > 0.01 and not await _wait_sec(rem):
			return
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
					return
			else:
				_stage.spawn_projectile_arc(origin_world, target_world, shell_col, 0.24, is_hit)
		if impacts.size() > 1:
			if not await _wait_sec(0.56 if ammo_type == GameConstants.AMMO_CLUSTER else 0.26):
				return
	elif ammo_type == GameConstants.AMMO_CLUSTER:
		for i in range(impacts.size()):
			var imp: Dictionary = impacts[i]
			var target_world := to_board.cell_to_world(int(imp["x"]), int(imp["y"]), 0.1)
			var is_hit := bool(imp.get("isHit", false))
			AudioManager.play_sfx("cannon", 1.32 + float(i) * 0.04, -7.0)
			_stage.spawn_missile_arc(origin_world, target_world, 0.58, is_hit)
			if i < impacts.size() - 1 and not await _wait_sec(0.065):
				return
		if not await _wait_sec(0.62):
			return
	else:
		AudioManager.play_sfx("cannon")
		for imp in impacts:
			var target_world := to_board.cell_to_world(int(imp["x"]), int(imp["y"]), 0.1)
			var is_hit := bool(imp.get("isHit", false))
			_stage.spawn_projectile_arc(origin_world, target_world, shell_col, 0.36, is_hit)
		if not await _wait_sec(0.42):
			return

	var sunk_units: Array = shot_res.get("sunkUnits", [])
	var decoys: Array = shot_res.get("revealedDecoys", [])

	# Ship hit recoil feedback on visible ships (deduplicated per unit)
	var recoiled_units: Dictionary = {}
	for imp in impacts:
		if bool(imp.get("isHit", false)) and imp.get("unitId", null) != null:
			var uid := String(imp["unitId"])
			if not recoiled_units.has(uid):
				recoiled_units[uid] = true
				to_board.play_unit_hit_recoil(uid)

	if not sunk_units.is_empty():
		AudioManager.play_sfx("sunk")
		_stage.add_camera_shake(0.55)
		_show_event_banner("💀 ĐÃ ĐÁNH CHÌM: %s!" % String(sunk_units[0].get("name", "Tàu địch")), ThemeHelper.COL_AMBER if fired_by_viewer else ThemeHelper.COL_CRIMSON, 2.8)
		var target_board_idx := _enemy_idx() if fired_by_viewer else _viewer_idx()
		var target_board_data: Dictionary = GameState.boards[target_board_idx]
		var target_cmd_id := String(target_board_data.get("commanderId", "SPLITTER"))
		# Reveal sunken ship (on enemy board too!), trigger chained explosions, dark smoke & sinking tilt animation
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
			_show_chat_bubble("🔥 Căng đấy!" if fired_by_viewer else "😎 Quá dễ!", false)
		if not await _wait_sec(0.98):
			return
		var restored = shot_res.get("restoredSkill", null)
		if restored is Dictionary and not restored.is_empty():
			var rid := String(restored.get("skillId", ""))
			var slabel := String(restored.get("skillLabel", "Kỹ năng"))
			_play_skill_restore_animation(rid, slabel, fired_by_viewer)
	elif not decoys.is_empty():
		AudioManager.play_sfx("smoke")
		_show_event_banner(
			"👻 BẮN HẠ THUYỀN MA MỒI NHỬ — BẠN BỊ MẤT LƯỢT!" if fired_by_viewer else "👻 ĐỊCH BẮN HẠ THUYỀN MA — ĐỐI PHƯƠNG MẤT LƯỢT!",
			ThemeHelper.COL_PURPLE,
			3.2
		)
	elif bool(shot_res.get("anyHit", false)):
		AudioManager.play_sfx("cannon", 0.8)
	else:
		AudioManager.play_sfx("splash")

	if not sunk_units.is_empty() and not decoys.is_empty():
		AudioManager.play_sfx("smoke")
		_show_event_banner(
			"👻 BẮN HẠ THUYỀN MA MỒI NHỬ — BẠN BỊ MẤT LƯỢT!" if fired_by_viewer else "👻 ĐỊCH BẮN HẠ THUYỀN MA — ĐỐI PHƯƠNG MẤT LƯỢT!",
			ThemeHelper.COL_PURPLE,
			3.2
		)

func _record_stats(shooter_idx: int, shot_res: Dictionary) -> void:
	GameState.match_stats["turnsPlayed"] = int(GameState.match_stats["turnsPlayed"]) + 1
	var impacts: Array = shot_res.get("impacts", [])
	GameState.match_stats["shotsFired"][shooter_idx] += impacts.size()
	for imp in impacts:
		if bool(imp.get("isHit", false)):
			GameState.match_stats["shotsHit"][shooter_idx] += 1
	var decoys: Array = shot_res.get("revealedDecoys", [])
	var phantom_triggered := not decoys.is_empty()
	if bool(shot_res.get("anyHit", false)) and not phantom_triggered:
		_hit_streaks[shooter_idx] += 1
		_hit_streaks[1 - shooter_idx] = 0
		var max_arr: Array = GameState.match_stats.get("maxStreak", [0, 0])
		if _hit_streaks[shooter_idx] > int(max_arr[shooter_idx]):
			max_arr[shooter_idx] = _hit_streaks[shooter_idx]
			GameState.match_stats["maxStreak"] = max_arr
	else:
		_hit_streaks[shooter_idx] = 0
	_update_streak_badges(shooter_idx)

func _update_streak_badges(pop_shooter_idx: int = -1) -> void:
	if _allied_streak_lbl == null or _enemy_streak_lbl == null:
		return
	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	_apply_streak_label(_allied_streak_lbl, _hit_streaks[v_idx], false, pop_shooter_idx == v_idx)
	_apply_streak_label(_enemy_streak_lbl, _hit_streaks[e_idx], true, pop_shooter_idx == e_idx)

func _apply_streak_label(lbl: Label, streak: int, is_enemy: bool, animate_pop: bool) -> void:
	var prev_tw: Tween = _enemy_streak_tween if is_enemy else _allied_streak_tween
	if streak < 2:
		if prev_tw != null and prev_tw.is_valid():
			prev_tw.kill()
		lbl.visible = false
		return
	if not animate_pop:
		return

	var col: Color
	var title: String
	if is_enemy:
		col = ThemeHelper.COL_CRIMSON
		if streak >= 9:
			title = "🏆 ĐỊCH %d× HUYỀN THOẠI!" % streak
		elif streak >= 7:
			title = "💥 ĐỊCH %d× KHÔNG THỂ CẢN PHÁ!" % streak
		elif streak >= 5:
			title = "⚡ ĐỊCH %d× ÁP ĐẢO!" % streak
		else:
			title = "🔥 ĐỊCH %d× TRÚNG LIÊN TIẾP" % streak
	else:
		if streak >= 9:
			col = Color("#FFD166")
			title = "🏆 %d× HUYỀN THOẠI HẢI CHIẾN!" % streak
		elif streak >= 7:
			col = Color("#E85D4A")
			title = "💥 %d× KHÔNG THỂ CẢN PHÁ!" % streak
		elif streak >= 5:
			col = ThemeHelper.COL_AMBER
			title = "⚡ %d× KHAI HỎA ÁP ĐẢO!" % streak
		else:
			col = ThemeHelper.COL_CYAN
			title = "🔥 %d× TRÚNG LIÊN TIẾP" % streak

	if prev_tw != null and prev_tw.is_valid():
		prev_tw.kill()

	# Position right above the target board where the player's eyes are focused
	var vp_size := get_viewport().get_visible_rect().size
	var target_board := _stage.allied_board if is_enemy else _stage.enemy_board
	var anchor_screen := Vector2(vp_size.x * (0.28 if is_enemy else 0.72), 132.0)
	if _stage != null and _stage.camera != null and target_board != null:
		var top_rim_world := target_board.global_position + Vector3(0.0, 0.35, -5.85)
		anchor_screen = _stage.camera.unproject_position(top_rim_world)
		anchor_screen.y = clampf(anchor_screen.y - 38.0, 96.0, vp_size.y * 0.45)

	var lbl_w := 420.0
	var lbl_h := 36.0
	var target_x := clampf(anchor_screen.x - lbl_w * 0.5, 16.0, maxf(16.0, vp_size.x - lbl_w - 16.0))
	var target_y := anchor_screen.y

	lbl.text = title
	lbl.add_theme_color_override("font_color", col)
	lbl.size = Vector2(lbl_w, lbl_h)
	lbl.pivot_offset = Vector2(lbl_w * 0.5, lbl_h * 0.5)
	lbl.position = Vector2(target_x, target_y + 38.0)
	lbl.scale = Vector2(0.86, 0.86)
	lbl.modulate.a = 0.0
	lbl.z_index = 20
	lbl.visible = true

	var tw := create_tween()
	if is_enemy:
		_enemy_streak_tween = tw
	else:
		_allied_streak_tween = tw

	# 1. Rise up from below + fade in + punchy scale pop (sequential default + .parallel() per stage)
	tw.tween_property(lbl, "position:y", target_y, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "scale", Vector2(1.12, 1.12), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# 2. Settle scale while gently drifting upward so player reads the streak clearly
	tw.tween_property(lbl, "position:y", target_y - 12.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# 3. Continue rising softly while fading out cleanly
	tw.tween_property(lbl, "position:y", target_y - 34.0, 0.60).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.60).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	tw.tween_callback(func() -> void:
		if is_instance_valid(lbl):
			lbl.visible = false
	)

func _finish_match(winner_idx: int) -> void:
	_match_ended = true
	_busy = true
	AudioManager.stop_countdown_tick()
	GameState.winner_index = winner_idx

	# End-game 3D board reveal: clear fog, lift dimming, and expose all remaining ships on both boards
	var v_idx := _viewer_idx()
	var e_idx := _enemy_idx()
	_stage.allied_board.clear_hover()
	_stage.enemy_board.clear_hover()
	_stage.allied_board.set_focus_dimmed(false, true)
	_stage.enemy_board.set_focus_dimmed(false, true)
	_stage.allied_board.sync_from_board(GameState.boards[v_idx], true, false)
	_stage.enemy_board.sync_from_board(GameState.boards[e_idx], true, false)

	var won := (winner_idx == v_idx)
	var banner_text: String
	var banner_col: Color
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		banner_text = "🏆 NGƯỜI CHƠI %d CHIẾN THẮNG! LẬT MỞ TOÀN BỘ SA BÀN!" % (winner_idx + 1)
		banner_col = ThemeHelper.COL_AMBER
	elif won:
		banner_text = "🏆 CHIẾN THẮNG! ĐÃ LẬT MỞ TOÀN BỘ HẠM ĐỘI ĐỊCH!"
		banner_col = ThemeHelper.COL_AMBER
	else:
		banner_text = "💀 THẤT BẠI! LẬT MỞ VỊ TRÍ HẠM ĐỘI ĐỊCH..."
		banner_col = ThemeHelper.COL_CRIMSON
	_show_event_banner(banner_text, banner_col, 2.8)

	if not await _wait_sec(2.6):
		return
	GameState.go_to_scene("res://scenes/result_scene.tscn")

func _on_net_message(msg_type: String, payload: Dictionary) -> void:
	if msg_type == "SHOT_RESULT":
		_online_busy_since_ms = 0
		var my_idx := GameState.get_my_index()
		var shooter := int(payload.get("shooterIndex", 0))
		var shot_res: Dictionary = payload.get("shotResult", {})
		GameState.current_turn = int(payload.get("currentTurn", 0))
		GameState.boards[my_idx] = BoardEngine.normalize_board(payload.get("myBoard", {}))
		GameState.boards[1 - my_idx] = BoardEngine.normalize_board(payload.get("enemyBoard", {}))

		_record_stats(shooter, shot_res)
		var was_opt := _optimistic_pending and shooter == my_idx
		_optimistic_pending = false
		await _animate_shot_result(shot_res, shooter == my_idx, was_opt)
		_sync_view()

		if bool(shot_res.get("gameOver", false)):
			_finish_match(int(payload.get("winnerIndex", shooter)))
			return
		_busy = false
		_reset_turn_timer()
		_sync_hud()

	elif msg_type == "TURN_TIMEOUT":
		_online_busy_since_ms = 0
		var my_idx := GameState.get_my_index()
		var timed_out_idx := int(payload.get("timedOutPlayerIndex", -1))
		if timed_out_idx == 0 or timed_out_idx == 1:
			_hit_streaks[timed_out_idx] = 0
			_update_streak_badges(-1)
		GameState.current_turn = int(payload.get("currentTurn", 0))
		GameState.boards[my_idx] = BoardEngine.normalize_board(payload.get("myBoard", {}))
		GameState.boards[1 - my_idx] = BoardEngine.normalize_board(payload.get("enemyBoard", {}))
		_skill_mode = ""
		_evac_unit_id = ""
		_optimistic_pending = false
		_busy = false
		_reset_turn_timer()
		if timed_out_idx != my_idx:
			_show_event_banner("⏳ ĐỐI PHƯƠNG HẾT GIỜ — ĐẾN LƯỢT BẠN!", ThemeHelper.COL_CYAN, 3.2)
		_sync_view()

	elif msg_type == "SKILL_USED":
		_online_busy_since_ms = 0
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
		_reset_turn_timer()
		_sync_view()

	elif msg_type == "ACTION_ERROR":
		_online_busy_since_ms = 0
		_busy = false
		_optimistic_pending = false
		_show_event_banner("⚠ " + String(payload.get("message", "Hành động không hợp lệ")), ThemeHelper.COL_CRIMSON, 2.4)
		_sync_hud()

	elif msg_type == "QUICK_CHAT":
		var my_idx := GameState.get_my_index()
		var by_idx := int(payload.get("byPlayerIndex", -1))
		var txt := String(payload.get("text", ""))
		if txt != "" and by_idx != my_idx:
			_show_chat_bubble(txt, false)

	elif msg_type == "OPPONENT_LEFT":
		_online_busy_since_ms = 0
		_busy = false
		_show_event_banner("⚠ Đối phương đã rời khỏi trận đấu!", ThemeHelper.COL_CRIMSON, 4.5)

func _on_quick_chat_selected(text: String) -> void:
	if _chat_popup != null:
		_chat_popup.visible = false
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_chat_sent_ms < 1200:
		return
	_last_chat_sent_ms = now_ms
	_show_chat_bubble(text, true)
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		NetworkManager.send_message("QUICK_CHAT", {"text": text})
	elif GameState.game_mode == GameConstants.MODE_PVE_AI and randf() < 0.55:
		var replies := ["🫡 Hay lắm!", "🔥 Căng đấy!", "😏 Yếu vậy sao?", "😱 Ôi bạn ơi!", "😤 Không phụt!", "🏆 GG!"]
		var reply: String = replies[randi() % replies.size()]
		if await _wait_sec(0.85):
			_show_chat_bubble(reply, false)

func _show_chat_bubble(text: String, is_allied: bool) -> void:
	var bubble := _allied_chat_bubble if is_allied else _enemy_chat_bubble
	var lbl := _allied_chat_lbl if is_allied else _enemy_chat_lbl
	var prev_tw: Tween = _allied_chat_tween if is_allied else _enemy_chat_tween
	if bubble == null or lbl == null:
		return
	if prev_tw != null and prev_tw.is_valid():
		prev_tw.kill()

	lbl.text = text
	bubble.visible = true
	bubble.modulate.a = 0.0
	bubble.pivot_offset = Vector2(0.0 if is_allied else bubble.size.x, 0.0)
	bubble.scale = Vector2(0.82, 0.82)
	AudioManager.play_sfx("ui_click", 1.45 if is_allied else 1.25, -8.0)

	var tw := create_tween()
	if is_allied:
		_allied_chat_tween = tw
	else:
		_enemy_chat_tween = tw

	tw.tween_property(bubble, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(bubble, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.4)
	tw.tween_property(bubble, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(bubble):
			bubble.visible = false
	)
