class_name DioramaStage3D
extends Node3D

enum StageLayout { MENU_SHOWCASE, SINGLE_DEPLOY, DUAL_BATTLE }

var layout: StageLayout = StageLayout.DUAL_BATTLE
var camera: Camera3D
var allied_board: DioramaBoard3D
var enemy_board: DioramaBoard3D

var _vfx_container: Node3D
var _props_container: Node3D
var _compass_needle: Node3D
var _dust_motes: Array[Dictionary] = []
var _orbit_angle: float = 0.0
var _shake_amount: float = 0.0
var _parallax_offset: Vector3 = Vector3.ZERO
var _base_cam_pos: Vector3 = Vector3(0, 17.5, 16.5)
var _base_cam_look: Vector3 = Vector3(0, 0.0, 0.5)
var _turn_spotlight: SpotLight3D = null
var _turn_spot_tween: Tween = null
var _turn_focus_state: int = -1 # -1 unset, 0 allied, 1 enemy

static var _vfx_meshes_ready: bool = false
static var _vfx_torus_ripple: TorusMesh
static var _vfx_sphere_blast: SphereMesh
static var _vfx_torus_shock: TorusMesh
static var _vfx_box_spark: BoxMesh
static var _vfx_sphere_smoke: SphereMesh
static var _vfx_torus_sonar: TorusMesh
static var _vfx_unit_sphere: SphereMesh
static var _vfx_water_plume_cyl: CylinderMesh
static var _vfx_missile_body: CylinderMesh
static var _vfx_missile_nose: CylinderMesh
static var _vfx_missile_flame: SphereMesh
static var _vfx_torp_body: CylinderMesh
static var _vfx_torp_band: CylinderMesh
static var _vfx_torp_nose: SphereMesh
static var _vfx_torp_prop: SphereMesh
static var _vfx_flare_canopy: SphereMesh
static var _vfx_flare_line: CylinderMesh
static var _vfx_flare_canister: CylinderMesh
static var _vfx_sonar_tile: BoxMesh
static var _vfx_sonar_pillar: CylinderMesh
static var _vfx_missile_body_mat: StandardMaterial3D
static var _vfx_missile_nose_mat: StandardMaterial3D
static var _vfx_missile_flame_mat: StandardMaterial3D
static var _vfx_torp_body_mat: StandardMaterial3D
static var _vfx_torp_band_mat: StandardMaterial3D
static var _vfx_torp_prop_mat: StandardMaterial3D

static func _ensure_vfx_meshes() -> void:
	if _vfx_meshes_ready:
		return
	_vfx_meshes_ready = true
	_vfx_torus_ripple = TorusMesh.new()
	_vfx_torus_ripple.inner_radius = 0.16
	_vfx_torus_ripple.outer_radius = 0.24
	_vfx_torus_ripple.rings = 24
	_vfx_torus_ripple.ring_segments = 10
	_vfx_sphere_blast = SphereMesh.new()
	_vfx_sphere_blast.radius = 0.36
	_vfx_sphere_blast.height = 0.72
	_vfx_sphere_blast.radial_segments = 16
	_vfx_sphere_blast.rings = 8
	_vfx_torus_shock = TorusMesh.new()
	_vfx_torus_shock.inner_radius = 0.18
	_vfx_torus_shock.outer_radius = 0.30
	_vfx_torus_shock.rings = 24
	_vfx_torus_shock.ring_segments = 10
	_vfx_box_spark = BoxMesh.new()
	_vfx_box_spark.size = Vector3(0.08, 0.08, 0.16)
	_vfx_sphere_smoke = SphereMesh.new()
	_vfx_sphere_smoke.radius = 0.24
	_vfx_sphere_smoke.height = 0.44
	_vfx_sphere_smoke.radial_segments = 12
	_vfx_sphere_smoke.rings = 6
	_vfx_torus_sonar = TorusMesh.new()
	_vfx_torus_sonar.inner_radius = 0.28
	_vfx_torus_sonar.outer_radius = 0.38
	_vfx_torus_sonar.rings = 24
	_vfx_torus_sonar.ring_segments = 10
	_vfx_unit_sphere = SphereMesh.new()
	_vfx_unit_sphere.radius = 1.0
	_vfx_unit_sphere.height = 2.0
	_vfx_unit_sphere.radial_segments = 10
	_vfx_unit_sphere.rings = 6
	_vfx_water_plume_cyl = CylinderMesh.new()
	_vfx_water_plume_cyl.top_radius = 0.26
	_vfx_water_plume_cyl.bottom_radius = 0.12
	_vfx_water_plume_cyl.height = 1.15
	_vfx_water_plume_cyl.radial_segments = 12
	_vfx_water_plume_cyl.rings = 1
	_vfx_missile_body = CylinderMesh.new()
	_vfx_missile_body.top_radius = 0.062
	_vfx_missile_body.bottom_radius = 0.068
	_vfx_missile_body.height = 0.54
	_vfx_missile_body.radial_segments = 10
	_vfx_missile_body.rings = 1
	_vfx_missile_nose = CylinderMesh.new()
	_vfx_missile_nose.top_radius = 0.005
	_vfx_missile_nose.bottom_radius = 0.062
	_vfx_missile_nose.height = 0.18
	_vfx_missile_nose.radial_segments = 10
	_vfx_missile_nose.rings = 1
	_vfx_missile_flame = SphereMesh.new()
	_vfx_missile_flame.radius = 0.095
	_vfx_missile_flame.height = 0.24
	_vfx_missile_flame.radial_segments = 8
	_vfx_missile_flame.rings = 4
	_vfx_torp_body = CylinderMesh.new()
	_vfx_torp_body.top_radius = 0.072
	_vfx_torp_body.bottom_radius = 0.072
	_vfx_torp_body.height = 0.56
	_vfx_torp_body.radial_segments = 10
	_vfx_torp_body.rings = 1
	_vfx_torp_band = CylinderMesh.new()
	_vfx_torp_band.top_radius = 0.076
	_vfx_torp_band.bottom_radius = 0.076
	_vfx_torp_band.height = 0.10
	_vfx_torp_band.radial_segments = 10
	_vfx_torp_band.rings = 1
	_vfx_torp_nose = SphereMesh.new()
	_vfx_torp_nose.radius = 0.072
	_vfx_torp_nose.height = 0.18
	_vfx_torp_nose.radial_segments = 10
	_vfx_torp_nose.rings = 5
	_vfx_torp_prop = SphereMesh.new()
	_vfx_torp_prop.radius = 0.08
	_vfx_torp_prop.height = 0.16
	_vfx_torp_prop.radial_segments = 8
	_vfx_torp_prop.rings = 4
	_vfx_flare_canopy = SphereMesh.new()
	_vfx_flare_canopy.radius = 0.44
	_vfx_flare_canopy.height = 0.34
	_vfx_flare_canopy.is_hemisphere = true
	_vfx_flare_canopy.radial_segments = 14
	_vfx_flare_canopy.rings = 6
	_vfx_flare_line = CylinderMesh.new()
	_vfx_flare_line.top_radius = 0.01
	_vfx_flare_line.bottom_radius = 0.01
	_vfx_flare_line.height = 0.68
	_vfx_flare_line.radial_segments = 6
	_vfx_flare_line.rings = 1
	_vfx_flare_canister = CylinderMesh.new()
	_vfx_flare_canister.top_radius = 0.06
	_vfx_flare_canister.bottom_radius = 0.06
	_vfx_flare_canister.height = 0.24
	_vfx_flare_canister.radial_segments = 10
	_vfx_flare_canister.rings = 1
	_vfx_sonar_tile = BoxMesh.new()
	_vfx_sonar_tile.size = Vector3(0.88, 0.06, 0.88)
	_vfx_sonar_pillar = CylinderMesh.new()
	_vfx_sonar_pillar.top_radius = 0.18
	_vfx_sonar_pillar.bottom_radius = 0.24
	_vfx_sonar_pillar.height = 1.65
	_vfx_sonar_pillar.radial_segments = 12
	_vfx_sonar_pillar.rings = 1

	_vfx_missile_body_mat = StandardMaterial3D.new()
	_vfx_missile_body_mat.albedo_color = Color("#DCE4EC")
	_vfx_missile_body_mat.metallic = 0.55
	_vfx_missile_body_mat.roughness = 0.35

	_vfx_missile_nose_mat = StandardMaterial3D.new()
	_vfx_missile_nose_mat.albedo_color = Color("#D94538")
	_vfx_missile_nose_mat.emission_enabled = true
	_vfx_missile_nose_mat.emission = Color("#FF5A2C")
	_vfx_missile_nose_mat.emission_energy_multiplier = 0.9

	_vfx_missile_flame_mat = StandardMaterial3D.new()
	_vfx_missile_flame_mat.albedo_color = Color("#FFF0B8")
	_vfx_missile_flame_mat.emission_enabled = true
	_vfx_missile_flame_mat.emission = Color("#FF7A1A")
	_vfx_missile_flame_mat.emission_energy_multiplier = 3.8

	_vfx_torp_body_mat = StandardMaterial3D.new()
	_vfx_torp_body_mat.albedo_color = Color("#2C3B48")
	_vfx_torp_body_mat.metallic = 0.72
	_vfx_torp_body_mat.roughness = 0.32

	_vfx_torp_band_mat = StandardMaterial3D.new()
	_vfx_torp_band_mat.albedo_color = Color("#D6A24C")
	_vfx_torp_band_mat.metallic = 0.85
	_vfx_torp_band_mat.roughness = 0.28
	_vfx_torp_band_mat.emission_enabled = true
	_vfx_torp_band_mat.emission = Color("#D69132")
	_vfx_torp_band_mat.emission_energy_multiplier = 0.65

	_vfx_torp_prop_mat = StandardMaterial3D.new()
	_vfx_torp_prop_mat.albedo_color = Color("#DDF6FF")
	_vfx_torp_prop_mat.emission_enabled = true
	_vfx_torp_prop_mat.emission = Color("#6BD6E8")
	_vfx_torp_prop_mat.emission_energy_multiplier = 2.2

