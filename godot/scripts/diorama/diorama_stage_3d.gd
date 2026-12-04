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
var _orbit_angle: float = 0.0
var _shake_amount: float = 0.0
var _base_cam_pos: Vector3 = Vector3(0, 17.5, 16.5)
var _base_cam_look: Vector3 = Vector3(0, 0.0, 0.5)

func _ready() -> void:
	_setup_environment()
	_setup_lighting()
	_setup_camera()
	_vfx_container = Node3D.new()
	_vfx_container.name = "VFX"
	add_child(_vfx_container)

func setup_layout(new_layout: StageLayout) -> void:
	layout = new_layout
	if allied_board != null:
		allied_board.queue_free()
		allied_board = null
	if enemy_board != null:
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

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8EB4D6")
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.38
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 1.1

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _setup_lighting() -> void:
	# Bright warm overhead studio lamp key light for crisp miniature readability
	var key := DirectionalLight3D.new()
	key.light_color = Color("#FFF3E0")
	key.light_energy = 1.75
	key.shadow_enabled = true
	key.shadow_blur = 1.5
	key.rotation_degrees = Vector3(-55, 30, 0)
	add_child(key)

	# Soft cool skylight fill so shaded sides of ships stay clearly legible
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#9AD4FF")
	fill.light_energy = 0.78
	fill.rotation_degrees = Vector3(-35, -135, 0)
	add_child(fill)

	# Subtle warm rim backlight to pop ship silhouettes off the dark sapphire ocean
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#FFD49E")
	rim.light_energy = 0.45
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
		old_table.queue_free()

	var table_root := Node3D.new()
	table_root.name = "WarTableBase"
	add_child(table_root)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#2A1D15") if layout == StageLayout.MENU_SHOWCASE else Color("#121A24")
	mat.roughness = 0.58 if layout == StageLayout.MENU_SHOWCASE else 0.68
	mat.metallic = 0.08 if layout == StageLayout.MENU_SHOWCASE else 0.22

	var table_mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(32.0, 0.6, 18.0) if layout == StageLayout.DUAL_BATTLE else Vector3(22.0, 0.6, 19.0)
	table_mi.mesh = box
	table_mi.position = Vector3(0, -0.52, 0)
	table_mi.material_override = mat
	table_root.add_child(table_mi)

	if layout == StageLayout.DUAL_BATTLE:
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

	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("#CFA052")
	brass.metallic = 0.85
	brass.roughness = 0.26

	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("#E6DCC4")
	paper.roughness = 0.88

	var blueprint := StandardMaterial3D.new()
	blueprint.albedo_color = Color("#193D5E")
	blueprint.roughness = 0.78

	var ink_line := StandardMaterial3D.new()
	ink_line.albedo_color = Color("#7AD7F0")
	ink_line.emission_enabled = true
	ink_line.emission = Color("#58C4E6")
	ink_line.emission_energy_multiplier = 0.4

	var dark_metal := StandardMaterial3D.new()
	dark_metal.albedo_color = Color("#1F252E")
	dark_metal.metallic = 0.65
	dark_metal.roughness = 0.35

	var crimson := StandardMaterial3D.new()
	crimson.albedo_color = Color("#C9343E")
	crimson.roughness = 0.4

	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color("#3D251A")
	leather.roughness = 0.72

	var lens_mat := StandardMaterial3D.new()
	lens_mat.albedo_color = Color("#1F6F9C")
	lens_mat.metallic = 0.9
	lens_mat.roughness = 0.1

	# 1. Brass Desk Outer Border Trim
	for b_cfg in [
		[Vector3(22.1, 0.14, 0.16), Vector3(0, -0.22, -9.5)],
		[Vector3(22.1, 0.14, 0.16), Vector3(0, -0.22, 9.5)],
		[Vector3(0.16, 0.14, 19.0), Vector3(-11.0, -0.22, 0)],
		[Vector3(0.16, 0.14, 19.0), Vector3(11.0, -0.22, 0)]
	]:
		_prop_box(b_cfg[0], b_cfg[1], brass)

	# 2. Naval Brass Compass (Right-Front corner: +7.8, +4.2)
	var comp_pos := Vector3(7.6, table_y, 3.8)
	_prop_cyl(0.86, 0.92, 0.22, comp_pos + Vector3(0, 0.11, 0), brass)
	_prop_cyl(0.72, 0.72, 0.04, comp_pos + Vector3(0, 0.23, 0), paper)
	# Compass cardinal ticks
	for t_pos in [Vector3(0.56, 0.26, 0), Vector3(-0.56, 0.26, 0), Vector3(0, 0.26, 0.56), Vector3(0, 0.26, -0.56)]:
		_prop_box(Vector3(0.10, 0.02, 0.10), comp_pos + t_pos, dark_metal)
	# Animated Compass Needle
	_compass_needle = Node3D.new()
	_compass_needle.position = comp_pos + Vector3(0, 0.27, 0)
	_props_container.add_child(_compass_needle)
	_prop_box(Vector3(0.58, 0.03, 0.09), Vector3(0.26, 0, 0), crimson, Vector3.ZERO, _compass_needle)
	_prop_box(Vector3(0.58, 0.03, 0.09), Vector3(-0.26, 0, 0), dark_metal, Vector3.ZERO, _compass_needle)
	_prop_cyl(0.09, 0.09, 0.08, Vector3.ZERO, brass, Vector3.ZERO, _compass_needle)

	# 3. Fanned Naval Documents, Blueprint Chart & Fountain Pen (Right side: +7.9, -2.0)
	_prop_box(Vector3(3.2, 0.04, 4.2), Vector3(7.9, table_y + 0.02, -1.8), leather, Vector3(0, -10, 0))
	_prop_box(Vector3(2.8, 0.03, 3.7), Vector3(7.95, table_y + 0.055, -1.75), paper, Vector3(0, -6, 0))
	_prop_box(Vector3(2.5, 0.03, 3.2), Vector3(7.75, table_y + 0.085, -2.05), blueprint, Vector3(0, 8, 0))
	# Blueprint schematic grid lines
	for i in range(4):
		_prop_box(Vector3(2.1, 0.015, 0.04), Vector3(7.75, table_y + 0.11, -3.0 + float(i) * 0.65), ink_line, Vector3(0, 8, 0))
	# Brass Paperweight on documents
	_prop_cyl(0.28, 0.34, 0.18, Vector3(8.55, table_y + 0.18, -3.1), brass)

	# Fountain Pen & Brass Ruler beside chart
	_prop_cyl(0.045, 0.055, 1.85, Vector3(6.8, table_y + 0.14, 0.8), dark_metal, Vector3(0, 28, 90))
	_prop_cyl(0.052, 0.052, 0.25, Vector3(7.2, table_y + 0.14, 0.58), brass, Vector3(0, 28, 90))
	_prop_box(Vector3(0.32, 0.04, 3.1), Vector3(9.45, table_y + 0.03, 1.6), brass, Vector3(0, -14, 0))

	# 4. Naval Officer Binoculars (Top-Left corner behind board: -7.5, -4.6)
	var bino := Node3D.new()
	bino.position = Vector3(-7.4, table_y + 0.24, -4.4)
	bino.rotation_degrees = Vector3(0, 32, 0)
	_props_container.add_child(bino)
	for bz in [-0.30, 0.30]:
		_prop_cyl(0.18, 0.25, 1.25, Vector3(0, 0, bz), dark_metal, Vector3(0, 0, 90), bino)
		_prop_cyl(0.21, 0.21, 0.08, Vector3(-0.62, 0, bz), brass, Vector3(0, 0, 90), bino)
		_prop_cyl(0.16, 0.16, 0.04, Vector3(-0.65, 0, bz), lens_mat, Vector3(0, 0, 90), bino)
	_prop_box(Vector3(0.45, 0.10, 0.52), Vector3(0.05, 0.06, 0), brass, Vector3.ZERO, bino)

	# 5. Officer Ceramic Coffee Mug & Tactical Folder (Left-Front: -7.6, +3.6)
	var mug_pos := Vector3(-7.6, table_y, 3.6)
	_prop_cyl(0.54, 0.54, 0.04, mug_pos + Vector3(0, 0.02, 0), brass)
	_prop_cyl(0.38, 0.34, 0.72, mug_pos + Vector3(0, 0.40, 0), paper)
	_prop_cyl(0.32, 0.32, 0.04, mug_pos + Vector3(0, 0.73, 0), leather)
	_prop_box(Vector3(0.12, 0.36, 0.08), mug_pos + Vector3(0.42, 0.40, 0), paper)

	# Extra stack of mission files & red tactical markers (-7.8, -0.4)
	_prop_box(Vector3(2.4, 0.12, 3.0), Vector3(-7.9, table_y + 0.06, -0.4), leather, Vector3(0, 12, 0))
	_prop_box(Vector3(2.2, 0.03, 2.7), Vector3(-7.85, table_y + 0.135, -0.35), paper, Vector3(0, 16, 0))
	for px in [0, 1, 2]:
		_prop_cyl(0.08, 0.10, 0.26, Vector3(-6.9 + float(px) * 0.28, table_y + 0.13, 1.9), crimson if px < 2 else brass)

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

