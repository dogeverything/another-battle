extends Node

var _stage: DioramaStage3D
var _mute_btn: Button

func _ready() -> void:
	AudioManager.play_bgm("menu")
	NetworkManager.disconnect_from_server(false)

	_stage = DioramaStage3D.new()
	add_child(_stage)
	_stage.setup_layout(DioramaStage3D.StageLayout.MENU_SHOWCASE)

	_build_ui()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	# Subtle left vignette gradient panel
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.04, 0.08, 0.14, 0.86), ThemeHelper.COL_BRASS, 14, 2))
	card.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	card.offset_left = 56
	card.offset_right = 510
	card.offset_top = -270
	card.offset_bottom = 270
	root.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var badge := ThemeHelper.make_label("PHÒNG CHỈ HUY HẢI QUÂN • GODOT 3D DIORAMA", 12, ThemeHelper.COL_BRASS)
	vbox.add_child(badge)

	var title := ThemeHelper.make_label("ANOTHER BATTLE", 42, ThemeHelper.COL_CYAN)
	vbox.add_child(title)

	var subtitle := ThemeHelper.make_label("Sa Bàn Hải Chiến Chiến Thuật 2.5D", 18, ThemeHelper.COL_TEXT)
	vbox.add_child(subtitle)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var info := ThemeHelper.make_label(
		"• Bản đồ 10x10 — Đội hình 6 đơn vị (22 ô)\n• 3 loại đạn: Thường 1x1, Chùm 3x3, Đạn Nảy +2\n• 5 Chỉ huy & Kỹ năng chiến thuật đặc biệt",
		13,
		ThemeHelper.COL_TEXT_DIM
	)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(info)

	# 5 Commander Avatars Showcase Row
	var avatar_row := HBoxContainer.new()
	avatar_row.add_theme_constant_override("separation", 10)
	avatar_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(avatar_row)
	for cid in GameConstants.COMMANDER_ORDER:
		var cmd := GameConstants.get_commander(cid)
		var av := ThemeHelper.make_avatar_frame(String(cmd["portraitPath"]), cmd["accentColor"], Vector2(68, 68))
		av.tooltip_text = "%s — %s (%s)" % [cmd["name"], cmd["title"], cmd["skillName"]]
		avatar_row.add_child(av)

	var btn_pve := Button.new()
	btn_pve.text = "⚔  CHIẾN ĐẤU VỚI AI (PvE)"
	btn_pve.custom_minimum_size = Vector2(0, 52)
	btn_pve.add_theme_font_size_override("font_size", 17)
	ThemeHelper.style_button(btn_pve, ThemeHelper.COL_CYAN, true)
	btn_pve.pressed.connect(func() -> void:
		GameState.reset_match(GameConstants.MODE_PVE_AI)
		GameState.go_to_scene("res://scenes/commander_scene.tscn")
	)
	vbox.add_child(btn_pve)

	var btn_local := Button.new()
	btn_local.text = "👥  ĐẤU 2 NGƯỜI CÙNG MÁY (LOCAL PvP)"
	btn_local.custom_minimum_size = Vector2(0, 50)
	btn_local.add_theme_font_size_override("font_size", 16)
	ThemeHelper.style_button(btn_local, ThemeHelper.COL_AMBER, false)
	btn_local.pressed.connect(func() -> void:
		GameState.reset_match(GameConstants.MODE_LOCAL_PVP)
		GameState.go_to_scene("res://scenes/commander_scene.tscn")
	)
	vbox.add_child(btn_local)

	var btn_online := Button.new()
	btn_online.text = "🌐  ĐẤU TRỰC TUYẾN (ONLINE PvP)"
	btn_online.custom_minimum_size = Vector2(0, 50)
	btn_online.add_theme_font_size_override("font_size", 16)
	ThemeHelper.style_button(btn_online, ThemeHelper.COL_PURPLE, false)
	btn_online.pressed.connect(func() -> void:
		GameState.reset_match(GameConstants.MODE_ONLINE_PVP)
		GameState.go_to_scene("res://scenes/lobby_scene.tscn")
	)
	vbox.add_child(btn_online)

	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 10)
	vbox.add_child(bottom_row)

	_mute_btn = Button.new()
	_mute_btn.text = "🔇 Tắt âm" if AudioManager.muted else "🔊 Âm thanh: BẬT"
	_mute_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeHelper.style_button(_mute_btn, ThemeHelper.COL_BRASS, false)
	_mute_btn.pressed.connect(func() -> void:
		var m := AudioManager.toggle_mute()
		_mute_btn.text = "🔇 Âm thanh: TẮT" if m else "🔊 Âm thanh: BẬT"
	)
	bottom_row.add_child(_mute_btn)

	var btn_quit := Button.new()
	btn_quit.text = "Thoát"
	btn_quit.custom_minimum_size = Vector2(110, 0)
	ThemeHelper.style_button(btn_quit, ThemeHelper.COL_CRIMSON, false)
	btn_quit.pressed.connect(func() -> void:
		get_tree().quit()
	)
	bottom_row.add_child(btn_quit)
