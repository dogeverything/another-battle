class_name DioramaStage3D
extends Node3D

enum StageLayout { MENU_SHOWCASE, SINGLE_DEPLOY, DUAL_BATTLE }

const BATTLE_CAM_POS_10 := Vector3(0.0, 18.4, 15.0)
const BATTLE_CAM_FOV_10 := 36.0
const BATTLE_BOARD_OFFSET_X_10 := 5.85

const BATTLE_CAM_POS := Vector3(0.0, 19.6, 15.6)
const BATTLE_CAM_LOOK := Vector3(0.0, -0.25, 0.45)
const BATTLE_CAM_FOV := 37.0
const BATTLE_BOARD_OFFSET_X := 6.75

const SEAMLESS_CAM_POS := Vector3(0.0, 20.0, 16.0)
const SEAMLESS_CAM_LOOK := Vector3(0.0, -0.25, 0.45)
const SEAMLESS_CAM_FOV := 37.8

var _frontline_divider: Node3D = null

var layout: StageLayout = StageLayout.DUAL_BATTLE
var camera: Camera3D
var allied_board: DioramaBoard3D
var enemy_board: DioramaBoard3D

var _vfx: DioramaVFX3D
var _desk_props: DioramaDeskProps3D
var _orbit_angle: float = 0.0
var _shake_amount: float = 0.0
var _parallax_offset: Vector3 = Vector3.ZERO
var _base_cam_pos: Vector3 = BATTLE_CAM_POS
var _base_cam_look: Vector3 = BATTLE_CAM_LOOK
var _turn_spotlight: SpotLight3D = null
var _turn_spot_tween: Tween = null
var _turn_focus_state: int = -1 # -1 unset, 0 allied, 1 enemy

static func _ensure_vfx_meshes() -> void:
	DioramaVFX3D.ensure_shared_resources()

static func prewarm_shared_resources() -> void:
	DioramaVFX3D.ensure_shared_resources()

func _ready() -> void:
	_setup_environment()
	_setup_lighting()
	_setup_camera()
	_vfx = DioramaVFX3D.new()
	_vfx.name = "VFX"
	_vfx.camera_shake_cb = add_camera_shake
	add_child(_vfx)

