class_name BattleHUD
extends CanvasLayer

signal ammo_selected(ammo_id: String)
signal flare_pressed()
signal skill_pressed()
signal quick_chat_selected(text: String)
signal menu_pressed()
signal privacy_confirmed()

var ui_root: Control
var _my_cmd_id: String = "SPLITTER"
var _en_cmd_id: String = "SONAR"

var _turn_lbl: Label
var _enemy_dots_lbl: Label
var _enemy_dots_timer: float = 0.0
var _turn_stopwatch: StopwatchWidget

var _allied_hp_lbl: Label
var _enemy_hp_lbl: Label
var _allied_hp_bar: FleetHealthBar
var _enemy_hp_bar: FleetHealthBar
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

var _allied_streak_lbl: Label
var _enemy_streak_lbl: Label
var _allied_streak_tween: Tween = null
var _enemy_streak_tween: Tween = null

var _chat_popup: PanelContainer
var _allied_chat_bubble: PanelContainer
var _allied_chat_lbl: Label
var _allied_chat_tween: Tween = null
var _enemy_chat_bubble: PanelContainer
var _enemy_chat_lbl: Label
var _enemy_chat_tween: Tween = null

var _privacy_overlay: PanelContainer
var _privacy_lbl: Label

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui_root)

	_build_top_bar()
	_build_banners_and_streaks()
	_build_bottom_arsenal_bar()
	_build_chat_widgets()
	_build_privacy_overlay()

func _build_top_bar() -> void:
	var top_bar := PanelContainer.new()
	top_bar.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.90), ThemeHelper.COL_BRASS, 10, 2))
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 14
	top_bar.offset_right = -14
	top_bar.offset_top = 10
	top_bar.offset_bottom = 82
	ui_root.add_child(top_bar)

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
	_allied_hp_bar.configure(false, GameConstants.TOTAL_BASE_CELLS)
	_allied_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	av.add_child(_allied_hp_bar)

	# Center Turn Indicator & Stopwatch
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
	_enemy_hp_bar.configure(true, GameConstants.TOTAL_BASE_CELLS)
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
	menu_btn.pressed.connect(func() -> void: menu_pressed.emit())
	th.add_child(menu_btn)

func _build_banners_and_streaks() -> void:
	_allied_streak_lbl = ThemeHelper.make_title_label("", 20, ThemeHelper.COL_AMBER)
	_allied_streak_lbl.visible = false
	_allied_streak_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_allied_streak_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_allied_streak_lbl.size = Vector2(420, 36)
	ui_root.add_child(_allied_streak_lbl)

	_enemy_streak_lbl = ThemeHelper.make_title_label("", 20, ThemeHelper.COL_CRIMSON)
	_enemy_streak_lbl.visible = false
	_enemy_streak_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_streak_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_enemy_streak_lbl.size = Vector2(420, 36)
	ui_root.add_child(_enemy_streak_lbl)

	_fog_banner = ThemeHelper.make_label("", 15, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_fog_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_fog_banner.offset_left = -240
	_fog_banner.offset_right = 240
	_fog_banner.offset_top = 86
	_fog_banner.offset_bottom = 110
	ui_root.add_child(_fog_banner)

	_event_banner = PanelContainer.new()
	_event_banner.visible = false
	_event_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_banner.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.06, 0.12, 0.22, 0.95), ThemeHelper.COL_AMBER, 10, 2))
	_event_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_event_banner.offset_left = -360
	_event_banner.offset_right = 360
	_event_banner.offset_top = 114
	_event_banner.offset_bottom = 158
	ui_root.add_child(_event_banner)

	_event_banner_lbl = ThemeHelper.make_label("", 16, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_event_banner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_event_banner.add_child(_event_banner_lbl)

func _build_bottom_arsenal_bar() -> void:
	var bot_bar := PanelContainer.new()
	bot_bar.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.05, 0.09, 0.16, 0.92), ThemeHelper.COL_BRASS, 12, 2))
	bot_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bot_bar.offset_left = -500
	bot_bar.offset_right = 500
	bot_bar.offset_top = -82
	bot_bar.offset_bottom = -12
	ui_root.add_child(bot_bar)

	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_bar.add_child(bh)

	var ammo_icons := {
		GameConstants.AMMO_CLUSTER: 1,
		GameConstants.AMMO_RICOCHET: 2
	}
	for ammo_id in [GameConstants.AMMO_CLUSTER, GameConstants.AMMO_RICOCHET]:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(195, 50)
		btn.add_theme_font_size_override("font_size", 14)
		btn.expand_icon = true
		btn.icon = ThemeHelper.get_arsenal_icon(int(ammo_icons[ammo_id]))
		btn.pressed.connect(func() -> void: ammo_selected.emit(ammo_id))
		bh.add_child(btn)
		_ammo_btns[ammo_id] = btn

	bh.add_child(VSeparator.new())

	_flare_btn = Button.new()
	_flare_btn.custom_minimum_size = Vector2(215, 50)
	_flare_btn.add_theme_font_size_override("font_size", 14)
	_flare_btn.expand_icon = true
	_flare_btn.icon = ThemeHelper.get_arsenal_icon(4)
	_flare_btn.pressed.connect(func() -> void: flare_pressed.emit())
	bh.add_child(_flare_btn)

	_skill_btn = Button.new()
	_skill_btn.custom_minimum_size = Vector2(245, 50)
	_skill_btn.add_theme_font_size_override("font_size", 14)
	_skill_btn.expand_icon = true
	_skill_btn.icon = ThemeHelper.get_arsenal_icon(3)
	_skill_btn.pressed.connect(func() -> void: skill_pressed.emit())
	bh.add_child(_skill_btn)

	var chat_btn := Button.new()
	chat_btn.text = "💬"
	chat_btn.tooltip_text = Loc.pick("Câu chat nhanh", "Quick Chat")
	chat_btn.custom_minimum_size = Vector2(50, 50)
	chat_btn.add_theme_font_size_override("font_size", 20)
	ThemeHelper.style_button(chat_btn, ThemeHelper.COL_BRASS, false)
	chat_btn.pressed.connect(func() -> void:
		if _chat_popup != null:
			_chat_popup.visible = not _chat_popup.visible
	)
	bh.add_child(chat_btn)