func _ready() -> void:
	_setup_environment()
	_setup_lighting()
	_setup_camera()
	_vfx_container = Node3D.new()
	_vfx_container.name = "VFX"
	add_child(_vfx_container)

func setup_layout(new_layout: StageLayout) -> void:
	layout = new_layout
	if _turn_spot_tween != null and _turn_spot_tween.is_valid():
		_turn_spot_tween.kill()
	_turn_spot_tween = null
	_turn_spotlight = null
	_turn_focus_state = -1
	if _props_container != null:
		remove_child(_props_container)
		_props_container.queue_free()
		_props_container = null
	_dust_motes.clear()
	_compass_needle = null
	if allied_board != null:
		remove_child(allied_board)
		allied_board.queue_free()
		allied_board = null
	if enemy_board != null:
		remove_child(enemy_board)
		enemy_board.queue_free()
		enemy_board = null

	_build_war_table_surface()

	if layout == StageLayout.MENU_SHOWCASE:
		allied_board = DioramaBoard3D.new()
		add_child(allied_board)
		allied_board.configure(false, "ANOTHER BATTLE", true)
		var demo_board := TacticalAI.setup_ai_board("SPLITTER")
		allied_board.sync_from_board(demo_board, true, false)
		_build_menu_desk_props()
		_base_cam_pos = Vector3(12.2, 10.8, 12.2)
		_base_cam_look = Vector3(0, 0.25, 0)
		camera.fov = 35.0
		camera.look_at_from_position(Vector3(15.8, 10.7, 0.0), _base_cam_look, Vector3.UP)

	elif layout == StageLayout.SINGLE_DEPLOY:
		allied_board = DioramaBoard3D.new()
		allied_board.position = Vector3(0.0, 0.0, 0.0)
		add_child(allied_board)
		allied_board.configure(false, "BẢN ĐỒ TRIỂN KHAI 10x10", true)
		# Shift camera right so the 10x10 basin frames cleanly in the left 68% of viewport (zero UI overlap)
		_base_cam_pos = Vector3(2.85, 17.6, 13.8)
		_base_cam_look = Vector3(2.85, -0.2, 0.25)
		camera.fov = 31.5
		camera.look_at_from_position(_base_cam_pos, _base_cam_look, Vector3.UP)

	elif layout == StageLayout.DUAL_BATTLE:
		allied_board = DioramaBoard3D.new()
		allied_board.position = Vector3(-6.2, 0, 0.0)
		add_child(allied_board)
		allied_board.configure(false, "HẠM ĐỘI TA", true)

		enemy_board = DioramaBoard3D.new()
		enemy_board.position = Vector3(6.2, 0, 0.0)
		add_child(enemy_board)
		enemy_board.configure(true, "VÙNG BIỂN ĐỊCH", false)

		_base_cam_pos = Vector3(0.0, 19.6, 17.8)
		_base_cam_look = Vector3(0.0, -0.35, 0.55)
		camera.fov = 33.5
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
	# Keep crisp HDR glow enabled on Web, trimming only the widest blur mips for smooth WebGL 2 fillrate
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
	# Bright warm overhead studio lamp key light for crisp miniature readability
	# 2-split PSSM (2x fewer shadow passes than default 4-split, while keeping sharp ship shadows)
	var key := DirectionalLight3D.new()
	key.light_color = Color("#FFF4E2")
	key.light_energy = 1.90
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_max_distance = 34.0
	key.shadow_blur = 1.4
	key.rotation_degrees = Vector3(-55, 30, 0)
	add_child(key)

	# Soft cool skylight fill (unshadowed -> very cheap even on WebGL 2, keeps shaded hulls bright & legible)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#A4DAFF")
	fill.light_energy = 0.86 if is_web else 0.82
	fill.rotation_degrees = Vector3(-35, -135, 0)
	add_child(fill)

	# Subtle warm rim backlight to pop ship silhouettes off the sapphire ocean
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
	box.size = Vector3(32.0, 0.6, 18.0) if layout == StageLayout.DUAL_BATTLE else Vector3(22.0, 0.6, 19.0)
	table_mi.mesh = box
	table_mi.position = Vector3(0, -0.52, 0)
	table_mi.material_override = mat
	table_root.add_child(table_mi)

	# Warm overhead War-Room Spotlight pooling gently on the table center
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
		# Dynamic Turn Focus Spotlight that glides smoothly over whichever board is active
		_turn_spotlight = SpotLight3D.new()
		_turn_spotlight.light_color = Color("#FFE5B4")
		_turn_spotlight.light_energy = 5.4
		_turn_spotlight.spot_range = 28.0
		_turn_spotlight.spot_angle = 26.0
		_turn_spotlight.spot_attenuation = 0.72
		_turn_spotlight.position = Vector3(6.2, 13.5, 1.4)
		_turn_spotlight.rotation_degrees = Vector3(-84, 0, 0)
		table_root.add_child(_turn_spotlight)

		var div_mi := MeshInstance3D.new()
		var div_box := BoxMesh.new()
		div_box.size = Vector3(0.24, 0.12, 11.4)
		div_mi.mesh = div_box
		div_mi.position = Vector3(0, -0.15, 0)
		var brass := StandardMaterial3D.new()
		brass.albedo_color = Color("#C89B52")
		brass.metallic = 0.85
		brass.roughness = 0.25
		div_mi.material_override = brass
		table_root.add_child(div_mi)