func setup_layout(new_layout: StageLayout) -> void:
	layout = new_layout
	if _turn_spot_tween != null and _turn_spot_tween.is_valid():
		_turn_spot_tween.kill()
	_turn_spot_tween = null
	_turn_spotlight = null
	_turn_focus_state = -1

	if _desk_props != null:
		remove_child(_desk_props)
		_desk_props.queue_free()
		_desk_props = null
	if allied_board != null:
		remove_child(allied_board)
		allied_board.queue_free()
		allied_board = null
	if enemy_board != null:
		remove_child(enemy_board)
		enemy_board.queue_free()
		enemy_board = null
	if _frontline_divider != null:
		remove_child(_frontline_divider)
		_frontline_divider.queue_free()
		_frontline_divider = null

	var mcfg := GameState.get_map_config()
	var gw := int(mcfg.get("gridWidth", GameConstants.GRID_SIZE))
	var gh := int(mcfg.get("gridHeight", GameConstants.GRID_SIZE))
	var is_seamless := bool(mcfg.get("seamless", false))
	var is_arctic := String(mcfg.get("theme", "OCEAN")) == "ARCTIC"

	_build_war_table_surface()

	if layout == StageLayout.MENU_SHOWCASE:
		allied_board = DioramaBoard3D.new()
		add_child(allied_board)
		allied_board.configure_map(10, 10, "", false, 0)
		allied_board.configure(false, "ANOTHER BATTLE", true)
		var demo_board := TacticalAI.setup_ai_board("SPLITTER", null, GameConstants.MAP_CLASSIC_10X10, 42, 0)
		allied_board.sync_from_board(demo_board, true, false)

		_desk_props = DioramaDeskProps3D.new()
		_desk_props.name = "DeskProps"
		add_child(_desk_props)
		_desk_props.build_props()

		_base_cam_pos = Vector3(12.2, 10.8, 12.2)
		_base_cam_look = Vector3(0, 0.25, 0)
		camera.fov = 35.0
		camera.look_at_from_position(Vector3(15.8, 10.7, 0.0), _base_cam_look, Vector3.UP)

	elif layout == StageLayout.SINGLE_DEPLOY:
		allied_board = DioramaBoard3D.new()
		allied_board.position = Vector3.ZERO
		add_child(allied_board)
		allied_board.configure_map(gw, gh, "", is_arctic, 0)
		allied_board.configure(false, "BẢN ĐỒ TRIỂN KHAI", true)
		# Frame cleanly in the left 68% of viewport based on grid size (10x10 vs 12x12 / 13x12)
		if gw <= 10 and gh <= 10:
			_base_cam_pos = Vector3(2.85, 17.6, 13.8)
			_base_cam_look = Vector3(2.85, -0.2, 0.25)
			camera.fov = 31.5
		else:
			_base_cam_pos = Vector3(3.15, 18.8, 14.6)
			_base_cam_look = Vector3(3.15, -0.2, 0.25)
			camera.fov = 33.5
		camera.look_at_from_position(_base_cam_pos, _base_cam_look, Vector3.UP)

	elif layout == StageLayout.DUAL_BATTLE:
		var is_10 := (gw <= 10 and gh <= 10 and not is_seamless)
		var half_offset := (float(gw) * 0.5) if is_seamless else (BATTLE_BOARD_OFFSET_X_10 if is_10 else BATTLE_BOARD_OFFSET_X)
		allied_board = DioramaBoard3D.new()
		allied_board.position = Vector3(-half_offset, 0, 0.0)
		add_child(allied_board)
		allied_board.configure_map(gw, gh, "RIGHT" if is_seamless else "", is_arctic, 0)
		allied_board.configure(false, "HẠM ĐỘI TA", true)

		enemy_board = DioramaBoard3D.new()
		enemy_board.position = Vector3(half_offset, 0, 0.0)
		add_child(enemy_board)
		enemy_board.configure_map(gw, gh, "LEFT" if is_seamless else "", is_arctic, gw if is_seamless else 0)
		enemy_board.configure(true, "VÙNG BIỂN ĐỊCH", false)

		if is_seamless:
			# Arctic frontline seam + 2 illuminated boundary beacon pylons mounted on top & bottom rails
			_frontline_divider = Node3D.new()
			_frontline_divider.name = "FrontlineDivider"
			add_child(_frontline_divider)

			var seam_len := float(gh) * DioramaBoard3D.CELL_SIZE
			var seam_mi := MeshInstance3D.new()
			var div_box := BoxMesh.new()
			div_box.size = Vector3(0.085, 0.04, seam_len)
			seam_mi.mesh = div_box
			seam_mi.position = Vector3(0.0, 0.04, 0.0)
			seam_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var div_mat := StandardMaterial3D.new()
			div_mat.albedo_color = Color(0.98, 0.78, 0.28, 0.88)
			div_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			div_mat.emission_enabled = true
			div_mat.emission = Color("#F59E0B")
			div_mat.emission_energy_multiplier = 1.5
			div_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			seam_mi.material_override = div_mat
			_frontline_divider.add_child(seam_mi)

			var pylon_mat := StandardMaterial3D.new()
			pylon_mat.albedo_color = Color("#162534")
			pylon_mat.metallic = 0.62
			pylon_mat.roughness = 0.34

			var lamp_mat := StandardMaterial3D.new()
			lamp_mat.albedo_color = Color("#F5B041")
			lamp_mat.emission_enabled = true
			lamp_mat.emission = Color("#D97706")
			lamp_mat.emission_energy_multiplier = 1.7

			var sz_signs: Array[float] = [-1.0, 1.0]
			for sz_sign in sz_signs:
				var pz: float = sz_sign * (seam_len * 0.5 + 0.29)
				var base := MeshInstance3D.new()
				var bm := CylinderMesh.new()
				bm.top_radius = 0.12
				bm.bottom_radius = 0.19
				bm.height = 0.32
				bm.radial_segments = 8
				base.mesh = bm
				base.position = Vector3(0.0, 0.34, pz)
				base.material_override = pylon_mat
				_frontline_divider.add_child(base)

				var lantern := MeshInstance3D.new()
				var lm := SphereMesh.new()
				lm.radius = 0.095
				lm.height = 0.19
				lm.radial_segments = 12
				lm.rings = 6
				lantern.mesh = lm
				lantern.position = Vector3(0.0, 0.54, pz)
				lantern.material_override = lamp_mat
				_frontline_divider.add_child(lantern)

		_base_cam_pos = SEAMLESS_CAM_POS if is_seamless else (BATTLE_CAM_POS_10 if is_10 else BATTLE_CAM_POS)
		_base_cam_look = SEAMLESS_CAM_LOOK if is_seamless else BATTLE_CAM_LOOK
		camera.fov = SEAMLESS_CAM_FOV if is_seamless else (BATTLE_CAM_FOV_10 if is_10 else BATTLE_CAM_FOV)
		camera.look_at_from_position(_base_cam_pos, _base_cam_look, Vector3.UP)