func _prop_cyl(top_r: float, bot_r: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bot_r
	c.height = height
	c.radial_segments = 16
	mi.mesh = c
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	(parent if parent != null else _props_container).add_child(mi)
	return mi

func _process(delta: float) -> void:
	if layout == StageLayout.MENU_SHOWCASE:
		_orbit_angle += delta * 0.18
		var r := 15.6
		var pos := Vector3(cos(_orbit_angle) * r, 10.6, sin(_orbit_angle) * r)
		camera.look_at_from_position(pos, _base_cam_look, Vector3.UP)
		if _compass_needle != null:
			_compass_needle.rotation.y = sin(_orbit_angle * 2.5) * 0.25
		return

	if _shake_amount > 0.001:
		_shake_amount = maxf(0.0, _shake_amount - delta * 2.8)
		var offset := Vector3(
			randf_range(-1.0, 1.0) * _shake_amount,
			randf_range(-0.6, 0.6) * _shake_amount,
			randf_range(-1.0, 1.0) * _shake_amount
		)
		camera.look_at_from_position(_base_cam_pos + offset, _base_cam_look, Vector3.UP)

func add_camera_shake(intensity: float = 0.35) -> void:
	_shake_amount = minf(0.85, _shake_amount + intensity)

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
	is_hit: bool = false
) -> void:
	var shell := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.18
	sph.height = 0.36
	shell.mesh = sph
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.6
	shell.material_override = mat
	shell.position = from_world
	_vfx_container.add_child(shell)

	var mid := (from_world + to_world) * 0.5 + Vector3(0, 4.2, 0)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(shell):
			return
		var a := from_world.lerp(mid, t)
		var b := mid.lerp(to_world, t)
		shell.position = a.lerp(b, t)
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(shell):
			shell.queue_free()
		spawn_impact_burst(to_world, is_hit)
		if is_hit:
			add_camera_shake(0.32)
	)

func spawn_impact_burst(world_pos: Vector3, is_hit: bool) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.16
	torus.outer_radius = 0.28
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	var col := Color("#FF6B35") if is_hit else Color("#80EDFF")
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.position = world_pos + Vector3(0, 0.12, 0)
	_vfx_container.add_child(ring)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(2.8, 1.0, 2.8), 0.42).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.42)
	tw.chain().tween_callback(ring.queue_free)

func spawn_sonar_wave(world_pos: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.3
	torus.outer_radius = 0.42
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.9, 0.4, 0.9)
	mat.emission_enabled = true
	mat.emission = Color("#FFE66D")
	mat.emission_energy_multiplier = 2.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.position = world_pos + Vector3(0, 0.18, 0)
	_vfx_container.add_child(ring)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(4.5, 1.0, 4.5), 0.65).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.65)
	tw.chain().tween_callback(ring.queue_free)