func _build_menu_desk_props() -> void:
	if _props_container != null:
		_props_container.queue_free()
	_props_container = Node3D.new()
	_props_container.name = "DeskProps"
	add_child(_props_container)
	_compass_needle = null

	var table_y := -0.22

	# Unified Weathered / Battle-Worn War-Room PBR Materials Palette
	var prop_shader: Shader = load("res://shaders/weathered_prop.gdshader")

	var brass := _make_weathered_mat(prop_shader, Color("#B68B44"), Color("#3D3422"), 0.78, 0.42, 0.48, 0.34)
	var dark_brass := _make_weathered_mat(prop_shader, Color("#7A5C2C"), Color("#292318"), 0.72, 0.50, 0.56, 0.40)
	var paper := _make_weathered_mat(prop_shader, Color("#D5C6A8"), Color("#8C7A5C"), 0.02, 0.90, 0.35, 0.20)
	var dark_metal := _make_weathered_mat(prop_shader, Color("#242A32"), Color("#14171A"), 0.60, 0.50, 0.44, 0.36)
	var rubber_grip := _make_weathered_mat(prop_shader, Color("#1D2026"), Color("#2D2A24"), 0.08, 0.84, 0.36, 0.38)
	var crimson := _make_weathered_mat(prop_shader, Color("#A82B33"), Color("#42171A"), 0.18, 0.48, 0.38, 0.25)
	var leather := _make_weathered_mat(prop_shader, Color("#3A2318"), Color("#1E120B"), 0.04, 0.76, 0.52, 0.32)
	var ceramic_navy := _make_weathered_mat(prop_shader, Color("#203245"), Color("#141E29"), 0.08, 0.36, 0.32, 0.24)

	var coffee_mat := StandardMaterial3D.new()
	coffee_mat.albedo_color = Color("#1B0F09")
	coffee_mat.roughness = 0.12
	coffee_mat.metallic = 0.10

	var lens_mat := StandardMaterial3D.new()
	lens_mat.albedo_color = Color("#1A6E9E")
	lens_mat.metallic = 0.92
	lens_mat.roughness = 0.08
	lens_mat.emission_enabled = true
	lens_mat.emission = Color("#1A6E9E")
	lens_mat.emission_energy_multiplier = 0.25

	var glass_dome := StandardMaterial3D.new()
	glass_dome.albedo_color = Color(0.88, 0.96, 1.0, 0.18)
	glass_dome.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_dome.roughness = 0.06
	glass_dome.metallic = 0.15

	# 1. Brass Desk Outer Rail & Corner Guards
	for b_cfg in [
		[Vector3(22.1, 0.14, 0.16), Vector3(0, -0.22, -9.5)],
		[Vector3(22.1, 0.14, 0.16), Vector3(0, -0.22, 9.5)],
		[Vector3(0.16, 0.14, 19.0), Vector3(-11.0, -0.22, 0)],
		[Vector3(0.16, 0.14, 19.0), Vector3(11.0, -0.22, 0)]
	]:
		_prop_box(b_cfg[0], b_cfg[1], brass)

	# 2. Sculpted Brass Naval Compass (Perfect Circular Dial + Torus Bezel + Glass Dome + Loop)
	var comp := Node3D.new()
	comp.position = Vector3(7.6, table_y, 3.7)
	_props_container.add_child(comp)
	_prop_cyl(0.94, 1.02, 0.10, Vector3(0, 0.05, 0), dark_brass, Vector3.ZERO, comp, 32)
	_prop_cyl(0.90, 0.94, 0.16, Vector3(0, 0.16, 0), brass, Vector3.ZERO, comp, 32)
	_prop_torus(0.80, 0.92, Vector3(0, 0.24, 0), brass, Vector3.ZERO, comp)
	# Compass brass hanging bow loop on top edge
	_prop_cyl(0.10, 0.12, 0.16, Vector3(0, 0.18, -0.96), brass, Vector3(90, 0, 0), comp)
	_prop_torus(0.15, 0.21, Vector3(0, 0.18, -1.16), brass, Vector3.ZERO, comp)

	# Perfect circular UV-mapped dial disc (no square corners poking out!)
	var dial_mi := MeshInstance3D.new()
	dial_mi.mesh = _create_uv_disc_mesh(0.81, 32)
	var dial_mat := StandardMaterial3D.new()
	var dial_tex := ThemeHelper.load_texture_safe("res://assets/textures/tex_compass_dial.jpg")
	if dial_tex != null:
		dial_mat.albedo_texture = dial_tex
		dial_mat.roughness = 0.28
	else:
		dial_mat.albedo_color = Color("#E5DAC2")
	dial_mi.material_override = dial_mat
	dial_mi.position = Vector3(0, 0.245, 0)
	comp.add_child(dial_mi)

	# Tapered diamond 3D animated compass needle
	_compass_needle = Node3D.new()
	_compass_needle.position = Vector3(0, 0.268, 0)
	comp.add_child(_compass_needle)
	_prop_cyl(0.008, 0.065, 0.62, Vector3(0.31, 0, 0), crimson, Vector3(0, 0, -90), _compass_needle, 6)
	_prop_cyl(0.008, 0.065, 0.62, Vector3(-0.31, 0, 0), dark_metal, Vector3(0, 0, 90), _compass_needle, 6)
	_prop_cyl(0.075, 0.095, 0.07, Vector3(0, 0.01, 0), brass, Vector3.ZERO, _compass_needle, 16)

	# Subtle glossy curved glass lens over dial
	var dome := MeshInstance3D.new()
	var dsph := SphereMesh.new()
	dsph.radius = 0.80
	dsph.height = 0.22
	dome.mesh = dsph
	dome.material_override = glass_dome
	dome.position = Vector3(0, 0.25, 0)
	comp.add_child(dome)

	# 3. Fanned Naval Sea Chart Folio, Parallel Brass Ruler & Sculpted Fountain Pen (Right Side)
	var folio := Node3D.new()
	folio.position = Vector3(7.95, table_y, -1.6)
	folio.rotation_degrees = Vector3(0, -8, 0)
	_props_container.add_child(folio)
	_prop_box(Vector3(3.35, 0.045, 4.35), Vector3(0, 0.022, 0), leather, Vector3.ZERO, folio)
	# Brass corner guards on leather folio
	for c_pt in [Vector3(-1.58, 0.048, -2.08), Vector3(1.58, 0.048, -2.08), Vector3(-1.58, 0.048, 2.08), Vector3(1.58, 0.048, 2.08)]:
		_prop_box(Vector3(0.24, 0.02, 0.24), c_pt, brass, Vector3.ZERO, folio)

	# Crisp parchment backing slab + real nautical chart surface on top
	_prop_box(Vector3(2.95, 0.025, 3.85), Vector3(0.02, 0.055, 0.02), paper, Vector3(0, 3, 0), folio)
	var chart_tex := ThemeHelper.load_texture_safe("res://assets/textures/tex_nautical_chart.jpg")
	var chart_mat := StandardMaterial3D.new()
	if chart_tex != null:
		chart_mat.albedo_texture = chart_tex
		chart_mat.roughness = 0.82
	else:
		chart_mat.albedo_color = Color("#E5DAC2")
	var chart_mi := MeshInstance3D.new()
	var cplane := PlaneMesh.new()
	cplane.size = Vector2(2.92, 3.82)
	chart_mi.mesh = cplane
	chart_mi.material_override = chart_mat
	chart_mi.position = Vector3(0.02, 0.070, 0.02)
	chart_mi.rotation_degrees = Vector3(0, 3, 0)
	folio.add_child(chart_mi)

	# Turned brass dome paperweight anchoring top corner of chart
	_prop_cyl(0.26, 0.34, 0.14, Vector3(0.85, 0.14, -1.35), brass, Vector3.ZERO, folio, 24)
	_prop_cyl(0.14, 0.26, 0.08, Vector3(0.85, 0.24, -1.35), dark_brass, Vector3.ZERO, folio, 24)
	_prop_cyl(0.07, 0.07, 0.09, Vector3(0.85, 0.31, -1.35), brass, Vector3.ZERO, folio, 16)

	# Sculpted Fountain Pen resting diagonally on the lower chart edge
	var pen := Node3D.new()
	pen.position = Vector3(6.85, table_y + 0.125, 0.45)
	pen.rotation_degrees = Vector3(0, 32, 0)
	_props_container.add_child(pen)
	_prop_cyl(0.048, 0.056, 1.35, Vector3(0, 0, 0), dark_metal, Vector3(0, 0, 90), pen, 16)
	_prop_cyl(0.058, 0.058, 0.14, Vector3(0.28, 0, 0), brass, Vector3(0, 0, 90), pen, 16)
	_prop_cyl(0.012, 0.046, 0.34, Vector3(0.84, 0, 0), brass, Vector3(0, 0, -90), pen, 12)
	_prop_cyl(0.046, 0.036, 0.24, Vector3(-0.78, 0, 0), dark_metal, Vector3(0, 0, 90), pen, 12)
	_prop_box(Vector3(0.45, 0.022, 0.028), Vector3(-0.32, 0.06, 0), brass, Vector3.ZERO, pen)

	# Classic Naval Parallel Brass Ruler beside chart (+9.85, +0.9)
	var ruler := Node3D.new()
	ruler.position = Vector3(9.85, table_y + 0.025, 0.8)
	ruler.rotation_degrees = Vector3(0, -10, 0)
	_props_container.add_child(ruler)
	_prop_box(Vector3(0.24, 0.035, 3.2), Vector3(-0.22, 0, 0), dark_metal, Vector3.ZERO, ruler)
	_prop_box(Vector3(0.24, 0.035, 3.2), Vector3(0.22, 0, 0), dark_metal, Vector3.ZERO, ruler)
	for rz in [-0.9, 0.9]:
		_prop_box(Vector3(0.56, 0.022, 0.08), Vector3(0, 0.03, rz), brass, Vector3(0, 26, 0), ruler)
		_prop_cyl(0.055, 0.055, 0.04, Vector3(-0.22, 0.035, rz - 0.11), brass, Vector3.ZERO, ruler, 12)
		_prop_cyl(0.055, 0.055, 0.04, Vector3(0.22, 0.035, rz + 0.11), brass, Vector3.ZERO, ruler, 12)

	# 4. Sculpted Turned-Brass Officer Banker's Desk Lamp (Back-Right corner: +8.3, -6.2)
	var lamp := Node3D.new()
	lamp.position = Vector3(8.3, table_y, -6.2)
	lamp.rotation_degrees = Vector3(0, -40, 0)
	_props_container.add_child(lamp)
	# 3-step turned brass base
	_prop_cyl(0.68, 0.76, 0.10, Vector3(0, 0.05, 0), dark_brass, Vector3.ZERO, lamp, 28)
	_prop_cyl(0.54, 0.66, 0.10, Vector3(0, 0.15, 0), brass, Vector3.ZERO, lamp, 28)
	_prop_cyl(0.24, 0.42, 0.14, Vector3(0, 0.27, 0), brass, Vector3.ZERO, lamp, 24)
	# Vertical stem + decorative mid-collar + swivel neck
	_prop_cyl(0.07, 0.09, 2.05, Vector3(0, 1.32, 0), brass, Vector3.ZERO, lamp, 16)
	_prop_cyl(0.13, 0.13, 0.14, Vector3(0, 1.25, 0), dark_brass, Vector3.ZERO, lamp, 16)
	_prop_cyl(0.10, 0.10, 0.22, Vector3(0, 2.38, 0), dark_brass, Vector3(0, 0, 90), lamp, 16)
	_prop_cyl(0.055, 0.065, 0.88, Vector3(0, 2.52, 0.40), brass, Vector3(68, 0, 0), lamp, 14)

	# Curved cylindrical emerald-glass banker's shade with brass end-caps
	var shade_mat := StandardMaterial3D.new()
	shade_mat.albedo_color = Color("#126147")
	shade_mat.roughness = 0.16
	shade_mat.metallic = 0.12
	shade_mat.emission_enabled = true
	shade_mat.emission = Color("#1B825E")
	shade_mat.emission_energy_multiplier = 0.42
	_prop_cyl(0.32, 0.32, 1.26, Vector3(0, 2.56, 0.88), shade_mat, Vector3(0, 0, 90), lamp, 20)
	_prop_cyl(0.34, 0.34, 0.05, Vector3(-0.64, 2.56, 0.88), brass, Vector3(0, 0, 90), lamp, 20)
	_prop_cyl(0.34, 0.34, 0.05, Vector3(0.64, 2.56, 0.88), brass, Vector3(0, 0, 90), lamp, 20)

	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color("#FFF4C8")
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color("#FFDA8A")
	bulb_mat.emission_energy_multiplier = 3.0
	_prop_cyl(0.14, 0.14, 0.72, Vector3(0, 2.34, 0.88), bulb_mat, Vector3(0, 0, 90), lamp, 14)

	var lamp_light := OmniLight3D.new()
	lamp_light.light_color = Color("#FFD288")
	lamp_light.light_energy = 2.0
	lamp_light.omni_range = 14.5
	lamp_light.position = Vector3(0, 2.15, 0.92)
	lamp.add_child(lamp_light)

	# 5. Sculpted Naval Officer Binoculars (Top-Left corner: -7.5, -4.5)
	var bino := Node3D.new()
	bino.position = Vector3(-7.5, table_y + 0.25, -4.5)
	bino.rotation_degrees = Vector3(0, 34, 0)
	_props_container.add_child(bino)
	for bz in [-0.33, 0.33]:
		# Tapered main optical tube + rubberized mid grip + brass objective ring + eyepiece cup
		_prop_cyl(0.17, 0.26, 1.05, Vector3(-0.08, 0, bz), rubber_grip, Vector3(0, 0, 90), bino, 20)
		_prop_cyl(0.265, 0.275, 0.12, Vector3(-0.62, 0, bz), brass, Vector3(0, 0, 90), bino, 20)
		_prop_cyl(0.21, 0.21, 0.04, Vector3(-0.67, 0, bz), lens_mat, Vector3(0, 0, 90), bino, 20)
		_prop_cyl(0.16, 0.18, 0.26, Vector3(0.55, 0, bz), dark_metal, Vector3(0, 0, 90), bino, 18)
		_prop_cyl(0.13, 0.15, 0.14, Vector3(0.73, 0, bz), rubber_grip, Vector3(0, 0, 90), bino, 18)
		_prop_cyl(0.10, 0.10, 0.03, Vector3(0.80, 0, bz), lens_mat, Vector3(0, 0, 90), bino, 16)
	# Central axle + ribbed brass focus wheel + twin bridges
	_prop_cyl(0.06, 0.06, 1.05, Vector3(0.08, 0.03, 0), dark_metal, Vector3(0, 0, 90), bino, 14)
	_prop_cyl(0.11, 0.11, 0.24, Vector3(0.18, 0.03, 0), brass, Vector3(0, 0, 90), bino, 16)
	_prop_box(Vector3(0.18, 0.08, 0.62), Vector3(-0.22, 0.03, 0), dark_brass, Vector3.ZERO, bino)
	_prop_box(Vector3(0.18, 0.08, 0.56), Vector3(0.42, 0.03, 0), dark_brass, Vector3.ZERO, bino)

	# 6. Officer Naval Ceramic Mug with Curved Torus Handle + Brass Coaster (Left-Front: -7.6, +3.7)
	var mug := Node3D.new()
	mug.position = Vector3(-7.6, table_y, 3.7)
	mug.rotation_degrees = Vector3(0, -28, 0)
	_props_container.add_child(mug)
	# Recessed brass coaster with raised torus lip
	_prop_cyl(0.56, 0.58, 0.04, Vector3(0, 0.02, 0), dark_brass, Vector3.ZERO, mug, 28)
	_prop_torus(0.52, 0.58, Vector3(0, 0.045, 0), brass, Vector3.ZERO, mug)
	# Tapered navy ceramic officer mug + gold rim band + glossy coffee inside
	_prop_cyl(0.39, 0.34, 0.72, Vector3(0, 0.40, 0), ceramic_navy, Vector3.ZERO, mug, 24)
	_prop_torus(0.35, 0.40, Vector3(0, 0.75, 0), brass, Vector3.ZERO, mug)
	_prop_cyl(0.33, 0.33, 0.03, Vector3(0, 0.71, 0), coffee_mat, Vector3.ZERO, mug, 24)
	# True curved mug handle using upright TorusMesh!
	_prop_torus(0.16, 0.22, Vector3(0.39, 0.42, 0), ceramic_navy, Vector3(90, 0, 0), mug)

	# 7. Left-Side Mission Dossier & Brass Tactical Peg Tray (-7.9, -0.3)
	var dossier := Node3D.new()
	dossier.position = Vector3(-8.0, table_y, -0.45)
	dossier.rotation_degrees = Vector3(0, 14, 0)
	_props_container.add_child(dossier)
	_prop_box(Vector3(2.45, 0.11, 3.05), Vector3(0, 0.055, 0), leather, Vector3.ZERO, dossier)
	_prop_box(Vector3(0.28, 0.03, 0.46), Vector3(1.18, 0.115, 0), brass, Vector3.ZERO, dossier)
	_prop_box(Vector3(2.15, 0.025, 2.75), Vector3(0.06, 0.125, -0.04), paper, Vector3(0, 4, 0), dossier)

	# Recessed brass tactical peg tray holding miniature hit/miss war-room pegs (-6.9, +1.85)
	var tray := Node3D.new()
	tray.position = Vector3(-6.95, table_y, 1.85)
	tray.rotation_degrees = Vector3(0, -12, 0)
	_props_container.add_child(tray)
	_prop_box(Vector3(1.55, 0.08, 0.76), Vector3(0, 0.04, 0), leather, Vector3.ZERO, tray)
	for rail in [
		[Vector3(1.62, 0.12, 0.06), Vector3(0, 0.07, -0.38)],
		[Vector3(1.62, 0.12, 0.06), Vector3(0, 0.07, 0.38)],
		[Vector3(0.06, 0.12, 0.76), Vector3(-0.78, 0.07, 0)],
		[Vector3(0.06, 0.12, 0.76), Vector3(0.78, 0.07, 0)]
	]:
		_prop_box(rail[0], rail[1], brass, Vector3.ZERO, tray)
	# 5 neat miniature war-room pegs (3 crimson hit pins, 2 ivory miss pins)
	for i in range(5):
		var px := -0.52 + float(i) * 0.26
		var peg_mat := crimson if i < 3 else paper
		_prop_cyl(0.045, 0.065, 0.16, Vector3(px, 0.15, 0), brass, Vector3.ZERO, tray, 12)
		var head := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = 0.075
		hs.height = 0.15
		head.mesh = hs
		head.position = Vector3(px, 0.26, 0)
		head.material_override = peg_mat
		tray.add_child(head)

	# 8. Dried Coffee-Cup Ring Stain on the desk beside the mug + Drifting Warm Dust Motes
	var stain_mat := StandardMaterial3D.new()
	stain_mat.albedo_color = Color(0.14, 0.08, 0.04, 0.42)
	stain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stain_mat.roughness = 0.88
	_prop_torus(0.32, 0.37, Vector3(-6.45, table_y + 0.012, 4.35), stain_mat, Vector3.ZERO, _props_container)

	_build_dust_motes()