func _setup_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#132238")
	sky_mat.sky_horizon_color = Color("#243E5C")
	sky_mat.ground_bottom_color = Color("#0D1724")
	sky_mat.ground_horizon_color = Color("#1C2F45")

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var is_web := OS.has_feature("web")
	var vp := get_viewport()
	if is_web and vp != null:
		vp.msaa_3d = Viewport.MSAA_2X

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9AC0E0")
	env.ambient_light_energy = 0.84 if is_web else 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.36
	env.glow_bloom = 0.11
	env.glow_hdr_threshold = 1.05
	if is_web:
		env.set_glow_level(4, 0.0)
		env.set_glow_level(5, 0.0)
		env.set_glow_level(6, 0.0)

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _setup_lighting() -> void:
	var is_web := OS.has_feature("web")
	var key := DirectionalLight3D.new()
	key.light_color = Color("#FFF4E2")
	key.light_energy = 1.90
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_max_distance = 34.0
	key.shadow_blur = 1.4
	key.rotation_degrees = Vector3(-55, 30, 0)
	add_child(key)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#A4DAFF")
	fill.light_energy = 0.86 if is_web else 0.82
	fill.rotation_degrees = Vector3(-35, -135, 0)
	add_child(fill)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#FFD8A6")
	rim.light_energy = 0.52
	rim.rotation_degrees = Vector3(-25, 165, 0)
	add_child(rim)

func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.near = 0.2
	camera.far = 120.0
	add_child(camera)

func _build_war_table_surface() -> void:
	var old_table := get_node_or_null("WarTableBase")
	if old_table != null:
		remove_child(old_table)
		old_table.queue_free()

	var table_root := Node3D.new()
	table_root.name = "WarTableBase"
	add_child(table_root)

	var mat := StandardMaterial3D.new()
	var wood_tex := ThemeHelper.load_texture_safe("res://assets/textures/tex_walnut_wood.jpg")
	if wood_tex != null:
		mat.albedo_texture = wood_tex
		mat.albedo_color = Color("#9A846E") if layout == StageLayout.MENU_SHOWCASE else Color("#6C5E54")
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(0.14, 0.14, 0.14)
	else:
		mat.albedo_color = Color("#2A1D15") if layout == StageLayout.MENU_SHOWCASE else Color("#121A24")
	mat.roughness = 0.64 if layout == StageLayout.MENU_SHOWCASE else 0.68
	mat.metallic = 0.04

	var table_mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(38.0, 0.6, 20.0) if layout == StageLayout.DUAL_BATTLE else Vector3(26.0, 0.6, 21.0)
	table_mi.mesh = box
	table_mi.position = Vector3(0, -0.52, 0)
	table_mi.material_override = mat
	table_root.add_child(table_mi)

	var spot := SpotLight3D.new()
	spot.light_color = Color("#FFE3B8")
	spot.light_energy = 2.6 if layout == StageLayout.MENU_SHOWCASE else 2.0
	spot.spot_range = 34.0
	spot.spot_angle = 48.0
	spot.spot_attenuation = 0.65
	spot.position = Vector3(0.0, 14.0, 2.0)
	spot.rotation_degrees = Vector3(-82, 0, 0)
	table_root.add_child(spot)

	if layout == StageLayout.DUAL_BATTLE:
		_turn_spotlight = SpotLight3D.new()
		_turn_spotlight.light_color = Color("#FFE5B4")
		_turn_spotlight.light_energy = 5.4
		_turn_spotlight.spot_range = 28.0
		_turn_spotlight.spot_angle = 26.0
		_turn_spotlight.spot_attenuation = 0.72
		_turn_spotlight.position = Vector3(6.2, 13.5, 1.4)
		_turn_spotlight.rotation_degrees = Vector3(-84, 0, 0)
		table_root.add_child(_turn_spotlight)

func _process(delta: float) -> void:
	if layout == StageLayout.MENU_SHOWCASE:
		_orbit_angle += delta * 0.16
		var r := 15.8
		var pos := Vector3(cos(_orbit_angle) * r, 10.7, sin(_orbit_angle) * r)
		camera.look_at_from_position(pos, _base_cam_look, Vector3.UP)
		if _desk_props != null:
			_desk_props.update_ambient(delta, _orbit_angle)
		return

	var vp := get_viewport()
	if vp != null:
		var vs := vp.get_visible_rect().size
		if vs.x > 1.0 and vs.y > 1.0:
			var m := vp.get_mouse_position()
			var nx := clampf((m.x / vs.x - 0.5) * 2.0, -1.0, 1.0)
			var ny := clampf((m.y / vs.y - 0.5) * 2.0, -1.0, 1.0)
			var target_p := Vector3(nx * 0.28, -ny * 0.12, ny * 0.18)
			_parallax_offset = _parallax_offset.lerp(target_p, minf(1.0, delta * 4.5))

	var shake_vec := Vector3.ZERO
	if _shake_amount > 0.001:
		_shake_amount = maxf(0.0, _shake_amount - delta * 2.8)
		shake_vec = Vector3(
			randf_range(-1.0, 1.0) * _shake_amount,
			randf_range(-0.6, 0.6) * _shake_amount,
			randf_range(-1.0, 1.0) * _shake_amount
		)
	camera.look_at_from_position(_base_cam_pos + _parallax_offset + shake_vec, _base_cam_look, Vector3.UP)

