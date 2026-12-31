extends Node

const MIN_SPLASH_TIME := 1.15
const FADE_OUT_TIME := 0.25
const BG_COLOR := Color(0.0235, 0.0588, 0.0941, 1.0)

var _progress_bar: ProgressBar
var _status_lbl: Label
var _pct_lbl: Label

func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var splash_tex := TextureRect.new()
	splash_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	splash_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	splash_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	splash_tex.texture = ThemeHelper.load_texture_safe("res://assets/splash/boot_splash.png")
	root.add_child(splash_tex)

	# Bottom Naval CIC Loading Bar (tucked low below splash artwork)
	var bar_box := VBoxContainer.new()
	bar_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar_box.offset_left = -260
	bar_box.offset_right = 260
	bar_box.offset_top = -52
	bar_box.offset_bottom = -12
	bar_box.add_theme_constant_override("separation", 4)
	root.add_child(bar_box)

	var label_row := HBoxContainer.new()
	bar_box.add_child(label_row)

	_status_lbl = ThemeHelper.make_label(Loc.pick("ĐANG KHỞI TẠO HỆ THỐNG RADAR...", "INITIALIZING RADAR SYSTEMS..."), 13, ThemeHelper.COL_TEXT_DIM)
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_row.add_child(_status_lbl)

	_pct_lbl = ThemeHelper.make_label("0%", 13, ThemeHelper.COL_CYAN, HORIZONTAL_ALIGNMENT_RIGHT)
	label_row.add_child(_pct_lbl)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(0, 10)

	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("#121A22")
	bar_bg.border_color = ThemeHelper.COL_BRASS
	bar_bg.set_border_width_all(1)
	bar_bg.set_corner_radius_all(3)

	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = ThemeHelper.COL_BRASS.lerp(ThemeHelper.COL_CYAN, 0.35)
	bar_fill.set_corner_radius_all(2)

	_progress_bar.add_theme_stylebox_override("background", bar_bg)
	_progress_bar.add_theme_stylebox_override("fill", bar_fill)
	bar_box.add_child(_progress_bar)

	# Animate loading bar smoothly over MIN_SPLASH_TIME while pre-warming real assets
	var start_ms := Time.get_ticks_msec()
	var tw_bar := create_tween()
	tw_bar.tween_method(_set_progress, 0.0, 100.0, MIN_SPLASH_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	# Stage 1: Fonts & UI icons
	_status_lbl.text = Loc.pick("ĐANG NẠP GIAO DIỆN & FONT CHIẾN THUẬT...", "LOADING TACTICAL UI & FONTS...")
	ThemeHelper.get_display_font()
	ThemeHelper.get_button_font()
	ThemeHelper.get_body_font()
	ThemeHelper.get_arsenal_icon(0)
	await get_tree().process_frame

	# Stage 2: Pre-warm 3D shaders, shared meshes & procedural noise across frames
	_status_lbl.text = Loc.pick("ĐANG KHỞI TẠO SHADER & SA BÀN 3D...", "WARMING UP 3D SHADERS & DIORAMA...")
	DioramaBoard3D.prewarm_shared_resources()
	DioramaStage3D.prewarm_shared_resources()
	await get_tree().process_frame

	for res_path in [
		"res://shaders/ocean_diorama.gdshader",
		"res://shaders/naval_steel.gdshader",
		"res://shaders/weathered_prop.gdshader",
		"res://shaders/fog_cloud.gdshader",
		"res://shaders/phantom_spectral.gdshader",
		"res://assets/textures/tex_walnut_wood.jpg"
	]:
		if ResourceLoader.exists(res_path):
			load(res_path)
		await get_tree().process_frame

	# Stage 3: Pre-warm core scenes into GameState._scene_cache
	_status_lbl.text = Loc.pick("ĐANG NẠP CÁC MÀN CHƠI...", "LOADING GAME SCENES...")
	for spath in [
		GameConstants.SCENE_MENU,
		GameConstants.SCENE_MAP_SELECT,
		GameConstants.SCENE_COMMANDER,
		GameConstants.SCENE_DEPLOY,
		GameConstants.SCENE_BATTLE
	]:
		var ps := load(spath)
		if ps is PackedScene:
			GameState.precache_scene(spath, ps)
		await get_tree().process_frame

	_status_lbl.text = Loc.pick("SẴN SÀNG TÁC CHIẾN!", "BATTLE STATIONS READY!")

	var elapsed := float(Time.get_ticks_msec() - start_ms) / 1000.0
	var wait_time := maxf(0.0, MIN_SPLASH_TIME - elapsed)
	if wait_time > 0.0:
		await get_tree().create_timer(wait_time).timeout

	if tw_bar.is_valid():
		tw_bar.kill()
	_set_progress(100.0)
	_status_lbl.text = Loc.pick("SẴN SÀNG TÁC CHIẾN!", "BATTLE STATIONS READY!")

	# Smooth fade-out into Main Menu
	var tw_out := create_tween()
	tw_out.set_parallel(true)
	tw_out.tween_property(splash_tex, "modulate:a", 0.0, FADE_OUT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw_out.tween_property(bar_box, "modulate:a", 0.0, FADE_OUT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw_out.finished
	if GameState.pending_invite_room_code != "":
		GameState.reset_match(GameConstants.MODE_ONLINE_PVP)
		GameState.go_to_scene(GameConstants.SCENE_LOBBY)
	else:
		GameState.go_to_scene(GameConstants.SCENE_MENU)

func _set_progress(v: float) -> void:
	if _progress_bar != null:
		_progress_bar.value = v
	if _pct_lbl != null:
		_pct_lbl.text = "%d%%" % int(round(v))