func _make_weathered_mat(
	shader: Shader,
	base_col: Color,
	patina_col: Color,
	metallic: float,
	roughness: float,
	wear: float,
	dust: float
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = shader
	sm.set_shader_parameter("base_color", base_col)
	sm.set_shader_parameter("patina_color", patina_col)
	sm.set_shader_parameter("metallic_val", metallic)
	sm.set_shader_parameter("roughness_val", roughness)
	sm.set_shader_parameter("wear_strength", wear)
	sm.set_shader_parameter("dust_strength", dust)
	return sm

func _build_dust_motes() -> void:
	_dust_motes.clear()
	var mote_mat := StandardMaterial3D.new()
	mote_mat.albedo_color = Color(1.0, 0.90, 0.70, 0.42)
	mote_mat.emission_enabled = true
	mote_mat.emission = Color("#FFE0A3")
	mote_mat.emission_energy_multiplier = 1.15
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var sph := SphereMesh.new()
	sph.radius = 0.032
	sph.height = 0.064
	sph.radial_segments = 8
	sph.rings = 4

	var mote_count := 16 if OS.has_feature("web") else 36
	for i in range(mote_count):
		var mi := MeshInstance3D.new()
		mi.mesh = sph
		mi.material_override = mote_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var base_p := Vector3(randf_range(-9.5, 9.5), randf_range(0.5, 4.4), randf_range(-7.5, 7.5))
		mi.position = base_p
		var s := randf_range(0.55, 1.35)
		mi.scale = Vector3(s, s, s)
		_props_container.add_child(mi)
		_dust_motes.append({
			"node": mi,
			"base": base_p,
			"phase": randf() * TAU,
			"speed": randf_range(0.35, 0.85)
		})

func _create_uv_disc_mesh(radius: float, segments: int = 32) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segments):
		var a0 := (float(i) / float(segments)) * TAU
		var a1 := (float(i + 1) / float(segments)) * TAU
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(Vector3.ZERO)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.5 + cos(a0) * 0.48, 0.5 + sin(a0) * 0.48))
		st.add_vertex(Vector3(cos(a0) * radius, 0.0, sin(a0) * radius))
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.5 + cos(a1) * 0.48, 0.5 + sin(a1) * 0.48))
		st.add_vertex(Vector3(cos(a1) * radius, 0.0, sin(a1) * radius))
	return st.commit()

