class_name DioramaVFX3D
extends Node3D

var camera_shake_cb: Callable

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

static func ensure_shared_resources() -> void:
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

func _trigger_shake(intensity: float) -> void:
	if camera_shake_cb.is_valid():
		camera_shake_cb.call(intensity)

func spawn_projectile_arc(
	from_world: Vector3,
	to_world: Vector3,
	color: Color,
	duration: float = 0.38,
	is_hit: bool = false,
	auto_impact: bool = true
) -> void:
	ensure_shared_resources()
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
	add_child(shell)

	var mid := (from_world + to_world) * 0.5 + Vector3(0, 4.4, 0)
	var trail_state := {"last_t": 0.0}
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(shell):
			return
		var pos := from_world.lerp(mid, t).lerp(mid.lerp(to_world, t), t)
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
				_trigger_shake(0.36)
	)

func spawn_missile_arc(
	from_world: Vector3,
	to_world: Vector3,
	duration: float = 0.62,
	is_hit: bool = false,
	auto_impact: bool = true
) -> void:
	ensure_shared_resources()
	var launch_pos := from_world + Vector3(randf_range(-0.55, 0.55), 0.0, randf_range(-0.55, 0.55))
	_spawn_muzzle_flash(launch_pos, Color("#FF7A29"))
	_spawn_missile_smoke_puff(launch_pos, 0.24)

	var missile := Node3D.new()
	missile.position = launch_pos
	add_child(missile)

	var body := MeshInstance3D.new()
	body.mesh = _vfx_missile_body
	body.rotation_degrees = Vector3(-90, 0, 0)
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
		var next_pos := _cubic_bezier(p0, p1, p2, p3, minf(1.0, t + 0.025))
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
			_trigger_shake(0.32 if is_hit else 0.14)
	)

func _cubic_bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var u := 1.0 - t
	return (u * u * u) * p0 + (3.0 * u * u * t) * p1 + (3.0 * u * t * t) * p2 + (t * t * t) * p3

func _spawn_missile_smoke_puff(pos: Vector3, base_scale: float = 0.15) -> void:
	ensure_shared_resources()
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
	add_child(puff)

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
	add_child(mother)

	var m_trail := {"last_t": 0.0}
	var tw_m := create_tween()
	tw_m.tween_method(func(t: float) -> void:
		if not is_instance_valid(mother):
			return
		var pos := launch_pos.lerp(arc_mid, t).lerp(arc_mid.lerp(split_pos, t), t)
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
			add_child(sub)

			var side_perp := Vector3(-horiz_dir.z, 0.0, horiz_dir.x)
			var fan_sign := float(idx - 1)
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
					_trigger_shake(0.32)
			)
	)

func _build_torpedo_node(scale_mult: float = 1.0) -> Node3D:
	ensure_shared_resources()
	var root := Node3D.new()
	root.scale = Vector3.ONE * scale_mult

	var body := MeshInstance3D.new()
	body.mesh = _vfx_torp_body
	body.rotation_degrees = Vector3(90, 0, 0)
	body.material_override = _vfx_torp_body_mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(body)

	var band := MeshInstance3D.new()
	band.mesh = _vfx_torp_band
	band.rotation_degrees = Vector3(90, 0, 0)
	band.position = Vector3(0, 0, -0.18)
	band.material_override = _vfx_torp_band_mat
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(band)

	var nose := MeshInstance3D.new()
	nose.mesh = _vfx_torp_nose
	nose.rotation_degrees = Vector3(90, 0, 0)
	nose.position = Vector3(0, 0, -0.28)
	nose.material_override = _vfx_torp_body_mat
	nose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(nose)

	var prop := MeshInstance3D.new()
	prop.mesh = _vfx_torp_prop
	prop.position = Vector3(0, 0, 0.32)
	prop.material_override = _vfx_torp_prop_mat
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(prop)

	return root

func _spawn_torpedo_wake_puff(pos: Vector3, base_scale: float = 0.14) -> void:
	ensure_shared_resources()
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
	add_child(puff)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(puff, "scale", Vector3(base_scale * 2.4, base_scale * 0.19, base_scale * 2.4), 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(a: float) -> void:
		mat.albedo_color.a = a
	, 0.68, 0.0, 0.45)
	tw.chain().tween_callback(puff.queue_free)

