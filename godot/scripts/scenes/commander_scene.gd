extends Node

var _selected_id: String = ""
var _cards: Dictionary = {}
var _header_lbl: Label
var _detail_name: Label
var _detail_skill: Label
var _detail_desc: Label
var _detail_quote: Label
var _detail_avatar: PanelContainer
var _confirm_btn: Button
var _selecting_player: int = 0

func _ready() -> void:
	_selecting_player = 0
	_build_ui()
	_clear_selection()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = ThemeHelper.COL_BG_DARK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 18)
	margin.add_child(root_v)

	# Header bar
	var top_bar := HBoxContainer.new()
	root_v.add_child(top_bar)

	_header_lbl = ThemeHelper.make_label(_get_header_text(), 28, ThemeHelper.COL_CYAN)
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(_header_lbl)

	var back_btn := Button.new()
	back_btn.text = "← Menu"
	ThemeHelper.style_button(back_btn, ThemeHelper.COL_BRASS, false)
	back_btn.pressed.connect(func() -> void:
		NetworkManager.disconnect_from_server(false)
		GameState.go_to_scene("res://scenes/menu_scene.tscn")
	)
	top_bar.add_child(back_btn)

	# 5 Commander Cards Row
	var cards_row := HBoxContainer.new()
	cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_row.add_theme_constant_override("separation", 14)
	root_v.add_child(cards_row)

	for cmd_id in GameConstants.COMMANDER_ORDER:
		var cmd := GameConstants.get_commander(cmd_id)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.07, 0.12, 0.2, 0.92), Color(0.25, 0.35, 0.45, 0.6), 12, 2))
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_select_commander(cmd_id, true)
		)
		cards_row.add_child(card)
		_cards[cmd_id] = card

		var cv := VBoxContainer.new()
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_theme_constant_override("separation", 8)
		card.add_child(cv)

		var tex_rect := TextureRect.new()
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tex_rect.custom_minimum_size = Vector2(0, 220)
		var ppath := String(cmd["portraitPath"])
		tex_rect.texture = ThemeHelper.load_texture_safe(ppath)
		cv.add_child(tex_rect)

		var cname := ThemeHelper.make_label(String(cmd["name"]), 18, cmd["accentColor"], HORIZONTAL_ALIGNMENT_CENTER)
		cname.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(cname)

		var ctitle := ThemeHelper.make_label(String(cmd["title"]), 12, ThemeHelper.COL_TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		ctitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(ctitle)

		var cskill := ThemeHelper.make_label("★ " + String(cmd["skillName"]), 14, ThemeHelper.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		cskill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(cskill)

		var cphase := ThemeHelper.make_label(String(cmd["phaseLabel"]), 11, ThemeHelper.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER)
		cphase.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(cphase)

	# Bottom Detail & Confirm Bar
	var detail_panel := PanelContainer.new()
	detail_panel.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.06, 0.11, 0.19, 0.95), ThemeHelper.COL_BRASS, 12, 2))
	root_v.add_child(detail_panel)

	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 16)
	detail_panel.add_child(dh)

	_detail_avatar = ThemeHelper.make_avatar_frame("res://assets/commanders/kael_vance.jpg", ThemeHelper.COL_CYAN, Vector2(96, 96))
	dh.add_child(_detail_avatar)

	var dv := VBoxContainer.new()
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dv.add_theme_constant_override("separation", 4)
	dh.add_child(dv)

	_detail_name = ThemeHelper.make_label("", 22, ThemeHelper.COL_CYAN)
	dv.add_child(_detail_name)
	_detail_skill = ThemeHelper.make_label("", 15, ThemeHelper.COL_AMBER)
	dv.add_child(_detail_skill)
	_detail_desc = ThemeHelper.make_label("", 14, ThemeHelper.COL_TEXT)
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	dv.add_child(_detail_desc)
	_detail_quote = ThemeHelper.make_label("", 13, ThemeHelper.COL_TEXT_DIM)
	dv.add_child(_detail_quote)

	_confirm_btn = Button.new()
	_confirm_btn.text = "XÁC NHẬN CHỈ HUY →"
	_confirm_btn.custom_minimum_size = Vector2(260, 62)
	_confirm_btn.add_theme_font_size_override("font_size", 17)
	ThemeHelper.style_button(_confirm_btn, ThemeHelper.COL_CYAN, true)
	_confirm_btn.pressed.connect(_on_confirm)
	dh.add_child(_confirm_btn)