func _prop_torus(inner_r: float, outer_r: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = inner_r
	t.outer_radius = outer_r
	t.rings = 24
	t.ring_segments = 12
	mi.mesh = t
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	(parent if parent != null else _props_container).add_child(mi)
	return mi

func _prop_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	(parent if parent != null else _props_container).add_child(mi)
	return mi

func _prop_cyl(top_r: float, bot_r: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null, segs: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bot_r
	c.height = height
	c.radial_segments = segs
	mi.mesh = c
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	(parent if parent != null else _props_container).add_child(mi)
	return mi

func _process(delta: float) -> void:
	if layout == StageLayout.MENU_SHOWCASE:
		_orbit_angle += delta * 0.16
		var r := 15.8
		var pos := Vector3(cos(_orbit_angle) * r, 10.7, sin(_orbit_angle) * r)
		camera.look_at_from_position(pos, _base_cam_look, Vector3.UP)
		if _compass_needle != null:
			_compass_needle.rotation.y = sin(_orbit_angle * 2.5) * 0.25
		for dm in _dust_motes:
			var n: Node3D = dm["node"]
			if is_instance_valid(n):
				dm["phase"] = float(dm["phase"]) + delta * float(dm["speed"])
				var ph := float(dm["phase"])
				var bp: Vector3 = dm["base"]
				n.position = bp + Vector3(sin(ph) * 0.35, cos(ph * 0.7) * 0.22, cos(ph * 0.9) * 0.35)
		return

	# Subtle tactile mouse parallax in Battle & Deploy scenes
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
	_turn_spot_tween.tween_property(_turn_spotlight, "position:x", target_x, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_turn_spot_tween.tween_property(_turn_spotlight, "light_color", target_col, 0.34)
	_turn_spot_tween.tween_property(_turn_spotlight, "light_energy", target_energy, 0.34)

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

func spawn_projectile_arc(
	from_world: Vector3,
	to_world: Vector3,
	color: Color,
	duration: float = 0.38,
	is_hit: bool = false,
	auto_impact: bool = true
) -> void:
	_ensure_vfx_meshes()
	# Muzzle flash burst at firing origin
	_spawn_muzzle_flash(from_world, color)

	var shell := MeshInstance3D.new()
	shell.mesh = _vfx_unit_sphere
	shell.scale = Vector3.ONE * 0.15
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	shell.material_override = mat
	shell.position = from_world
	_vfx_container.add_child(shell)

	var mid := (from_world + to_world) * 0.5 + Vector3(0, 4.4, 0)
	var trail_state := {"last_t": 0.0}
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(shell):
			return
		var a := from_world.lerp(mid, t)
		var b := mid.lerp(to_world, t)
		var pos := a.lerp(b, t)
		shell.position = pos
		if t - float(trail_state["last_t"]) >= 0.09:
			trail_state["last_t"] = t
			_spawn_trail_puff(pos, color)
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(shell):
			shell.queue_free()
		if auto_impact:
			spawn_impact_burst(to_world, is_hit)
			if is_hit:
				add_camera_shake(0.36)
	)

func spawn_missile_arc(
	from_world: Vector3,
	to_world: Vector3,
	duration: float = 0.62,
	is_hit: bool = false,
	auto_impact: bool = true
) -> void:
	_ensure_vfx_meshes()
	# VLS-style naval missile launch: vertical climb -> high apex -> steep terminal dive with thick smoke trail
	var launch_pos := from_world + Vector3(randf_range(-0.55, 0.55), 0.0, randf_range(-0.55, 0.55))
	_spawn_muzzle_flash(launch_pos, Color("#FF7A29"))
	_spawn_missile_smoke_puff(launch_pos, 0.24)

	var missile := Node3D.new()
	missile.position = launch_pos
	_vfx_container.add_child(missile)

	var body := MeshInstance3D.new()
	body.mesh = _vfx_missile_body
	body.rotation_degrees = Vector3(-90, 0, 0) # Align along -Z forward for look_at()
	body.material_override = _vfx_missile_body_mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	missile.add_child(body)

	var nose := MeshInstance3D.new()
	nose.mesh = _vfx_missile_nose
	nose.rotation_degrees = Vector3(-90, 0, 0)
	nose.position = Vector3(0, 0, -0.36)
	nose.material_override = _vfx_missile_nose_mat
	nose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	missile.add_child(nose)

	var flame := MeshInstance3D.new()
	flame.mesh = _vfx_missile_flame
	flame.rotation_degrees = Vector3(90, 0, 0)
	flame.position = Vector3(0, 0, 0.34)
	flame.material_override = _vfx_missile_flame_mat
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	missile.add_child(flame)

	var p0 := launch_pos
	var p1 := launch_pos + Vector3(randf_range(-0.45, 0.45), randf_range(4.4, 5.4), randf_range(-0.45, 0.45))
	var p2 := to_world + Vector3(randf_range(-0.35, 0.35), randf_range(4.8, 5.6), randf_range(-0.35, 0.35))
	var p3 := to_world

	var smoke_step := 0.088 if OS.has_feature("web") else 0.048
	var trail_state := {"last_t": 0.0}
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(missile):
			return
		var pos := _cubic_bezier(p0, p1, p2, p3, t)
		var next_t := minf(1.0, t + 0.025)
		var next_pos := _cubic_bezier(p0, p1, p2, p3, next_t)
		missile.position = pos
		if pos.distance_to(next_pos) > 0.002:
			var dir := (next_pos - pos).normalized()
			var up_v := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.96 else Vector3.RIGHT
			missile.look_at(next_pos, up_v)
		if t - float(trail_state["last_t"]) >= smoke_step:
			trail_state["last_t"] = t
			_spawn_missile_smoke_puff(pos, 0.14)
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(missile):
			missile.queue_free()
		if auto_impact:
			spawn_impact_burst(to_world, is_hit)
			add_camera_shake(0.32 if is_hit else 0.14)
	)

func _cubic_bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var u := 1.0 - t
	return (u * u * u) * p0 + (3.0 * u * u * t) * p1 + (3.0 * u * t * t) * p2 + (t * t * t) * p3

func _spawn_missile_smoke_puff(pos: Vector3, base_scale: float = 0.15) -> void:
	_ensure_vfx_meshes()
	var puff := MeshInstance3D.new()
	puff.mesh = _vfx_unit_sphere
	puff.scale = Vector3.ONE * base_scale
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.90, 0.94, 0.62)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material_override = mat
	puff.position = pos + Vector3(randf_range(-0.04, 0.04), randf_range(-0.04, 0.04), randf_range(-0.04, 0.04))
	_vfx_container.add_child(puff)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(puff, "scale", Vector3.ONE * (base_scale * 2.5), 0.42).set_ease(Tween.EASE_OUT)
	tw.tween_property(puff, "position:y", puff.position.y + 0.25, 0.42)
	tw.tween_method(func(a: float) -> void:
		mat.albedo_color.a = a
	, 0.62, 0.0, 0.42)
	tw.chain().tween_callback(puff.queue_free)

func spawn_torpedo_split_salvo(
	from_board_center: Vector3,
	to_board_center: Vector3,
	targets: Array
) -> void:
	# Stage 1: Launch mother torpedo from firing board across to the near water edge of enemy board
	var horiz_dir := Vector3(to_board_center.x - from_board_center.x, 0.0, to_board_center.z - from_board_center.z)
	if horiz_dir.length() < 0.01:
		horiz_dir = Vector3.RIGHT
	horiz_dir = horiz_dir.normalized()

	var launch_pos := from_board_center + horiz_dir * 3.2 + Vector3(0.0, 0.22, 0.0)
	var split_pos := to_board_center - horiz_dir * 3.6 + Vector3(0.0, 0.08, 0.0)
	var arc_mid := (launch_pos + split_pos) * 0.5 + Vector3(0.0, 1.55, 0.0)

	_spawn_torpedo_wake_puff(launch_pos, 0.24)
	var mother := _build_torpedo_node(1.18)
	mother.position = launch_pos
	_vfx_container.add_child(mother)

	var m_trail := {"last_t": 0.0}
	var tw_m := create_tween()
	tw_m.tween_method(func(t: float) -> void:
		if not is_instance_valid(mother):
			return
		var a := launch_pos.lerp(arc_mid, t)
		var b := arc_mid.lerp(split_pos, t)
		var pos := a.lerp(b, t)
		var nt := minf(1.0, t + 0.04)
		var npos := launch_pos.lerp(arc_mid, nt).lerp(arc_mid.lerp(split_pos, nt), nt)
		mother.position = pos
		if pos.distance_to(npos) > 0.002:
			mother.look_at(npos, Vector3.UP)
		if t - float(m_trail["last_t"]) >= 0.08:
			m_trail["last_t"] = t
			_spawn_torpedo_wake_puff(pos, 0.14)
	, 0.0, 1.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	tw_m.tween_callback(func() -> void:
		if is_instance_valid(mother):
			mother.queue_free()
		# Stage 2: Splash & split into sub-torpedoes skimming across the ocean surface to each target
		spawn_sonar_wave(split_pos)
		_spawn_torpedo_wake_puff(split_pos, 0.30)
		AudioManager.play_sfx("splash", 1.45, -6.0)

		for idx in range(targets.size()):
			var tinfo: Dictionary = targets[idx]
			var dest: Vector3 = tinfo["pos"]
			var is_hit := bool(tinfo.get("is_hit", false))
			var sub_dest := Vector3(dest.x, 0.08, dest.z)
			var sub := _build_torpedo_node(0.84)
			sub.position = split_pos
			_vfx_container.add_child(sub)

			# Slight curved fanning path across the water surface so all 3 torpedoes visibly separate
			var side_perp := Vector3(-horiz_dir.z, 0.0, horiz_dir.x)
			var fan_sign := float(idx - 1) # -1, 0, +1
			var ctrl := split_pos.lerp(sub_dest, 0.42) + side_perp * (fan_sign * 1.15)
			ctrl.y = 0.08

			var s_trail := {"last_t": 0.0}
			var dur := 0.42 + float(idx) * 0.04
			var tw_s := create_tween()
			tw_s.tween_method(func(st: float) -> void:
				if not is_instance_valid(sub):
					return
				var p_cur := split_pos.lerp(ctrl, st).lerp(ctrl.lerp(sub_dest, st), st)
				var st_n := minf(1.0, st + 0.04)
				var p_nxt := split_pos.lerp(ctrl, st_n).lerp(ctrl.lerp(sub_dest, st_n), st_n)
				sub.position = p_cur
				if p_cur.distance_to(p_nxt) > 0.002:
					sub.look_at(p_nxt, Vector3.UP)
				if st - float(s_trail["last_t"]) >= 0.06:
					s_trail["last_t"] = st
					_spawn_torpedo_wake_puff(Vector3(p_cur.x, 0.04, p_cur.z), 0.13)
			, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tw_s.tween_callback(func() -> void:
				if is_instance_valid(sub):
					sub.queue_free()
				spawn_impact_burst(dest, is_hit)
				if is_hit:
					add_camera_shake(0.32)
			)
	)

func _build_torpedo_node(scale_mult: float = 1.0) -> Node3D:
	_ensure_vfx_meshes()
	var root := Node3D.new()
	root.scale = Vector3.ONE * scale_mult

	var body := MeshInstance3D.new()
	body.mesh = _vfx_torp_body
	body.rotation_degrees = Vector3(90, 0, 0)
	body.material_override = _vfx_torp_body_mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(body)

	# Brass warhead band
	var band := MeshInstance3D.new()
	band.mesh = _vfx_torp_band
	band.rotation_degrees = Vector3(90, 0, 0)
	band.position = Vector3(0, 0, -0.18)
	band.material_override = _vfx_torp_band_mat
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(band)

	# Rounded torpedo warhead nose
	var nose := MeshInstance3D.new()
	nose.mesh = _vfx_torp_nose
	nose.rotation_degrees = Vector3(90, 0, 0)
	nose.position = Vector3(0, 0, -0.28)
	nose.material_override = _vfx_torp_body_mat
	nose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(nose)

	# Glowing white-cyan propeller wake bubble at tail
	var prop := MeshInstance3D.new()
	prop.mesh = _vfx_torp_prop
	prop.position = Vector3(0, 0, 0.32)
	prop.material_override = _vfx_torp_prop_mat
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(prop)

	return root

func _spawn_torpedo_wake_puff(pos: Vector3, base_scale: float = 0.14) -> void:
	_ensure_vfx_meshes()
	var puff := MeshInstance3D.new()
	puff.mesh = _vfx_unit_sphere
	puff.scale = Vector3(base_scale, base_scale * 0.275, base_scale)
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.84, 0.95, 1.0, 0.68)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material_override = mat
	puff.position = pos + Vector3(randf_range(-0.04, 0.04), 0.0, randf_range(-0.04, 0.04))
	_vfx_container.add_child(puff)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(puff, "scale", Vector3(base_scale * 2.4, base_scale * 0.19, base_scale * 2.4), 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(a: float) -> void:
		mat.albedo_color.a = a
	, 0.68, 0.0, 0.45)
	tw.chain().tween_callback(puff.queue_free)

func play_flare_parachute_drop(target_world: Vector3, enemy_detected: bool, duration: float = 0.92) -> void:
	_ensure_vfx_meshes()
	# Illumination parachute flare drifting down from the night sky onto the 3x3 recon zone
	var flare_root := Node3D.new()
	var start_pos := target_world + Vector3(0.45, 9.2, -0.35)
	var end_pos := target_world + Vector3(0.0, 0.45, 0.0)
	flare_root.position = start_pos
	_vfx_container.add_child(flare_root)

	# Small military parachute canopy
	var canopy := MeshInstance3D.new()
	canopy.mesh = _vfx_flare_canopy
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	canopy.position = Vector3(0.0, 0.72, 0.0)
	var c_mat := StandardMaterial3D.new()
	c_mat.albedo_color = Color("#E8E2D0")
	c_mat.roughness = 0.85
	canopy.material_override = c_mat
	flare_root.add_child(canopy)

	# Two thin shroud lines connecting canopy to flare canister
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color("#9BA8B4")
	for side_x in [-0.18, 0.18]:
		var line_mi := MeshInstance3D.new()
		line_mi.mesh = _vfx_flare_line
		line_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		line_mi.position = Vector3(side_x * 0.55, 0.38, 0.0)
		line_mi.rotation_degrees = Vector3(0.0, 0.0, -14.0 if side_x > 0.0 else 14.0)
		line_mi.material_override = line_mat
		flare_root.add_child(line_mi)

	# Brass flare canister
	var canister := MeshInstance3D.new()
	canister.mesh = _vfx_flare_canister
	canister.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var can_mat := StandardMaterial3D.new()
	can_mat.albedo_color = Color("#C89B54")
	can_mat.metallic = 0.75
	can_mat.roughness = 0.32
	canister.material_override = can_mat
	flare_root.add_child(canister)

	# Brilliant burning flare starlight core
	var glow_col := Color("#FF8855") if enemy_detected else Color("#FFE680")
	var core := MeshInstance3D.new()
	core.mesh = _vfx_unit_sphere
	core.scale = Vector3.ONE * 0.16
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.position = Vector3(0.0, -0.14, 0.0)
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color("#FFFBE6")
	core_mat.emission_enabled = true
	core_mat.emission = glow_col
	core_mat.emission_energy_multiplier = 4.5
	core.material_override = core_mat
	flare_root.add_child(core)

	# Real dynamic OmniLight illuminating the ocean & ships below as it descends
	var light := OmniLight3D.new()
	light.light_color = Color("#FFE28A")
	light.light_energy = 5.5
	light.omni_range = 7.2
	light.position = Vector3(0.0, -0.20, 0.0)
	flare_root.add_child(light)

	var trail_state := {"last_t": 0.0}
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(flare_root):
			return
		var pos := start_pos.lerp(end_pos, t)
		var sway := (1.0 - t) * sin(t * 10.5) * 0.34
		pos.x += sway
		flare_root.position = pos
		flare_root.rotation.z = sway * 0.45
		core.scale = Vector3.ONE * (0.16 * (0.92 + 0.18 * sin(t * 42.0)))
		if t - float(trail_state["last_t"]) >= 0.08:
			trail_state["last_t"] = t
			_spawn_missile_smoke_puff(pos + Vector3(0.0, 0.12, 0.0), 0.12)
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# Hold briefly glowing low over the 3x3 zone, then burn out
	tw.tween_interval(0.55)
	tw.tween_method(func(a: float) -> void:
		if is_instance_valid(light):
			light.light_energy = 5.5 * a
		if is_instance_valid(core_mat):
			core_mat.emission_energy_multiplier = 4.5 * a
		if is_instance_valid(flare_root):
			flare_root.position.y = lerpf(end_pos.y - 0.25, end_pos.y, a)
	, 1.0, 0.0, 0.45)
	tw.tween_callback(func() -> void:
		if is_instance_valid(flare_root):
			flare_root.queue_free()
	)

func _spawn_muzzle_flash(pos: Vector3, color: Color) -> void:
	_ensure_vfx_meshes()
	var flash := MeshInstance3D.new()
	flash.mesh = _vfx_unit_sphere
	flash.scale = Vector3.ONE * 0.28
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.92, 0.72, 0.9)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash.material_override = mat
	flash.position = pos
	_vfx_container.add_child(flash)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(flash, "scale", Vector3.ONE * (0.28 * 2.2), 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.14)
	tw.chain().tween_callback(flash.queue_free)