func add_camera_shake(intensity: float = 0.35) -> void:
	_shake_amount = minf(0.85, _shake_amount + intensity)

func set_turn_focus(focus_enemy: bool, immediate: bool = false) -> void:
	if layout != StageLayout.DUAL_BATTLE or allied_board == null or enemy_board == null:
		return
	var desired := 1 if focus_enemy else 0
	if _turn_focus_state == desired and not immediate:
		return
	_turn_focus_state = desired

	enemy_board.set_focus_dimmed(not focus_enemy, immediate)
	allied_board.set_focus_dimmed(focus_enemy, immediate)

	if _turn_spotlight == null or not is_instance_valid(_turn_spotlight):
		return
	var target_x := enemy_board.position.x if focus_enemy else allied_board.position.x
	var target_col := Color("#FFE5B4") if focus_enemy else Color("#FFB8A6")
	var target_energy := 5.4 if focus_enemy else 4.8
	if _turn_spot_tween != null and _turn_spot_tween.is_valid():
		_turn_spot_tween.kill()
	if immediate:
		_turn_spotlight.position.x = target_x
		_turn_spotlight.light_color = target_col
		_turn_spotlight.light_energy = target_energy
		return
	_turn_spot_tween = create_tween()
	_turn_spot_tween.set_parallel(true)
	_turn_spot_tween.tween_property(_turn_spotlight, "position:x", target_x, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_turn_spot_tween.tween_property(_turn_spotlight, "light_color", target_col, 0.36)
	_turn_spot_tween.tween_property(_turn_spotlight, "light_energy", target_energy, 0.36)

func raycast_board_cell(screen_pos: Vector2, target_board: DioramaBoard3D) -> Vector2i:
	if camera == null or target_board == null:
		return Vector2i(-1, -1)
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var board_plane := Plane(Vector3.UP, target_board.global_position.y)
	var hit = board_plane.intersects_ray(origin, dir)
	if hit == null:
		return Vector2i(-1, -1)
	return target_board.world_to_cell(hit)

# --- Delegated VFX facade (preserves existing DioramaStage3D API) ---

func spawn_projectile_arc(
	from_world: Vector3,
	to_world: Vector3,
	color: Color,
	duration: float = 0.38,
	is_hit: bool = false,
	auto_impact: bool = true
) -> void:
	_vfx.spawn_projectile_arc(from_world, to_world, color, duration, is_hit, auto_impact)

func spawn_missile_arc(
	from_world: Vector3,
	to_world: Vector3,
	duration: float = 0.62,
	is_hit: bool = false,
	auto_impact: bool = true
) -> void:
	_vfx.spawn_missile_arc(from_world, to_world, duration, is_hit, auto_impact)

func spawn_torpedo_split_salvo(from_board_center: Vector3, to_board_center: Vector3, targets: Array) -> void:
	_vfx.spawn_torpedo_split_salvo(from_board_center, to_board_center, targets)

func play_flare_parachute_drop(target_world: Vector3, enemy_detected: bool, duration: float = 0.92) -> void:
	_vfx.play_flare_parachute_drop(target_world, enemy_detected, duration)

func spawn_impact_burst(world_pos: Vector3, is_hit: bool) -> void:
	_vfx.spawn_impact_burst(world_pos, is_hit)

func spawn_evac_water_disturbance(world_positions: Array) -> void:
	_vfx.spawn_evac_water_disturbance(world_positions)

func spawn_sunk_smoke_burst(world_positions: Array) -> void:
	_vfx.spawn_sunk_smoke_burst(world_positions)

func spawn_sonar_wave(world_pos: Vector3) -> void:
	_vfx.spawn_sonar_wave(world_pos)

func play_awacs_sonar_flyby(
	from_board: DioramaBoard3D,
	to_board: DioramaBoard3D,
	cx: int,
	cy: int,
	scanned_cells: Array
) -> void:
	_vfx.play_awacs_sonar_flyby(from_board, to_board, cx, cy, scanned_cells)