func _get_header_text() -> String:
	if GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		return "CHỌN CHỈ HUY — NGƯỜI CHƠI %d" % (_selecting_player + 1)
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		return "CHỌN CHỈ HUY — PHÒNG [%s]" % GameState.online_room_code
	return "CHỌN CHỈ HUY HẠM ĐỘI"

func _clear_selection() -> void:
	_selected_id = ""
	for id in _cards.keys():
		var card: PanelContainer = _cards[id]
		card.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.06, 0.10, 0.17, 0.88), Color(0.24, 0.34, 0.45, 0.55), 12, 1))
	_detail_name.text = "CHƯA CHỌN CHỈ HUY"
	_detail_name.add_theme_color_override("font_color", ThemeHelper.COL_TEXT_DIM)
	_detail_skill.text = "Hãy click vào chân dung 1 trong 5 Chỉ huy phía trên"
	_detail_desc.text = "Mỗi chỉ huy có một kỹ năng chiến thuật đặc biệt và thiết kế hạm đội riêng."
	_detail_quote.text = ""
	if _detail_avatar != null:
		_detail_avatar.visible = false
	_confirm_btn.disabled = true
	_confirm_btn.text = "CHỌN 1 CHỈ HUY"
	ThemeHelper.style_button(_confirm_btn, ThemeHelper.COL_BRASS, false)

func _select_commander(cmd_id: String, play_voice: bool) -> void:
	_selected_id = cmd_id
	var cmd := GameConstants.get_commander(cmd_id)
	var accent: Color = cmd["accentColor"]

	for id in _cards.keys():
		var card: PanelContainer = _cards[id]
		if id == cmd_id:
			card.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.11, 0.18, 0.29, 0.98), accent, 12, 3))
		else:
			card.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.06, 0.10, 0.17, 0.85), Color(0.22, 0.30, 0.40, 0.5), 12, 1))

	_detail_name.text = "%s — %s (%s)" % [cmd["name"], cmd["title"], cmd["faction"]]
	_detail_name.add_theme_color_override("font_color", accent)
	_detail_skill.text = "Kỹ năng: %s  [%s]" % [cmd["skillName"], cmd["phaseLabel"]]
	_detail_desc.text = String(cmd["description"])
	_detail_quote.text = String(cmd["quote"])
	if _detail_avatar != null:
		_detail_avatar.visible = true
		var pt := _detail_avatar.get_node_or_null("PortraitTex") as TextureRect
		if pt != null:
			pt.texture = ThemeHelper.load_texture_safe(String(cmd["portraitPath"]))
		var sb := _detail_avatar.get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null:
			sb.border_color = accent
	_confirm_btn.disabled = false
	_confirm_btn.text = "XÁC NHẬN CHỈ HUY →"
	ThemeHelper.style_button(_confirm_btn, accent, true)

	if play_voice:
		AudioManager.play_commander_voice(cmd_id, "select")

func _on_confirm() -> void:
	if _selected_id == "":
		return
	if GameState.game_mode == GameConstants.MODE_PVE_AI:
		GameState.commanders[0] = _selected_id
		GameState.commanders[1] = TacticalAI.pick_ai_commander()
		GameState.active_setup_player = 0
		GameState.go_to_scene("res://scenes/deploy_scene.tscn")

	elif GameState.game_mode == GameConstants.MODE_LOCAL_PVP:
		GameState.commanders[_selecting_player] = _selected_id
		if _selecting_player == 0:
			_selecting_player = 1
			_header_lbl.text = _get_header_text()
			_clear_selection()
		else:
			GameState.active_setup_player = 0
			GameState.go_to_scene("res://scenes/deploy_scene.tscn")

	elif GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		var my_idx := GameState.get_my_index()
		GameState.commanders[my_idx] = _selected_id
		NetworkManager.send_message("SELECT_COMMANDER", {"commanderId": _selected_id})
		GameState.active_setup_player = my_idx
		GameState.go_to_scene("res://scenes/deploy_scene.tscn")