func _spawn_trail_puff(pos: Vector3, color: Color) -> void:
	_ensure_vfx_meshes()
	var puff := MeshInstance3D.new()
	puff.mesh = _vfx_unit_sphere
	puff.scale = Vector3.ONE * 0.09
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.55)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material_override = mat
	puff.position = pos
	_vfx_container.add_child(puff)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(puff, "scale", Vector3.ONE * (0.09 * 1.8), 0.28)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.28)
	tw.chain().tween_callback(puff.queue_free)

func spawn_impact_burst(world_pos: Vector3, is_hit: bool) -> void:
	if is_hit:
		_spawn_hit_explosion(world_pos)
	else:
		_spawn_water_plume(world_pos)

func _spawn_water_plume(world_pos: Vector3) -> void:
	_ensure_vfx_meshes()
	# Stylized rising water splash column + double expanding water ripple rings
	var plume := MeshInstance3D.new()
	plume.mesh = _vfx_water_plume_cyl
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.82, 0.96, 1.0, 0.85)
	pmat.emission_enabled = true
	pmat.emission = Color("#7AD7F0")
	pmat.emission_energy_multiplier = 0.65
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plume.material_override = pmat
	plume.position = world_pos + Vector3(0, 0.1, 0)
	plume.scale = Vector3(0.4, 0.15, 0.4)
	_vfx_container.add_child(plume)

	var ptw := create_tween()
	ptw.tween_property(plume, "scale", Vector3(1.0, 1.0, 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ptw.parallel().tween_property(plume, "position:y", world_pos.y + 0.55, 0.16)
	ptw.tween_property(plume, "scale", Vector3(1.3, 0.08, 1.3), 0.30).set_ease(Tween.EASE_IN)
	ptw.parallel().tween_property(plume, "position:y", world_pos.y + 0.05, 0.30)
	ptw.parallel().tween_property(pmat, "albedo_color:a", 0.0, 0.30)
	ptw.tween_callback(plume.queue_free)

	# Double concentric water ripple rings
	for delay in [0.0, 0.14]:
		var ring := MeshInstance3D.new()
		ring.mesh = _vfx_torus_ripple
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.75, 0.95, 1.0, 0.85)
		rmat.emission_enabled = true
		rmat.emission = Color("#80EDFF")
		rmat.emission_energy_multiplier = 1.1
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = rmat
		ring.position = world_pos + Vector3(0, 0.08, 0)
		_vfx_container.add_child(ring)

		var tw := create_tween()
		if delay > 0.0:
			tw.tween_interval(delay)
		tw.set_parallel(true)
		tw.tween_property(ring, "scale", Vector3(3.1, 1.0, 3.1), 0.48).set_ease(Tween.EASE_OUT)
		tw.tween_property(rmat, "albedo_color:a", 0.0, 0.48)
		tw.chain().tween_callback(ring.queue_free)

func _spawn_hit_explosion(world_pos: Vector3) -> void:
	_ensure_vfx_meshes()
	# 1. Bright fiery blast core
	var core := MeshInstance3D.new()
	core.mesh = _vfx_sphere_blast
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(1.0, 0.85, 0.42, 0.95)
	cmat.emission_enabled = true
	cmat.emission = Color("#FF6B2B")
	cmat.emission_energy_multiplier = 3.2
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.material_override = cmat
	core.position = world_pos + Vector3(0, 0.25, 0)
	core.scale = Vector3(0.3, 0.3, 0.3)
	_vfx_container.add_child(core)

	var ctw := create_tween()
	ctw.set_parallel(true)
	ctw.tween_property(core, "scale", Vector3(2.1, 2.1, 2.1), 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	ctw.tween_property(cmat, "albedo_color:a", 0.0, 0.38)
	ctw.chain().tween_callback(core.queue_free)

	# 2. Shockwave ring
	var ring := MeshInstance3D.new()
	ring.mesh = _vfx_torus_shock
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.55, 0.25, 0.9)
	rmat.emission_enabled = true
	rmat.emission = Color("#FF5A1F")
	rmat.emission_energy_multiplier = 2.4
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	ring.position = world_pos + Vector3(0, 0.14, 0)
	_vfx_container.add_child(ring)

	var rtw := create_tween()
	rtw.set_parallel(true)
	rtw.tween_property(ring, "scale", Vector3(3.4, 1.0, 3.4), 0.42).set_ease(Tween.EASE_OUT)
	rtw.tween_property(rmat, "albedo_color:a", 0.0, 0.42)
	rtw.chain().tween_callback(ring.queue_free)

	# 3. Flying golden-orange embers/sparks sharing 1 material per burst (5 on Web, 7 on Desktop)
	var spark_count := 5 if OS.has_feature("web") else 7
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color("#FFE082")
	smat.emission_enabled = true
	smat.emission = Color("#FF9F1C")
	smat.emission_energy_multiplier = 2.8
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var smat_tw := create_tween()
	smat_tw.tween_property(smat, "albedo_color:a", 0.0, 0.48)

	for i in range(spark_count):
		var spark := MeshInstance3D.new()
		spark.mesh = _vfx_box_spark
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spark.material_override = smat
		spark.position = world_pos + Vector3(0, 0.24, 0)
		_vfx_container.add_child(spark)

		var ang := (float(i) / float(spark_count)) * TAU + randf_range(-0.3, 0.3)
		var dist := randf_range(0.85, 1.65)
		var peak_y := randf_range(0.95, 1.75)
		var end_pos := world_pos + Vector3(cos(ang) * dist, 0.04, sin(ang) * dist)
		var mid_pos := (spark.position + end_pos) * 0.5 + Vector3(0, peak_y, 0)
		var start_pos := spark.position

		var stw := create_tween()
		stw.tween_method(func(t: float) -> void:
			if is_instance_valid(spark):
				var a := start_pos.lerp(mid_pos, t)
				var b := mid_pos.lerp(end_pos, t)
				spark.position = a.lerp(b, t)
				spark.rotation.x = t * 6.5
		, 0.0, 1.0, 0.48)
		stw.tween_callback(spark.queue_free)

	# 4. 3 rising dark smoke puffs sharing 1 material per burst
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.14, 0.16, 0.20, 0.72)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sm_tw := create_tween()
	sm_tw.tween_property(sm, "albedo_color:a", 0.0, 0.78)

	for s_idx in range(3):
		var smoke := MeshInstance3D.new()
		smoke.mesh = _vfx_sphere_smoke
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smoke.material_override = sm
		smoke.position = world_pos + Vector3(randf_range(-0.18, 0.18), 0.28 + float(s_idx) * 0.15, randf_range(-0.18, 0.18))
		_vfx_container.add_child(smoke)

		var mtw := create_tween()
		mtw.set_parallel(true)
		mtw.tween_property(smoke, "position:y", smoke.position.y + randf_range(1.1, 1.7), 0.78).set_ease(Tween.EASE_OUT)
		mtw.tween_property(smoke, "scale", Vector3(2.2, 2.2, 2.2), 0.78)
		mtw.chain().tween_callback(smoke.queue_free)

