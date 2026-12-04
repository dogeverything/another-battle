class_name DioramaStage3D
extends Node3D

enum StageLayout { MENU_SHOWCASE, SINGLE_DEPLOY, DUAL_BATTLE }

var layout: StageLayout = StageLayout.DUAL_BATTLE
var camera: Camera3D
var allied_board: DioramaBoard3D
var enemy_board: DioramaBoard3D

var _vfx_container: Node3D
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
		_base_cam_pos = Vector3(11.0, 10.5, 11.0)
		_base_cam_look = Vector3(0, 0.3, 0)
		camera.fov = 34.0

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
	mat.albedo_color = Color("#121A24")
	mat.roughness = 0.68
	mat.metallic = 0.22

	var table_mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(32.0, 0.6, 18.0) if layout == StageLayout.DUAL_BATTLE else Vector3(18.0, 0.6, 18.0)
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

func _process(delta: float) -> void:
	if layout == StageLayout.MENU_SHOWCASE:
		_orbit_angle += delta * 0.22
		var r := 14.5
		var pos := Vector3(cos(_orbit_angle) * r, 10.2, sin(_orbit_angle) * r)
		camera.look_at_from_position(pos, _base_cam_look, Vector3.UP)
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
