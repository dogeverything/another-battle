extends Node

const RadarOverlayWidgetScript := preload("res://scripts/ui/radar_overlay_widget.gd")

var _stage: DioramaStage3D
var _mute_btn: Button
var _fx_timer: float = 1.8

func _ready() -> void:
	AudioManager.play_bgm("menu")
	NetworkManager.disconnect_from_server(false)

	_stage = DioramaStage3D.new()
	add_child(_stage)
	_stage.setup_layout(DioramaStage3D.StageLayout.MENU_SHOWCASE)

	_build_ui()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		AudioManager.ensure_bgm_playing()

func _process(delta: float) -> void:
	_fx_timer -= delta
	if _fx_timer <= 0.0 and _stage != null and _stage.allied_board != null:
		_fx_timer = randf_range(2.8, 4.6)
		var rx := randi_range(1, 8)
		var ry := randi_range(1, 8)
		var target := _stage.allied_board.cell_to_world(rx, ry, 0.15)
		if randf() < 0.6:
			_stage.spawn_sonar_wave(target)
		else:
			var from := Vector3(randf_range(-8.0, 8.0), 3.2, randf_range(-8.0, 8.0))
			_stage.spawn_projectile_arc(from, target, Color("#00F5D4"), 0.55, false)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	# Top-Left Compact Audio Icon Button
	_mute_btn = Button.new()
	_mute_btn.text = "🔇" if AudioManager.muted else "🔊"
	_mute_btn.tooltip_text = "Tắt / Bật âm thanh"
	_mute_btn.add_theme_font_size_override("font_size", 20)
	_mute_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_mute_btn.offset_left = 22
	_mute_btn.offset_top = 20
	_mute_btn.offset_right = 68
	_mute_btn.offset_bottom = 66
	ThemeHelper.style_button(_mute_btn, ThemeHelper.COL_BRASS, false)
	_mute_btn.pressed.connect(func() -> void:
		var m := AudioManager.toggle_mute()
		_mute_btn.text = "🔇" if m else "🔊"
	)
	root.add_child(_mute_btn)

	# Top-Right Minimalist Live Radar Disc
	var radar: Control = RadarOverlayWidgetScript.new()
	radar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	radar.offset_left = -152
	radar.offset_right = -22
	radar.offset_top = 20
	radar.offset_bottom = 150
	root.add_child(radar)

	# Ultra-Clean Compact Centered Menu Card
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.04, 0.08, 0.14, 0.84), ThemeHelper.COL_BRASS, 14, 2))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -205
	card.offset_right = 205
	card.offset_top = -182
	card.offset_bottom = 182
	root.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var title := ThemeHelper.make_title_label("ANOTHER BATTLE", 36, ThemeHelper.COL_CYAN)
	vbox.add_child(title)

	var accent_line := ColorRect.new()
	accent_line.color = Color(0.83, 0.64, 0.35, 0.75)
	accent_line.custom_minimum_size = Vector2(180, 2)
	accent_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(accent_line)

	var btn_pve := Button.new()
	btn_pve.text = "⚔  CHƠI VỚI MÁY"
	btn_pve.custom_minimum_size = Vector2(0, 50)
	btn_pve.add_theme_font_size_override("font_size", 17)
	ThemeHelper.style_button(btn_pve, ThemeHelper.COL_CYAN, true)
	btn_pve.pressed.connect(func() -> void:
		GameState.reset_match(GameConstants.MODE_PVE_AI)
		GameState.go_to_scene("res://scenes/commander_scene.tscn")
	)
	vbox.add_child(btn_pve)

	var btn_local := Button.new()
	btn_local.text = "👥  ĐẤU 2 NGƯỜI"
	btn_local.custom_minimum_size = Vector2(0, 48)
	btn_local.add_theme_font_size_override("font_size", 16)
	ThemeHelper.style_button(btn_local, ThemeHelper.COL_AMBER, false)
	btn_local.pressed.connect(func() -> void:
		GameState.reset_match(GameConstants.MODE_LOCAL_PVP)
		GameState.go_to_scene("res://scenes/commander_scene.tscn")
	)
	vbox.add_child(btn_local)

	var btn_online := Button.new()
	btn_online.text = "🌐  ĐẤU ONLINE"
	btn_online.custom_minimum_size = Vector2(0, 48)
	btn_online.add_theme_font_size_override("font_size", 16)
	ThemeHelper.style_button(btn_online, ThemeHelper.COL_PURPLE, false)
	btn_online.pressed.connect(func() -> void:
		GameState.reset_match(GameConstants.MODE_ONLINE_PVP)
		GameState.go_to_scene("res://scenes/lobby_scene.tscn")
	)
	vbox.add_child(btn_online)

	if not OS.has_feature("web"):
		var btn_quit := Button.new()
		btn_quit.text = "Thoát"
		btn_quit.custom_minimum_size = Vector2(0, 38)
		ThemeHelper.style_button(btn_quit, ThemeHelper.COL_CRIMSON, false)
		btn_quit.pressed.connect(func() -> void:
			get_tree().quit()
		)
		vbox.add_child(btn_quit)