func spawn_evac_water_disturbance(world_positions: Array) -> void:
	# Subtle, momentary water-surface ripples where an evacuated ship just lifted off (no permanent trace)
	_ensure_vfx_meshes()
	for idx in range(world_positions.size()):
		var wpos: Vector3 = world_positions[idx]
		var stagger := float(idx) * 0.045
		for ring_i in range(2):
			var ring := MeshInstance3D.new()
			ring.mesh = _vfx_torus_ripple
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var rmat := StandardMaterial3D.new()
			rmat.albedo_color = Color(0.76, 0.94, 1.0, 0.52 if ring_i == 0 else 0.36)
			rmat.emission_enabled = true
			rmat.emission = Color("#8EE8FF")
			rmat.emission_energy_multiplier = 0.55
			rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ring.material_override = rmat
			ring.position = Vector3(wpos.x, 0.055, wpos.z)
			ring.scale = Vector3(0.45, 0.35, 0.45)
			_vfx_container.add_child(ring)

			var delay := stagger + float(ring_i) * 0.16
			var tw := create_tween()
			if delay > 0.0:
				tw.tween_interval(delay)
			tw.tween_property(ring, "scale", Vector3(2.35, 0.35, 2.35), 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(rmat, "albedo_color:a", 0.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(ring.queue_free)

		# Delicate low foam swell right at the vacated cell
		var foam := MeshInstance3D.new()
		foam.mesh = _vfx_unit_sphere
		foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(0.86, 0.96, 1.0, 0.38)
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		foam.material_override = fmat
		foam.position = Vector3(wpos.x, 0.04, wpos.z)
		foam.scale = Vector3(0.24, 0.06, 0.24)
		_vfx_container.add_child(foam)

		var ftw := create_tween()
		if stagger > 0.0:
			ftw.tween_interval(stagger)
		ftw.tween_property(foam, "scale", Vector3(0.58, 0.03, 0.58), 0.58).set_ease(Tween.EASE_OUT)
		ftw.parallel().tween_property(fmat, "albedo_color:a", 0.0, 0.58)
		ftw.tween_callback(foam.queue_free)

func spawn_sunk_smoke_burst(world_positions: Array) -> void:
	# Subtle dark smoke plume rising briefly when a ship sinks
	_ensure_vfx_meshes()
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.08, 0.09, 0.12, 0.62)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var fade_tw := create_tween()
	fade_tw.tween_property(smat, "albedo_color:a", 0.0, 1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	var step := maxi(1, int(ceil(float(world_positions.size()) / 3.0)))
	for idx in range(0, world_positions.size(), step):
		var wpos: Vector3 = world_positions[idx]
		for p in range(2):
			var puff := MeshInstance3D.new()
			puff.mesh = _vfx_sphere_smoke
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			puff.material_override = smat
			puff.position = Vector3(
				wpos.x + randf_range(-0.18, 0.18),
				0.18 + float(p) * 0.20,
				wpos.z + randf_range(-0.18, 0.18)
			)
			puff.scale = Vector3.ONE * randf_range(0.55, 0.85)
			_vfx_container.add_child(puff)

			var tw := create_tween()
			tw.tween_property(puff, "position:y", puff.position.y + randf_range(1.25, 1.95), 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(puff, "scale", Vector3.ONE * randf_range(1.65, 2.25), 1.35)
			tw.tween_callback(puff.queue_free)

func spawn_sonar_wave(world_pos: Vector3) -> void:
	_ensure_vfx_meshes()
	for delay in [0.0, 0.22]:
		var ring := MeshInstance3D.new()
		ring.mesh = _vfx_torus_sonar
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.9, 0.4, 0.88)
		mat.emission_enabled = true
		mat.emission = Color("#FFE66D")
		mat.emission_energy_multiplier = 2.2
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = mat
		ring.position = world_pos + Vector3(0, 0.16, 0)
		_vfx_container.add_child(ring)

		var tw := create_tween()
		if delay > 0.0:
			tw.tween_interval(delay)
		tw.set_parallel(true)
		tw.tween_property(ring, "scale", Vector3(4.6, 1.0, 4.6), 0.65).set_ease(Tween.EASE_OUT)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.65)
		tw.chain().tween_callback(ring.queue_free)

func _create_awacs_aircraft() -> Dictionary:
	var plane := Node3D.new()
	plane.scale = Vector3(1.18, 1.18, 1.18)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color("#DCE4EC")
	body_mat.metallic = 0.32
	body_mat.roughness = 0.36

	var belly_mat := StandardMaterial3D.new()
	belly_mat.albedo_color = Color("#637587")
	belly_mat.metallic = 0.38
	belly_mat.roughness = 0.45

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color("#E0B24C")
	brass_mat.metallic = 0.78
	brass_mat.roughness = 0.26

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color("#1E2630")
	dark_mat.metallic = 0.60
	dark_mat.roughness = 0.38

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color("#103247")
	glass_mat.emission_enabled = true
	glass_mat.emission = Color("#5CE1E6")
	glass_mat.emission_energy_multiplier = 0.85
	glass_mat.roughness = 0.08
	glass_mat.metallic = 0.35

	var prop_blur_mat := StandardMaterial3D.new()
	prop_blur_mat.albedo_color = Color(0.82, 0.90, 0.96, 0.32)
	prop_blur_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	prop_blur_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	prop_blur_mat.roughness = 0.2

	var glow_cyan := StandardMaterial3D.new()
	glow_cyan.albedo_color = Color("#80F5FF")
	glow_cyan.emission_enabled = true
	glow_cyan.emission = Color("#00F5D4")
	glow_cyan.emission_energy_multiplier = 2.8

	var glow_gold := StandardMaterial3D.new()
	glow_gold.albedo_color = Color("#FFF0A6")
	glow_gold.emission_enabled = true
	glow_gold.emission = Color("#FFE66D")
	glow_gold.emission_energy_multiplier = 2.6

	var red_nav := StandardMaterial3D.new()
	red_nav.albedo_color = Color("#FF3B5C")
	red_nav.emission_enabled = true
	red_nav.emission = Color("#FF3B5C")
	red_nav.emission_energy_multiplier = 2.4

	var green_nav := StandardMaterial3D.new()
	green_nav.albedo_color = Color("#2CEAA3")
	green_nav.emission_enabled = true
	green_nav.emission = Color("#2CEAA3")
	green_nav.emission_energy_multiplier = 2.4

	# Aircraft points toward -Z in local space (standard Godot look_at forward)
	# Sculpted multi-section fuselage: central cabin + tapered tailcone + sleek nose radome
	_vfx_cyl(0.145, 0.145, 1.05, Vector3(0, 0.01, -0.02), body_mat, Vector3(90, 0, 0), plane)
	_vfx_cyl(0.06, 0.145, 0.62, Vector3(0, 0.02, 0.78), body_mat, Vector3(90, 0, 0), plane)
	_vfx_cyl(0.025, 0.138, 0.44, Vector3(0, -0.005, -0.74), body_mat, Vector3(-90, 0, 0), plane)
	_vfx_cyl(0.006, 0.055, 0.14, Vector3(0, -0.01, -0.98), dark_mat, Vector3(-90, 0, 0), plane)

	# Ventral belly fairing + dorsal avionics spine + gold cheatline stripe
	_vfx_box(Vector3(0.14, 0.06, 0.86), Vector3(0, -0.10, -0.04), belly_mat, Vector3.ZERO, plane)
	_vfx_box(Vector3(0.08, 0.055, 0.82), Vector3(0, 0.145, 0.08), belly_mat, Vector3.ZERO, plane)
	for side in [-1.0, 1.0]:
		_vfx_box(Vector3(0.018, 0.032, 1.12), Vector3(side * 0.142, 0.01, 0.02), brass_mat, Vector3.ZERO, plane)

	# Panoramic wrap-around cockpit canopy + brow frame
	_vfx_box(Vector3(0.19, 0.085, 0.24), Vector3(0, 0.105, -0.49), glass_mat, Vector3(22, 0, 0), plane)
	_vfx_box(Vector3(0.21, 0.065, 0.14), Vector3(0, 0.105, -0.36), glass_mat, Vector3(6, 0, 0), plane)
	_vfx_box(Vector3(0.15, 0.03, 0.16), Vector3(0, 0.145, -0.37), dark_mat, Vector3.ZERO, plane)

	# Swept high wings with dihedral, squadron gold stripes, upturned winglets & nav beacons
	for side in [-1.0, 1.0]:
		# Main swept wing panel
		_vfx_box(Vector3(1.18, 0.042, 0.34), Vector3(side * 0.62, 0.095, 0.02), body_mat, Vector3(0, -side * 9.0, side * 3.5), plane)
		# Tapered outer wing section
		_vfx_box(Vector3(0.46, 0.032, 0.22), Vector3(side * 1.24, 0.125, 0.11), body_mat, Vector3(0, -side * 12.0, side * 4.5), plane)
		# Leading-edge gold/dark de-icer boot + flap accent
		_vfx_box(Vector3(1.14, 0.045, 0.065), Vector3(side * 0.62, 0.098, -0.12), brass_mat, Vector3(0, -side * 9.0, side * 3.5), plane)
		# Upturned winglet + wingtip nav light
		_vfx_box(Vector3(0.028, 0.18, 0.16), Vector3(side * 1.46, 0.20, 0.14), brass_mat, Vector3(12, 0, -side * 18.0), plane)
		_vfx_cyl(0.028, 0.028, 0.04, Vector3(side * 1.46, 0.13, 0.10), green_nav if side > 0 else red_nav, Vector3(90, 0, 0), plane)

	# Twin under-wing turboprop engine nacelles + spinning propeller discs + glowing exhaust nozzles
	var props: Array = []
	for side in [-1.0, 1.0]:
		var ex: float = float(side) * 0.50
		_vfx_cyl(0.072, 0.088, 0.56, Vector3(ex, 0.02, -0.06), dark_mat, Vector3(90, 0, 0), plane)
		_vfx_cyl(0.052, 0.074, 0.16, Vector3(ex, 0.02, -0.39), brass_mat, Vector3(-90, 0, 0), plane)
		_vfx_cyl(0.056, 0.056, 0.06, Vector3(ex, 0.02, 0.23), glow_cyan, Vector3(90, 0, 0), plane)
		# Spinning propeller hub + blurred disc + 2 visible cross blades
		var prop := Node3D.new()
		prop.position = Vector3(ex, 0.02, -0.45)
		plane.add_child(prop)
		_vfx_cyl(0.24, 0.24, 0.012, Vector3.ZERO, prop_blur_mat, Vector3(90, 0, 0), prop)
		_vfx_box(Vector3(0.46, 0.032, 0.016), Vector3.ZERO, dark_mat, Vector3.ZERO, prop)
		_vfx_box(Vector3(0.032, 0.46, 0.016), Vector3.ZERO, dark_mat, Vector3.ZERO, prop)
		props.append(prop)

	# Iconic E-2D Hawkeye / KJ-600 dihedral tailplane with 4 canted vertical stabilizers!
	for side in [-1.0, 1.0]:
		_vfx_box(Vector3(0.56, 0.032, 0.22), Vector3(side * 0.28, 0.13, 0.86), body_mat, Vector3(0, -side * 8.0, side * 10.0), plane)
		# Outer vertical tail fin
		_vfx_box(Vector3(0.032, 0.30, 0.26), Vector3(side * 0.52, 0.26, 0.88), brass_mat, Vector3(14, 0, side * 6.0), plane)
		# Inner vertical tail fin
		_vfx_box(Vector3(0.028, 0.24, 0.22), Vector3(side * 0.22, 0.22, 0.85), body_mat, Vector3(14, 0, 0), plane)
	# Tail strobe beacon
	_vfx_cyl(0.022, 0.022, 0.04, Vector3(0, 0.04, 1.09), glow_gold, Vector3(90, 0, 0), plane)

	# Iconic spinning AWACS radar rotodome on twin V-struts atop fuselage!
	for side in [-1.0, 1.0]:
		_vfx_box(Vector3(0.035, 0.28, 0.12), Vector3(side * 0.09, 0.24, 0.16), dark_mat, Vector3(0, 0, -side * 16.0), plane)
	var rotodome := Node3D.new()
	rotodome.position = Vector3(0, 0.39, 0.16)
	plane.add_child(rotodome)
	_vfx_cyl(0.46, 0.52, 0.065, Vector3(0, -0.01, 0), body_mat, Vector3.ZERO, rotodome)
	_vfx_cyl(0.28, 0.46, 0.045, Vector3(0, 0.045, 0), body_mat, Vector3.ZERO, rotodome)
	_vfx_cyl(0.14, 0.22, 0.03, Vector3(0, 0.075, 0), brass_mat, Vector3.ZERO, rotodome)
	_vfx_box(Vector3(0.96, 0.038, 0.095), Vector3(0, 0.035, 0), glow_gold, Vector3.ZERO, rotodome)
	_vfx_cyl(0.035, 0.035, 0.04, Vector3(0, 0.10, 0), red_nav, Vector3.ZERO, rotodome)

	# Downward volumetric golden-cyan radar scanner cone (hidden until sweeping the 3x3 target!)
	var cone := MeshInstance3D.new()
	var cmesh := CylinderMesh.new()
	cmesh.top_radius = 0.14
	cmesh.bottom_radius = 1.68
	cmesh.height = 2.65
	cmesh.radial_segments = 16
	cmesh.rings = 1
	cone.mesh = cmesh
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cone_mat := StandardMaterial3D.new()
	cone_mat.albedo_color = Color(1.0, 0.90, 0.42, 0.0)
	cone_mat.emission_enabled = true
	cone_mat.emission = Color("#5CE1E6")
	cone_mat.emission_energy_multiplier = 1.35
	cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cone.material_override = cone_mat
	cone.position = Vector3(0, -1.40, -0.05)
	plane.add_child(cone)

	return {"node": plane, "rotodome": rotodome, "props": props, "cone_mat": cone_mat}

func _vfx_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3, parent: Node3D) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