func play_flare_parachute_drop(target_world: Vector3, enemy_detected: bool, duration: float = 0.92) -> void:
	ensure_shared_resources()
	var flare_root := Node3D.new()
	var start_pos := target_world + Vector3(0.45, 9.2, -0.35)
	var end_pos := target_world + Vector3(0.0, 0.45, 0.0)
	flare_root.position = start_pos
	add_child(flare_root)

	var canopy := MeshInstance3D.new()
	canopy.mesh = _vfx_flare_canopy
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	canopy.position = Vector3(0.0, 0.72, 0.0)
	var c_mat := StandardMaterial3D.new()
	c_mat.albedo_color = Color("#E8E2D0")
	c_mat.roughness = 0.85
	canopy.material_override = c_mat
	flare_root.add_child(canopy)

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

	var canister := MeshInstance3D.new()
	canister.mesh = _vfx_flare_canister
	canister.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var can_mat := StandardMaterial3D.new()
	can_mat.albedo_color = Color("#C89B54")
	can_mat.metallic = 0.75
	can_mat.roughness = 0.32
	canister.material_override = can_mat
	flare_root.add_child(canister)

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
	ensure_shared_resources()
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
	add_child(flash)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(flash, "scale", Vector3.ONE * (0.28 * 2.2), 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.14)
	tw.chain().tween_callback(flash.queue_free)