func _build_chat_widgets() -> void:
	_chat_popup = PanelContainer.new()
	_chat_popup.visible = false
	_chat_popup.z_index = 25
	_chat_popup.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.04, 0.08, 0.14, 0.96), ThemeHelper.COL_BRASS, 10, 2))
	_chat_popup.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_chat_popup.offset_left = 70
	_chat_popup.offset_right = 540
	_chat_popup.offset_top = -234
	_chat_popup.offset_bottom = -90
	ui_root.add_child(_chat_popup)

	var chat_grid := GridContainer.new()
	chat_grid.columns = 3
	chat_grid.add_theme_constant_override("h_separation", 8)
	chat_grid.add_theme_constant_override("v_separation", 8)
	_chat_popup.add_child(chat_grid)

	for line in Loc.quick_chat_lines():
		var qbtn := Button.new()
		qbtn.text = line
		qbtn.custom_minimum_size = Vector2(142, 36)
		qbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qbtn.add_theme_font_size_override("font_size", 13)
		ThemeHelper.style_button(qbtn, ThemeHelper.COL_CYAN, false)
		qbtn.pressed.connect(func() -> void:
			_chat_popup.visible = false
			quick_chat_selected.emit(line)
		)
		chat_grid.add_child(qbtn)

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
	ui_root.add_child(_allied_chat_bubble)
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
	ui_root.add_child(_enemy_chat_bubble)
	_enemy_chat_lbl = ThemeHelper.make_label("", 15, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_enemy_chat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_chat_bubble.add_child(_enemy_chat_lbl)

func _build_privacy_overlay() -> void:
	_privacy_overlay = PanelContainer.new()
	_privacy_overlay.visible = false
	_privacy_overlay.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.03, 0.06, 0.11, 0.98), ThemeHelper.COL_AMBER, 16, 3))
	_privacy_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(_privacy_overlay)

	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 20)
	_privacy_overlay.add_child(pv)

	_privacy_lbl = ThemeHelper.make_label("CHUYỂN MÁY CHO NGƯỜI CHƠI 2", 30, ThemeHelper.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	pv.add_child(_privacy_lbl)

	var p_btn := Button.new()
	p_btn.text = Loc.pick("▶  TÔI ĐÃ SẴN SÀNG", "▶  I'M READY")
	p_btn.custom_minimum_size = Vector2(280, 56)
	p_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ThemeHelper.style_button(p_btn, ThemeHelper.COL_CYAN, true)
	p_btn.pressed.connect(func() -> void:
		_privacy_overlay.visible = false
		privacy_confirmed.emit()
	)
	pv.add_child(p_btn)

# --- Public HUD Control API ---

func show_privacy_overlay(text: String) -> void:
	if _privacy_lbl != null:
		_privacy_lbl.text = text
	if _privacy_overlay != null:
		_privacy_overlay.visible = true

func is_privacy_visible() -> bool:
	return _privacy_overlay != null and _privacy_overlay.visible

func set_timer_state(time_left: float, time_limit: float, is_my_turn: bool) -> void:
	if _turn_stopwatch != null:
		_turn_stopwatch.set_timer_state(time_left, time_limit, is_my_turn)

func update_turn_clock_visual(is_enemy_turn: bool, delta: float) -> void:
	if _turn_stopwatch == null:
		return
	if is_enemy_turn:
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

func sync_hud(
	my_board: Dictionary,
	en_board: Dictionary,
	viewer_idx: int,
	viewer_changed: bool,
	my_turn: bool,
	enemy_turn_vis: bool,
	selected_ammo: String,
	skill_mode: String
) -> void:
	var my_cmd_id := String(my_board.get("commanderId", "SPLITTER"))
	var en_cmd_id := String(en_board.get("commanderId", "SONAR"))
	_my_cmd_id = my_cmd_id
	_en_cmd_id = en_cmd_id
	var my_cmd := GameConstants.get_commander(my_cmd_id)
	var en_cmd := GameConstants.get_commander(en_cmd_id)
	var my_cmd_name := Loc.commander_field(my_cmd_id, "name")
	var en_cmd_name := Loc.commander_field(en_cmd_id, "name")

	_allied_portrait.texture = ThemeHelper.load_texture_safe(String(my_cmd["portraitPath"]))
	_enemy_portrait.texture = ThemeHelper.load_texture_safe(String(en_cmd["portraitPath"]))

	_allied_name_lbl.text = my_cmd_name
	_allied_name_lbl.add_theme_color_override("font_color", my_cmd["accentColor"])
	_enemy_name_lbl.text = en_cmd_name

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

	var fog_left := int(my_board.get("fogTurnsRemaining", 0))
	_fog_banner.text = (Loc.pick("☁ SƯƠNG MÙ BẮC CỰC CHE PHỦ RADAR (%d LƯỢT)", "☁ ARCTIC FOG SHROUDING RADAR (%d TURNS)") % fog_left) if fog_left > 0 else ""

	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		_turn_lbl.text = Loc.pick("⚔ LƯỢT NGƯỜI CHƠI %d (%s)", "⚔ PLAYER %d TURN (%s)") % [viewer_idx + 1, my_cmd_name]
		_turn_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)
	elif not enemy_turn_vis:
		_turn_lbl.text = Loc.pick("⚔ LƯỢT CỦA BẠN", "⚔ YOUR TURN")
		_turn_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)
	else:
		_turn_lbl.text = Loc.pick("⏳ ĐỐI THỦ ĐANG TÍNH TOÁN", "⏳ OPPONENT THINKING")
		_turn_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)

	if _turn_stopwatch != null:
		_turn_stopwatch.visible = not enemy_turn_vis
	if _enemy_dots_lbl != null:
		_enemy_dots_lbl.visible = enemy_turn_vis

	for ammo_id in _ammo_btns.keys():
		var btn: Button = _ammo_btns[ammo_id]
		var info: Dictionary = GameConstants.AMMO_TYPES[ammo_id]
		var charges: int = int(my_board["ammo"].get(ammo_id, 0))
		var active: bool = (skill_mode == "" and selected_ammo == String(ammo_id))
		var short_name := Loc.ammo_short_name(String(ammo_id))
		btn.text = ("✕ %s [%d]" if active else "%s [%d]") % [short_name, charges]
		btn.disabled = (not my_turn) or (charges <= 0 and not active)
		ThemeHelper.style_button(btn, info["color"], active)

	var flare_charges := int(my_board["ammo"].get("FLARE", 0))
	var flare_blocked_by_fog := fog_left > 0
	_flare_btn.disabled = (not my_turn) or flare_blocked_by_fog or (flare_charges <= 0 and skill_mode != "FLARE")
	if flare_blocked_by_fog:
		_flare_btn.text = Loc.pick("☁ Pháo Sáng (Bị Mù)", "☁ Flare (Fogged)")
		ThemeHelper.style_button(_flare_btn, ThemeHelper.COL_TEXT_DIM, false)
	elif skill_mode == "FLARE":
		_flare_btn.text = Loc.pick("✕ HỦY PHÁO SÁNG", "✕ CANCEL FLARE")
		ThemeHelper.style_button(_flare_btn, Color("#FACC15"), true)
	else:
		_flare_btn.text = Loc.pick("Pháo Sáng 3x3 [%d]", "Recon Flare 3x3 [%d]") % flare_charges
		ThemeHelper.style_button(_flare_btn, Color("#FACC15"), false)

	var cid := String(my_board.get("commanderId", ""))
	var is_battle_skill := GameConstants.is_battle_skill_commander(cid)
	var used := bool(my_board.get("skillUsed", false))
	var cmd_skill_active := skill_mode != "" and skill_mode != "FLARE"
	var skill_name := Loc.commander_field(cid, "skillName")
	if is_battle_skill:
		_skill_btn.disabled = (not my_turn) or used
		if used:
			_skill_btn.text = Loc.pick("✓ %s (ĐÃ DÙNG)", "✓ %s (USED)") % skill_name
		elif cmd_skill_active:
			_skill_btn.text = Loc.pick("✕ HỦY %s", "✕ CANCEL %s") % skill_name
		else:
			_skill_btn.text = "★ %s" % skill_name
		ThemeHelper.style_button(_skill_btn, my_cmd["accentColor"], cmd_skill_active)
	else:
		_skill_btn.disabled = true
		_skill_btn.text = Loc.pick("★ %s (Dàn trận)", "★ %s (Deploy)") % skill_name
		ThemeHelper.style_button(_skill_btn, ThemeHelper.COL_TEXT_DIM, false)