func _vfx_cyl(top_r: float, bot_r: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3, parent: Node3D) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bot_r
	c.height = height
	c.radial_segments = 12
	c.rings = 1
	mi.mesh = c
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.material_override = mat

func _spawn_sonar_cell_flash(world_pos: Vector3, detected: bool) -> void:
	_ensure_vfx_meshes()
	# Flashes each scanned cell as the AWACS scanner cone passes over it
	var col := Color("#FFE66D") if detected else Color("#4CE0F5")
	var tile := MeshInstance3D.new()
	tile.mesh = _vfx_sonar_tile
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.72 if detected else 0.42)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.4 if detected else 1.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tile.material_override = mat
	tile.position = world_pos + Vector3(0, 0.12, 0)
	_vfx_container.add_child(tile)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.65 if detected else 0.42)
	tw.chain().tween_callback(tile.queue_free)

	if detected:
		# Tall golden lock-on light pillar bursting upward when enemy ship cell is detected!
		var pillar := MeshInstance3D.new()
		pillar.mesh = _vfx_sonar_pillar
		pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(1.0, 0.90, 0.35, 0.82)
		pmat.emission_enabled = true
		pmat.emission = Color("#FFE66D")
		pmat.emission_energy_multiplier = 2.6
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pillar.material_override = pmat
		pillar.position = world_pos + Vector3(0, 0.85, 0)
		pillar.scale = Vector3(0.35, 0.1, 0.35)
		_vfx_container.add_child(pillar)

		var ptw := create_tween()
		ptw.tween_property(pillar, "scale", Vector3(1.0, 1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ptw.tween_property(pmat, "albedo_color:a", 0.0, 0.55)
		ptw.parallel().tween_property(pillar, "scale", Vector3(0.25, 1.25, 0.25), 0.55)
		ptw.tween_callback(pillar.queue_free)

func play_awacs_sonar_flyby(
	from_board: DioramaBoard3D,
	to_board: DioramaBoard3D,
	cx: int,
	cy: int,
	scanned_cells: Array
) -> void:
	var target_world := to_board.cell_to_world(cx, cy, 0.15)
	var dir_x := 1.0 if target_world.x >= from_board.global_position.x else -1.0

	# Curved cinematic flight path: launch from allied side -> low sweep over 3x3 -> climb out far side
	var p0 := from_board.global_position + Vector3(-dir_x * 4.5, 4.6, 5.2)
	var p1 := Vector3(target_world.x - dir_x * 5.2, 2.75, target_world.z + 1.8)
	var p2 := Vector3(target_world.x + dir_x * 5.2, 2.75, target_world.z - 1.6)
	var p3 := Vector3(target_world.x + dir_x * 13.5, 7.2, target_world.z - 6.8)

	var awacs := _create_awacs_aircraft()
	var plane: Node3D = awacs["node"]
	var rotodome: Node3D = awacs["rotodome"]
	var props: Array = awacs.get("props", [])
	var cone_mat: StandardMaterial3D = awacs["cone_mat"]
	plane.position = p0
	_vfx_container.add_child(plane)

	var state := {
		"last_trail": 0.0,
		"wave_fired": false,
		"cells_revealed": false
	}

	var total_dur := 2.25
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(plane):
			return
		# Cubic Bezier interpolation for silky-smooth aviation flight path
		var pos := _cubic_bezier(p0, p1, p2, p3, t)
		var next_pos := _cubic_bezier(p0, p1, p2, p3, minf(1.0, t + 0.015))

		plane.position = pos
		if next_pos.distance_squared_to(pos) > 0.0001:
			plane.look_at(next_pos, Vector3.UP)
			# Dynamic banking roll into entry & climb-out turns
			var bank := sin(t * PI * 2.0) * 0.34 * dir_x
			plane.rotate_object_local(Vector3.FORWARD, bank)

		# Frame-rate independent AWACS radar rotodome & twin propeller spin
		rotodome.rotation.y = t * TAU * 5.0
		for prop in props:
			if is_instance_valid(prop):
				prop.rotation.z = t * TAU * 20.0

		# Power on downward golden-cyan scanner cone smoothly during the low-pass sweep (t = 0.25..0.75)
		var scan_alpha := 0.0
		if t >= 0.25 and t <= 0.75:
			scan_alpha = sin(((t - 0.25) / 0.50) * PI) * 0.32
		cone_mat.albedo_color.a = scan_alpha

		# Wingtip contrails
		if t - float(state["last_trail"]) >= 0.048:
			state["last_trail"] = t
			for wing_x in [-1.42, 1.42]:
				var wtip := plane.to_global(Vector3(wing_x, 0.14, 0.14))
				_spawn_trail_puff(wtip, Color("#FFE66D") if scan_alpha > 0.05 else Color("#B8E6FF"))

		# Fire expanding sonar rings & staggered 3x3 cell scan flashes right as aircraft crosses target center!
		if t >= 0.44 and not bool(state["wave_fired"]):
			state["wave_fired"] = true
			spawn_sonar_wave(target_world)

		if t >= 0.48 and not bool(state["cells_revealed"]):
			state["cells_revealed"] = true
			if is_instance_valid(to_board):
				for cell_info in scanned_cells:
					var sx := int(cell_info["x"])
					var sy := int(cell_info["y"])
					var det := bool(cell_info.get("detected", false))
					_spawn_sonar_cell_flash(to_board.cell_to_world(sx, sy, 0.08), det)
	, 0.0, 1.0, total_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(plane):
			plane.queue_free()
	)