func _spawn_trail_puff(pos: Vector3, color: Color) -> void:
	ensure_shared_resources()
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
	add_child(puff)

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
	ensure_shared_resources()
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
	add_child(plume)

	var ptw := create_tween()
	ptw.tween_property(plume, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ptw.parallel().tween_property(plume, "position:y", world_pos.y + 0.55, 0.16)
	ptw.tween_property(plume, "scale", Vector3(1.3, 0.08, 1.3), 0.30).set_ease(Tween.EASE_IN)
	ptw.parallel().tween_property(plume, "position:y", world_pos.y + 0.05, 0.30)
	ptw.parallel().tween_property(pmat, "albedo_color:a", 0.0, 0.30)
	ptw.tween_callback(plume.queue_free)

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
		add_child(ring)

		var tw := create_tween()
		if delay > 0.0:
			tw.tween_interval(delay)
		tw.set_parallel(true)
		tw.tween_property(ring, "scale", Vector3(3.1, 1.0, 3.1), 0.48).set_ease(Tween.EASE_OUT)
		tw.tween_property(rmat, "albedo_color:a", 0.0, 0.48)
		tw.chain().tween_callback(ring.queue_free)

func _spawn_hit_explosion(world_pos: Vector3) -> void:
	ensure_shared_resources()
	# 1. Fiery blast core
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
	add_child(core)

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
	add_child(ring)

	var rtw := create_tween()
	rtw.set_parallel(true)
	rtw.tween_property(ring, "scale", Vector3(3.4, 1.0, 3.4), 0.42).set_ease(Tween.EASE_OUT)
	rtw.tween_property(rmat, "albedo_color:a", 0.0, 0.42)
	rtw.chain().tween_callback(ring.queue_free)

	# 3. Flying golden-orange sparks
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
		add_child(spark)

		var ang := (float(i) / float(spark_count)) * TAU + randf_range(-0.3, 0.3)
		var dist := randf_range(0.85, 1.65)
		var peak_y := randf_range(0.95, 1.75)
		var end_pos := world_pos + Vector3(cos(ang) * dist, 0.04, sin(ang) * dist)
		var mid_pos := (spark.position + end_pos) * 0.5 + Vector3(0, peak_y, 0)
		var start_pos := spark.position

		var stw := create_tween()
		stw.tween_method(func(t: float) -> void:
			if is_instance_valid(spark):
				spark.position = start_pos.lerp(mid_pos, t).lerp(mid_pos.lerp(end_pos, t), t)
				spark.rotation.x = t * 6.5
		, 0.0, 1.0, 0.48)
		stw.tween_callback(spark.queue_free)

	# 4. Rising dark smoke puffs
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
		add_child(smoke)

		var mtw := create_tween()
		mtw.set_parallel(true)
		mtw.tween_property(smoke, "position:y", smoke.position.y + randf_range(1.1, 1.7), 0.78).set_ease(Tween.EASE_OUT)
		mtw.tween_property(smoke, "scale", Vector3(2.2, 2.2, 2.2), 0.78)
		mtw.chain().tween_callback(smoke.queue_free)

func spawn_evac_water_disturbance(world_positions: Array) -> void:
	ensure_shared_resources()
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
			add_child(ring)

			var delay := stagger + float(ring_i) * 0.16
			var tw := create_tween()
			if delay > 0.0:
				tw.tween_interval(delay)
			tw.tween_property(ring, "scale", Vector3(2.35, 0.35, 2.35), 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(rmat, "albedo_color:a", 0.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(ring.queue_free)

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
		add_child(foam)

		var ftw := create_tween()
		if stagger > 0.0:
			ftw.tween_interval(stagger)
		ftw.tween_property(foam, "scale", Vector3(0.58, 0.03, 0.58), 0.58).set_ease(Tween.EASE_OUT)
		ftw.parallel().tween_property(fmat, "albedo_color:a", 0.0, 0.58)
		ftw.tween_callback(foam.queue_free)

func spawn_sunk_smoke_burst(world_positions: Array) -> void:
	ensure_shared_resources()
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
			add_child(puff)

			var tw := create_tween()
			tw.tween_property(puff, "position:y", puff.position.y + randf_range(1.25, 1.95), 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(puff, "scale", Vector3.ONE * randf_range(1.65, 2.25), 1.35)
			tw.tween_callback(puff.queue_free)

func spawn_sonar_wave(world_pos: Vector3) -> void:
	ensure_shared_resources()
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
		add_child(ring)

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

	_vfx_cyl(0.145, 0.145, 1.05, Vector3(0, 0.01, -0.02), body_mat, Vector3(90, 0, 0), plane)
	_vfx_cyl(0.06, 0.145, 0.62, Vector3(0, 0.02, 0.78), body_mat, Vector3(90, 0, 0), plane)
	_vfx_cyl(0.025, 0.138, 0.44, Vector3(0, -0.005, -0.74), body_mat, Vector3(-90, 0, 0), plane)
	_vfx_cyl(0.006, 0.055, 0.14, Vector3(0, -0.01, -0.98), dark_mat, Vector3(-90, 0, 0), plane)

	_vfx_box(Vector3(0.14, 0.06, 0.86), Vector3(0, -0.10, -0.04), belly_mat, Vector3.ZERO, plane)
	_vfx_box(Vector3(0.08, 0.055, 0.82), Vector3(0, 0.145, 0.08), belly_mat, Vector3.ZERO, plane)
	for side in [-1.0, 1.0]:
		_vfx_box(Vector3(0.018, 0.032, 1.12), Vector3(side * 0.142, 0.01, 0.02), brass_mat, Vector3.ZERO, plane)

	_vfx_box(Vector3(0.19, 0.085, 0.24), Vector3(0, 0.105, -0.49), glass_mat, Vector3(22, 0, 0), plane)
	_vfx_box(Vector3(0.21, 0.065, 0.14), Vector3(0, 0.105, -0.36), glass_mat, Vector3(6, 0, 0), plane)
	_vfx_box(Vector3(0.15, 0.03, 0.16), Vector3(0, 0.145, -0.37), dark_mat, Vector3.ZERO, plane)

	for side in [-1.0, 1.0]:
		_vfx_box(Vector3(1.18, 0.042, 0.34), Vector3(side * 0.62, 0.095, 0.02), body_mat, Vector3(0, -side * 9.0, side * 3.5), plane)
		_vfx_box(Vector3(0.46, 0.032, 0.22), Vector3(side * 1.24, 0.125, 0.11), body_mat, Vector3(0, -side * 12.0, side * 4.5), plane)
		_vfx_box(Vector3(1.14, 0.045, 0.065), Vector3(side * 0.62, 0.098, -0.12), brass_mat, Vector3(0, -side * 9.0, side * 3.5), plane)
		_vfx_box(Vector3(0.028, 0.18, 0.16), Vector3(side * 1.46, 0.20, 0.14), brass_mat, Vector3(12, 0, -side * 18.0), plane)
		_vfx_cyl(0.028, 0.028, 0.04, Vector3(side * 1.46, 0.13, 0.10), green_nav if side > 0 else red_nav, Vector3(90, 0, 0), plane)

	var props: Array = []
	for side in [-1.0, 1.0]:
		var ex: float = float(side) * 0.50
		_vfx_cyl(0.072, 0.088, 0.56, Vector3(ex, 0.02, -0.06), dark_mat, Vector3(90, 0, 0), plane)
		_vfx_cyl(0.052, 0.074, 0.16, Vector3(ex, 0.02, -0.39), brass_mat, Vector3(-90, 0, 0), plane)
		_vfx_cyl(0.056, 0.056, 0.06, Vector3(ex, 0.02, 0.23), glow_cyan, Vector3(90, 0, 0), plane)
		var prop := Node3D.new()
		prop.position = Vector3(ex, 0.02, -0.45)
		plane.add_child(prop)
		_vfx_cyl(0.24, 0.24, 0.012, Vector3.ZERO, prop_blur_mat, Vector3(90, 0, 0), prop)
		_vfx_box(Vector3(0.46, 0.032, 0.016), Vector3.ZERO, dark_mat, Vector3.ZERO, prop)
		_vfx_box(Vector3(0.032, 0.46, 0.016), Vector3.ZERO, dark_mat, Vector3.ZERO, prop)
		props.append(prop)

	for side in [-1.0, 1.0]:
		_vfx_box(Vector3(0.56, 0.032, 0.22), Vector3(side * 0.28, 0.13, 0.86), body_mat, Vector3(0, -side * 8.0, side * 10.0), plane)
		_vfx_box(Vector3(0.032, 0.30, 0.26), Vector3(side * 0.52, 0.26, 0.88), brass_mat, Vector3(14, 0, side * 6.0), plane)
		_vfx_box(Vector3(0.028, 0.24, 0.22), Vector3(side * 0.22, 0.22, 0.85), body_mat, Vector3(14, 0, 0), plane)
	_vfx_cyl(0.022, 0.022, 0.04, Vector3(0, 0.04, 1.09), glow_gold, Vector3(90, 0, 0), plane)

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
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

func _spawn_sonar_cell_flash(world_pos: Vector3, detected: bool) -> void:
	ensure_shared_resources()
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
	add_child(tile)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.65 if detected else 0.42)
	tw.chain().tween_callback(tile.queue_free)

	if detected:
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
		add_child(pillar)

		var ptw := create_tween()
		ptw.tween_property(pillar, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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
	add_child(plane)

	var state := {
		"last_trail": 0.0,
		"wave_fired": false,
		"cells_revealed": false
	}

	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(plane):
			return
		var pos := _cubic_bezier(p0, p1, p2, p3, t)
		var next_pos := _cubic_bezier(p0, p1, p2, p3, minf(1.0, t + 0.015))

		plane.position = pos
		if next_pos.distance_squared_to(pos) > 0.0001:
			plane.look_at(next_pos, Vector3.UP)
			var bank := sin(t * PI * 2.0) * 0.34 * dir_x
			plane.rotate_object_local(Vector3.FORWARD, bank)

		rotodome.rotation.y = t * TAU * 5.0
		for prop in props:
			if is_instance_valid(prop):
				prop.rotation.z = t * TAU * 20.0

		var scan_alpha := 0.0
		if t >= 0.25 and t <= 0.75:
			scan_alpha = sin(((t - 0.25) / 0.50) * PI) * 0.32
		cone_mat.albedo_color.a = scan_alpha

		if t - float(state["last_trail"]) >= 0.048:
			state["last_trail"] = t
			for wing_x in [-1.42, 1.42]:
				var wtip := plane.to_global(Vector3(wing_x, 0.14, 0.14))
				_spawn_trail_puff(wtip, Color("#FFE66D") if scan_alpha > 0.05 else Color("#B8E6FF"))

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
	, 0.0, 1.0, 2.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(plane):
			plane.queue_free()
	)