func show_event_banner(text: String, accent: Color = ThemeHelper.COL_AMBER, duration: float = 4.2) -> void:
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

func show_chat_bubble(text: String, is_allied: bool) -> void:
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

func update_streak_badges(allied_streak: int, enemy_streak: int, pop_allied: bool, pop_enemy: bool, stage: DioramaStage3D) -> void:
	if _allied_streak_lbl == null or _enemy_streak_lbl == null:
		return
	_apply_streak_label(_allied_streak_lbl, allied_streak, false, pop_allied, stage)
	_apply_streak_label(_enemy_streak_lbl, enemy_streak, true, pop_enemy, stage)

func _apply_streak_label(lbl: Label, streak: int, is_enemy: bool, animate_pop: bool, stage: DioramaStage3D) -> void:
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
			title = Loc.pick("🏆 ĐỊCH %d× HUYỀN THOẠI!", "🏆 ENEMY %d× LEGENDARY!") % streak
		elif streak >= 7:
			title = Loc.pick("💥 ĐỊCH %d× KHÔNG THỂ CẢN PHÁ!", "💥 ENEMY %d× UNSTOPPABLE!") % streak
		elif streak >= 5:
			title = Loc.pick("⚡ ĐỊCH %d× ÁP ĐẢO!", "⚡ ENEMY %d× DOMINATING!") % streak
		else:
			title = Loc.pick("🔥 ĐỊCH %d× TRÚNG LIÊN TIẾP", "🔥 ENEMY %d× HIT STREAK") % streak
	else:
		if streak >= 9:
			col = Color("#FFD166")
			title = Loc.pick("🏆 %d× HUYỀN THOẠI HẢI CHIẾN!", "🏆 %d× NAVAL LEGEND!") % streak
		elif streak >= 7:
			col = Color("#E85D4A")
			title = Loc.pick("💥 %d× KHÔNG THỂ CẢN PHÁ!", "💥 %d× UNSTOPPABLE!") % streak
		elif streak >= 5:
			col = ThemeHelper.COL_AMBER
			title = Loc.pick("⚡ %d× KHAI HỎA ÁP ĐẢO!", "⚡ %d× DOMINATING BARRAGE!") % streak
		else:
			col = ThemeHelper.COL_CYAN
			title = Loc.pick("🔥 %d× TRÚNG LIÊN TIẾP", "🔥 %d× HIT STREAK") % streak

	if prev_tw != null and prev_tw.is_valid():
		prev_tw.kill()

	var vp_size := get_viewport().get_visible_rect().size
	var target_board := stage.allied_board if is_enemy else stage.enemy_board
	var anchor_screen := Vector2(vp_size.x * (0.28 if is_enemy else 0.72), 132.0)
	if stage != null and stage.camera != null and target_board != null:
		var top_rim_world := target_board.global_position + Vector3(0.0, 0.35, -5.85)
		anchor_screen = stage.camera.unproject_position(top_rim_world)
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

	tw.tween_property(lbl, "position:y", target_y, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "scale", Vector2(1.12, 1.12), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tw.tween_property(lbl, "position:y", target_y - 12.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tw.tween_property(lbl, "position:y", target_y - 34.0, 0.60).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.60).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(lbl):
			lbl.visible = false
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

func play_skill_restore_animation(skill_id: String, skill_label: String, is_mine: bool, on_sync_hud: Callable) -> void:
	var owner_cmd_id := _my_cmd_id if is_mine else _en_cmd_id
	var disp_label := Loc.skill_restore_label(skill_id, skill_label, owner_cmd_id)
	if not is_mine or ui_root == null:
		show_event_banner(Loc.pick("★ HẠ ĐÀI CHỈ HUY — ĐỐI PHƯƠNG HỒI PHỤC: %s!", "★ COMMAND BASE SUNK — ENEMY RESTORED: %s!") % disp_label.to_upper(), ThemeHelper.COL_AMBER, 4.2)
		return

	var target_btn := _get_skill_button_for_id(skill_id)
	if target_btn == null or not is_instance_valid(target_btn):
		show_event_banner(Loc.pick("★ HẠ ĐÀI CHỈ HUY — BẠN HỒI PHỤC: %s!", "★ COMMAND BASE SUNK — RESTORED: %s!") % disp_label.to_upper(), ThemeHelper.COL_CYAN, 4.2)
		if on_sync_hud.is_valid():
			on_sync_hud.call()
		return

	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.06, 0.14, 0.24, 0.96), Color("#FFD166"), 12, 2))
	var lbl := ThemeHelper.make_label(Loc.pick("★ HẠ ĐÀI CHỈ HUY — HỒI PHỤC: %s!", "★ COMMAND BASE SUNK — RESTORED: %s!") % disp_label.to_upper(), 18, Color("#FFE66D"), HORIZONTAL_ALIGNMENT_CENTER)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(lbl)
	ui_root.add_child(pill)

	await get_tree().process_frame
	if not is_inside_tree() or not is_instance_valid(pill) or not is_instance_valid(target_btn):
		if is_instance_valid(pill):
			pill.queue_free()
		return

	var vp_size := ui_root.get_viewport_rect().size
	var psize := pill.size
	pill.pivot_offset = psize * 0.5
	pill.global_position = Vector2((vp_size.x - psize.x) * 0.5, 132.0)
	pill.scale = Vector2(0.75, 0.75)
	pill.modulate = Color(1.0, 1.0, 1.0, 0.0)

	var tw_in := create_tween()
	tw_in.set_parallel(true)
	tw_in.tween_property(pill, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_in.tween_property(pill, "modulate:a", 1.0, 0.18)
	await tw_in.finished
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.82).timeout
	if not is_inside_tree() or not is_instance_valid(pill) or not is_instance_valid(target_btn):
		if is_instance_valid(pill):
			pill.queue_free()
		return

	var btn_rect := target_btn.get_global_rect()
	var target_pos := btn_rect.position + btn_rect.size * 0.5 - psize * 0.5

	var tw_fly := create_tween()
	tw_fly.set_parallel(true)
	tw_fly.tween_property(pill, "global_position", target_pos, 0.46).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw_fly.tween_property(pill, "scale", Vector2(0.16, 0.16), 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw_fly.tween_property(pill, "modulate:a", 0.25, 0.46).set_ease(Tween.EASE_IN)
	await tw_fly.finished
	if is_instance_valid(pill):
		pill.queue_free()

	if on_sync_hud.is_valid():
		on_sync_hud.call()
	AudioManager.play_sfx("victory", 1.55, -10.0)
	if not is_inside_tree() or not is_instance_valid(target_btn):
		return

	target_btn.pivot_offset = target_btn.size * 0.5
	target_btn.modulate = Color(2.2, 2.1, 1.6, 1.0)
	var tw_btn := create_tween()
	tw_btn.set_parallel(true)
	tw_btn.tween_property(target_btn, "scale", Vector2(1.16, 1.16), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_btn.tween_property(target_btn, "modulate", Color.WHITE, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_btn.chain().tween_property(target_btn, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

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
	ui_root.add_child(flash)

	var tw_f := create_tween()
	tw_f.set_parallel(true)
	tw_f.tween_property(flash, "scale", Vector2(1.32, 1.48), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_f.tween_property(flash, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_OUT)
	tw_f.chain().tween_callback(flash.queue_free)
