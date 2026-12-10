class_name NavalUnitMesh3D
extends Node3D

var unit_id: String = ""
var is_decoy: bool = false
var is_sunk: bool = false
var is_ghost: bool = false
var _bob_phase: float = 0.0
var _base_y: float = 0.04
var _radar_node: Node3D = null
var _model_root: Node3D = null
var _is_sinking_anim: bool = false
var _recoil_offset: float = 0.0

static var _steel_shader: Shader = null
static var _carrier_deck_tex: Texture2D = null

func _ready() -> void:
	_bob_phase = randf() * TAU

func _process(delta: float) -> void:
	if _model_root == null:
		return
	_bob_phase += delta * 1.85
	if _recoil_offset > 0.001:
		_recoil_offset = maxf(0.0, _recoil_offset - delta * 2.2)
	if _is_sinking_anim:
		return
	if is_sunk:
		_model_root.position.y = -0.15
		_model_root.rotation.z = 0.25
		_model_root.rotation.x = 0.12
	elif not is_ghost:
		_model_root.position.y = _base_y + sin(_bob_phase) * 0.018 - _recoil_offset * 0.08
		_model_root.rotation.z = sin(_bob_phase * 0.7) * 0.014 + sin(_recoil_offset * 18.0) * _recoil_offset * 0.14
		_model_root.rotation.x = cos(_bob_phase * 0.5) * 0.010
	if _radar_node != null and not is_sunk:
		_radar_node.rotate_y(delta * 2.0)

func play_hit_recoil() -> void:
	_recoil_offset = 1.0

func play_sink_sequence() -> void:
	if _model_root == null or _is_sinking_anim:
		return
	_is_sinking_anim = true
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_model_root, "rotation:z", 0.52, 0.80).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_model_root, "rotation:x", 0.22, 0.80).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_model_root, "position:y", -0.95, 0.82).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

func build_from_unit(unit: Dictionary, commander_id: String, ghost_mode: bool = false, ghost_valid: bool = true) -> void:
	unit_id = String(unit.get("id", ""))
	is_decoy = bool(unit.get("isDecoy", false))
	is_sunk = bool(unit.get("isSunk", false))
	is_ghost = ghost_mode

	for child in get_children():
		child.queue_free()

	_model_root = Node3D.new()
	add_child(_model_root)
	_radar_node = null

	if _steel_shader == null:
		_steel_shader = load("res://shaders/naval_steel.gdshader")

	var cmd := GameConstants.get_commander(commander_id)
	var hull_col: Color = cmd.get("hullColor", Color("#9FB2C2"))
	var deck_col: Color = cmd.get("deckColor", Color("#465461"))
	var sec_col: Color = cmd.get("secondaryColor", Color("#24527A"))
	var trim_col: Color = cmd.get("trimColor", Color("#00D8E8"))

	if is_sunk:
		hull_col = Color("#24282E")
		deck_col = Color("#2A2625")
		sec_col = Color("#3D2524")
		trim_col = Color("#6B2828")

	var mats := {
		"hull": _make_steel_mat(hull_col, 0.42, 0.70, 0.0, ghost_mode, ghost_valid, is_decoy),
		"deck": _make_steel_mat(deck_col, 0.22, 0.84, 1.0, ghost_mode, ghost_valid, is_decoy),
		"sec": _make_steel_mat(sec_col, 0.38, 0.66, 0.0, ghost_mode, ghost_valid, is_decoy),
		"gunmetal": _make_steel_mat(Color("#2E353E"), 0.72, 0.46, 0.0, ghost_mode, ghost_valid, is_decoy),
		"boot": _make_steel_mat(Color("#5C2323"), 0.18, 0.80, 0.0, ghost_mode, ghost_valid, is_decoy),
		"glass": _make_std_mat(Color("#1A3A4F"), 0.75, 0.14, ghost_mode, ghost_valid, is_decoy, true, 0.42),
		"white": _make_steel_mat(Color("#DCE3E8"), 0.15, 0.76, 1.0, ghost_mode, ghost_valid, is_decoy),
		"lifeboat": _make_std_mat(Color("#E6EBF0"), 0.1, 0.6, ghost_mode, ghost_valid, is_decoy, false),
		"trim": _make_std_mat(trim_col, 0.4, 0.35, ghost_mode, ghost_valid, is_decoy, true, 0.85),
		"red_nav": _make_std_mat(Color("#FF3B5C"), 0.1, 0.25, ghost_mode, ghost_valid, is_decoy, true, 1.2),
		"green_nav": _make_std_mat(Color("#2CEAA3"), 0.1, 0.25, ghost_mode, ghost_valid, is_decoy, true, 1.2)
	}

	var unit_type := String(unit.get("type", "ship"))
	var size := int(unit.get("size", 2))
	var orientation := String(unit.get("orientation", "H"))

	if unit_type == "base" and not bool(unit.get("isSplitPart", false)):
		_build_command_base(commander_id, mats)
	else:
		var length := float(size) - 0.14
		var center_x := (float(size) - 1.0) * 0.5

		if size >= 5:
			_build_carrier(size, commander_id, mats)
		elif size == 4:
			_build_battleship(size, commander_id, mats)
		elif size == 3:
			_build_cruiser(size, commander_id, mats)
		elif size == 2:
			_build_scout(size, commander_id, mats)
		else:
			_build_gunboat(commander_id, mats)

		_add_faction_ship_signature(commander_id, size, center_x, length, mats)

		if orientation == "V":
			_model_root.rotation.y = -PI * 0.5

func _make_steel_mat(
	col: Color,
	metallic: float,
	roughness: float,
	is_deck_val: float,
	ghost_mode: bool,
	ghost_valid: bool,
	decoy: bool
) -> Material:
	if ghost_mode or (decoy and not is_sunk):
		return _make_std_mat(col, metallic, roughness, ghost_mode, ghost_valid, decoy, false)
	var sm := ShaderMaterial.new()
	sm.shader = _steel_shader
	sm.set_shader_parameter("base_color", col)
	sm.set_shader_parameter("metallic_val", metallic)
	sm.set_shader_parameter("roughness_val", roughness)
	sm.set_shader_parameter("is_deck", is_deck_val)
	sm.set_shader_parameter("panel_scale", 3.4)
	sm.set_shader_parameter("weather_strength", 0.24)
	return sm

func _make_std_mat(
	col: Color,
	metallic: float,
	roughness: float,
	ghost_mode: bool,
	ghost_valid: bool,
	decoy: bool,
	emissive: bool = false,
	emission_energy: float = 0.9
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ghost_mode:
		var gcol := Color(0.1, 0.95, 0.65, 0.55) if ghost_valid else Color(1.0, 0.25, 0.32, 0.58)
		m.albedo_color = gcol
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = gcol
		m.emission_energy_multiplier = 0.7
		return m

	if decoy and not is_sunk:
		var pcol := Color(0.75, 0.48, 1.0, 0.66)
		m.albedo_color = pcol
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color("#C77DFF")
		m.emission_energy_multiplier = 0.95
		m.roughness = 0.25
		return m

	m.albedo_color = col
	m.metallic = metallic
	m.roughness = roughness
	if emissive and not is_sunk:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emission_energy
	return m

func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	(parent if parent != null else _model_root).add_child(mi)
	return mi

func _add_cyl(top_r: float, bot_r: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bot_r
	cyl.height = height
	cyl.radial_segments = 14
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	(parent if parent != null else _model_root).add_child(mi)
	return mi

func _add_sphere(radius: float, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	mi.mesh = sph
	mi.material_override = mat
	mi.position = pos
	(parent if parent != null else _model_root).add_child(mi)
	return mi

func _create_flared_hull_mesh(length: float, beam: float, height: float, bottom_taper: float = 0.82) -> ArrayMesh:
	# Smooth 16-point curved naval hull profile: gracefully rounded prow, smooth beam curve, beveled stern
	var hl := length * 0.5
	var hb := beam * 0.5

	# Half-profile from bow (+X) to stern (-X): [x_norm (-1..1), z_norm (0..1)]
	var profile := [
		[1.00, 0.14],
		[0.93, 0.42],
		[0.80, 0.72],
		[0.60, 0.92],
		[0.30, 1.00],
		[-0.35, 0.98],
		[-0.72, 0.88],
		[-0.94, 0.70],
		[-1.00, 0.54]
	]

	var top_pts: Array[Vector3] = []
	var bot_pts: Array[Vector3] = []

	# Right side (bow -> stern, +Z)
	for p in profile:
		var xn: float = p[0]
		var zn: float = p[1]
		var x_top := xn * hl
		var x_bot := (xn * hl - 0.12) if xn > 0.7 else (xn * hl + 0.04 if xn < -0.7 else xn * hl)
		top_pts.append(Vector3(x_top, height, zn * hb))
		bot_pts.append(Vector3(x_bot, 0.0, zn * hb * bottom_taper))

	# Left side (stern -> bow, -Z)
	for i in range(profile.size() - 1, -1, -1):
		var p = profile[i]
		var xn: float = p[0]
		var zn: float = p[1]
		var x_top := xn * hl
		var x_bot := (xn * hl - 0.12) if xn > 0.7 else (xn * hl + 0.04 if xn < -0.7 else xn * hl)
		top_pts.append(Vector3(x_top, height, -zn * hb))
		bot_pts.append(Vector3(x_bot, 0.0, -zn * hb * bottom_taper))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var n := top_pts.size()
	for i in range(n):
		var j := (i + 1) % n
		var t0: Vector3 = top_pts[i]
		var t1: Vector3 = top_pts[j]
		var b0: Vector3 = bot_pts[i]
		var b1: Vector3 = bot_pts[j]
		st.add_vertex(t0); st.add_vertex(b1); st.add_vertex(t1)
		st.add_vertex(t0); st.add_vertex(b0); st.add_vertex(b1)

	var top_center := Vector3(0.0, height, 0.0)
	for i in range(n):
		var j := (i + 1) % n
		st.add_vertex(top_center); st.add_vertex(top_pts[i]); st.add_vertex(top_pts[j])

	st.generate_normals()
	return st.commit()

func _add_sculpted_hull(length: float, width: float, height: float, center_x: float, mats: Dictionary) -> void:
	# Anti-fouling dark red waterline boot
	var boot_mi := MeshInstance3D.new()
	boot_mi.mesh = _create_flared_hull_mesh(length - 0.06, width * 0.88, 0.075, 0.86)
	boot_mi.material_override = mats["boot"]
	boot_mi.position = Vector3(center_x, 0.0, 0.0)
	_model_root.add_child(boot_mi)

	# Main angled steel warship hull
	var hull_mi := MeshInstance3D.new()
	hull_mi.mesh = _create_flared_hull_mesh(length, width, height, 0.82)
	hull_mi.material_override = mats["hull"]
	hull_mi.position = Vector3(center_x, 0.065, 0.0)
	_model_root.add_child(hull_mi)

	# Recessed anti-skid main deck plate sitting slightly inside the hull rim
	var deck_mi := MeshInstance3D.new()
	deck_mi.mesh = _create_flared_hull_mesh(length - 0.14, width * 0.86, 0.03, 1.0)
	deck_mi.material_override = mats["deck"]
	deck_mi.position = Vector3(center_x - 0.02, 0.065 + height, 0.0)
	_model_root.add_child(deck_mi)

func _add_nav_lights(x: float, y: float, half_z: float, mats: Dictionary) -> void:
	_add_sphere(0.032, Vector3(x, y, -half_z), mats["red_nav"])
	_add_sphere(0.032, Vector3(x, y, half_z), mats["green_nav"])

func _add_gun_turret(x: float, y: float, dir: float, barrels: int, mats: Dictionary) -> void:
	# Smooth rounded armored turret cupola with elevated cylindrical barrels
	_add_cyl(0.15, 0.19, 0.09, Vector3(x, y, 0), mats["gunmetal"])
	_add_cyl(0.13, 0.16, 0.11, Vector3(x - dir * 0.01, y + 0.06, 0), mats["hull"])
	_add_box(Vector3(0.18, 0.09, 0.18), Vector3(x + dir * 0.02, y + 0.06, 0), mats["sec"])
	var offsets := [0.0] if barrels == 1 else ([-0.052, 0.052] if barrels == 2 else [-0.070, 0.0, 0.070])
	for oz in offsets:
		_add_cyl(0.018, 0.023, 0.34, Vector3(x + dir * 0.24, y + 0.08, oz), mats["gunmetal"], Vector3(0, 0, (90.0 - 5.0) * dir))

func _add_bridge_windows(x: float, y: float, w: float, mats: Dictionary) -> void:
	_add_box(Vector3(0.04, 0.06, w), Vector3(x, y, 0), mats["glass"])

func _add_lifeboats(cx: float, y: float, half_z: float, mats: Dictionary) -> void:
	for side in [-1.0, 1.0]:
		_add_cyl(0.036, 0.036, 0.22, Vector3(cx, y, side * half_z), mats["lifeboat"], Vector3(0, 0, 90))
		_add_box(Vector3(0.08, 0.04, 0.06), Vector3(cx, y + 0.02, side * half_z), mats["sec"])

func _add_deck_crane(pos: Vector3, yaw_deg: float, mats: Dictionary) -> void:
	var crane := Node3D.new()
	crane.position = pos
	crane.rotation_degrees = Vector3(0, yaw_deg, 0)
	_model_root.add_child(crane)
	_add_cyl(0.05, 0.065, 0.16, Vector3(0, 0.08, 0), mats["sec"], Vector3.ZERO, crane)
	_add_box(Vector3(0.32, 0.035, 0.04), Vector3(0.14, 0.20, 0), mats["gunmetal"], Vector3(0, 0, 22), crane)

func _build_command_base(commander_id: String, mats: Dictionary) -> void:
	# Heavy steel-and-concrete cross sea-fortress (+ shape)
	_add_box(Vector3(2.84, 0.24, 0.78), Vector3(0, 0.12, 0), mats["hull"])
	_add_box(Vector3(0.78, 0.24, 2.84), Vector3(0, 0.12, 0), mats["hull"])
	_add_box(Vector3(2.68, 0.05, 0.64), Vector3(0, 0.265, 0), mats["deck"])
	_add_box(Vector3(0.64, 0.05, 2.68), Vector3(0, 0.265, 0), mats["deck"])
	# Dark waterline armored apron
	_add_box(Vector3(2.90, 0.07, 0.84), Vector3(0, 0.035, 0), mats["boot"])
	_add_box(Vector3(0.84, 0.07, 2.90), Vector3(0, 0.035, 0), mats["boot"])

	# Central octagonal AEGIS fortress tower
	_add_cyl(0.46, 0.62, 0.42, Vector3(0, 0.46, 0), mats["hull"])
	_add_cyl(0.36, 0.40, 0.22, Vector3(0, 0.76, 0), mats["sec"])
	# Armored glass command ring
	_add_cyl(0.37, 0.37, 0.07, Vector3(0, 0.78, 0), mats["glass"])
	_add_cyl(0.24, 0.28, 0.14, Vector3(0, 0.94, 0), mats["gunmetal"])

	# Rotating radar mast
	_radar_node = Node3D.new()
	_radar_node.position = Vector3(0, 1.12, 0)
	_model_root.add_child(_radar_node)
	_add_cyl(0.03, 0.05, 0.24, Vector3(0, -0.04, 0), mats["gunmetal"], Vector3.ZERO, _radar_node)
	_add_box(Vector3(0.64, 0.07, 0.06), Vector3(0, 0.06, 0), mats["white"], Vector3.ZERO, _radar_node)
	_add_box(Vector3(0.56, 0.03, 0.07), Vector3(0, 0.06, 0), mats["trim"], Vector3.ZERO, _radar_node)

	# 4 corner defense turrets & helipad on one arm
	for arm in [Vector3(-1.12, 0.32, 0), Vector3(1.12, 0.32, 0), Vector3(0, 0.32, -1.12)]:
		var d := 1.0 if arm.x >= 0 else -1.0
		_add_gun_turret(arm.x, arm.y, d, 2, mats)
	# Aft helipad on +Z arm + deck supply crane
	_add_cyl(0.25, 0.26, 0.03, Vector3(0, 0.31, 1.08), mats["gunmetal"])
	_add_box(Vector3(0.16, 0.035, 0.035), Vector3(0, 0.315, 1.08), mats["white"])
	_add_deck_crane(Vector3(-0.55, 0.29, 0.45), -35.0, mats)

	if commander_id == "SONAR":
		_add_sphere(0.22, Vector3(0, 1.24, 0), mats["white"])
	elif commander_id == "PHANTOM":
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.58
		torus.outer_radius = 0.64
		ring.mesh = torus
		ring.position = Vector3(0, 0.84, 0)
		ring.material_override = mats["trim"]
		_model_root.add_child(ring)
	elif commander_id == "FOG":
		_add_cyl(0.08, 0.11, 0.52, Vector3(-0.34, 0.82, -0.34), mats["sec"])
		_add_cyl(0.08, 0.11, 0.52, Vector3(0.34, 0.82, 0.34), mats["sec"])

func _build_carrier(size: int, _commander_id: String, mats: Dictionary) -> void:
	var length := float(size) - 0.14
	var cx := (float(size) - 1.0) * 0.5
	_add_sculpted_hull(length - 0.16, 0.72, 0.28, cx, mats)
	# Smooth wide flight deck with real textured non-skid carrier surface (runway, catapults, "01")
	_add_box(Vector3(length - 0.12, 0.06, 0.88), Vector3(cx, 0.375, 0), mats["deck"])
	_add_box(Vector3(length - 0.72, 0.055, 0.14), Vector3(cx - 0.18, 0.376, -0.44), mats["deck"])

	if not is_ghost and not is_decoy:
		if _carrier_deck_tex == null:
			_carrier_deck_tex = ThemeHelper.load_texture_safe("res://assets/textures/tex_carrier_deck.jpg")
		if _carrier_deck_tex != null:
			var deck_plane := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(length - 0.16, 0.86)
			deck_plane.mesh = pm
			var dmat := StandardMaterial3D.new()
			dmat.albedo_texture = _carrier_deck_tex
			dmat.albedo_color = Color("#505050") if is_sunk else Color("#E6E6E6")
			dmat.roughness = 0.86
			dmat.metallic = 0.14
			deck_plane.material_override = dmat
			deck_plane.position = Vector3(cx, 0.409, 0)
			_model_root.add_child(deck_plane)
	else:
		for i in range(5):
			_add_box(Vector3(0.45, 0.015, 0.035), Vector3(cx - 1.5 + float(i) * 0.78, 0.41, -0.10), mats["white"])

	# Deck crane & lifeboats along carrier flank
	_add_deck_crane(Vector3(cx - 1.25, 0.41, 0.32), 140.0, mats)
	_add_lifeboats(cx + 0.55, 0.31, 0.40, mats)

	# Starboard Island Control Tower with dark armored bridge glass
	_add_box(Vector3(0.95, 0.40, 0.22), Vector3(cx - 0.55, 0.60, 0.30), mats["hull"])
	_add_box(Vector3(0.55, 0.20, 0.20), Vector3(cx - 0.46, 0.88, 0.30), mats["sec"])
	_add_box(Vector3(0.24, 0.07, 0.22), Vector3(cx - 0.32, 0.88, 0.30), mats["glass"])
	_add_cyl(0.05, 0.07, 0.32, Vector3(cx - 0.72, 0.94, 0.30), mats["gunmetal"])
	_add_nav_lights(cx - 0.42, 0.94, 0.42, mats)

	_radar_node = Node3D.new()
	_radar_node.position = Vector3(cx - 0.46, 1.10, 0.30)
	_model_root.add_child(_radar_node)
	_add_cyl(0.025, 0.04, 0.22, Vector3(0, -0.05, 0), mats["gunmetal"], Vector3.ZERO, _radar_node)
	_add_box(Vector3(0.36, 0.045, 0.04), Vector3(0, 0.05, 0), mats["white"], Vector3.ZERO, _radar_node)

	# 4 Sculpted swept-wing naval fighter jets parked on deck
	for i in range(4):
		var jx := cx - 1.55 + float(i) * 0.90
		_add_cyl(0.015, 0.038, 0.34, Vector3(jx, 0.44, -0.22), mats["hull"], Vector3(0, 0, -90))
		_add_box(Vector3(0.11, 0.022, 0.28), Vector3(jx - 0.03, 0.44, -0.22), mats["sec"])
		_add_box(Vector3(0.07, 0.065, 0.02), Vector3(jx - 0.13, 0.47, -0.26), mats["gunmetal"], Vector3(18, 0, 0))
		_add_box(Vector3(0.07, 0.065, 0.02), Vector3(jx - 0.13, 0.47, -0.18), mats["gunmetal"], Vector3(-18, 0, 0))

func _build_battleship(size: int, _commander_id: String, mats: Dictionary) -> void:
	var length := float(size) - 0.16
	var cx := (float(size) - 1.0) * 0.5
	_add_sculpted_hull(length, 0.72, 0.27, cx, mats)

	# Stepped armored citadel superstructure
	_add_box(Vector3(1.22, 0.28, 0.46), Vector3(cx, 0.48, 0), mats["hull"])
	_add_box(Vector3(0.76, 0.24, 0.36), Vector3(cx + 0.10, 0.74, 0), mats["hull"])
	_add_bridge_windows(cx + 0.48, 0.78, 0.28, mats)
	_add_box(Vector3(0.38, 0.18, 0.26), Vector3(cx + 0.18, 0.94, 0), mats["sec"])
	# Raked smokestack funnel with dark soot cap
	_add_cyl(0.12, 0.16, 0.38, Vector3(cx - 0.36, 0.80, 0), mats["hull"], Vector3(0, 0, 10))
	_add_cyl(0.13, 0.13, 0.07, Vector3(cx - 0.40, 0.99, 0), mats["gunmetal"], Vector3(0, 0, 10))
	# Tripod mast
	_add_cyl(0.025, 0.045, 0.44, Vector3(cx + 0.16, 1.18, 0), mats["gunmetal"])
	_add_box(Vector3(0.04, 0.03, 0.34), Vector3(cx + 0.16, 1.26, 0), mats["gunmetal"])
	_add_nav_lights(cx + 0.18, 0.92, 0.24, mats)

	# Triple-barrel heavy main battery turrets (fore & aft) + superfiring B turret + lifeboats
	_add_gun_turret(cx + 1.12, 0.40, 1.0, 3, mats)
	_add_gun_turret(cx + 0.64, 0.50, 1.0, 2, mats)
	_add_gun_turret(cx - 1.10, 0.40, -1.0, 3, mats)
	_add_lifeboats(cx - 0.18, 0.42, 0.27, mats)

func _build_cruiser(size: int, _commander_id: String, mats: Dictionary) -> void:
	var length := float(size) - 0.16
	var cx := (float(size) - 1.0) * 0.5
	_add_sculpted_hull(length, 0.62, 0.23, cx, mats)

	# Modern AEGIS angled stealth deckhouse
	_add_box(Vector3(0.90, 0.26, 0.38), Vector3(cx + 0.08, 0.44, 0), mats["hull"])
	_add_box(Vector3(0.46, 0.22, 0.30), Vector3(cx + 0.16, 0.68, 0), mats["hull"])
	_add_bridge_windows(cx + 0.39, 0.71, 0.24, mats)
	_add_cyl(0.03, 0.055, 0.42, Vector3(cx + 0.14, 0.96, 0), mats["gunmetal"])
	_add_box(Vector3(0.04, 0.03, 0.28), Vector3(cx + 0.14, 1.04, 0), mats["gunmetal"])
	_add_cyl(0.08, 0.10, 0.22, Vector3(cx - 0.26, 0.64, 0), mats["gunmetal"], Vector3(0, 0, 12))
	_add_nav_lights(cx + 0.16, 0.72, 0.22, mats)

	# Fore VLS missile deck + dual turret + aft helipad + lifeboats
	_add_box(Vector3(0.24, 0.04, 0.24), Vector3(cx + 0.66, 0.35, 0), mats["gunmetal"])
	_add_gun_turret(cx + 0.92, 0.36, 1.0, 2, mats)
	_add_cyl(0.21, 0.21, 0.02, Vector3(cx - 0.80, 0.34, 0), mats["gunmetal"])
	_add_box(Vector3(0.13, 0.025, 0.03), Vector3(cx - 0.80, 0.35, 0), mats["white"])
	_add_lifeboats(cx - 0.12, 0.38, 0.23, mats)

func _build_scout(size: int, _commander_id: String, mats: Dictionary) -> void:
	var length := float(size) - 0.18
	var cx := (float(size) - 1.0) * 0.5
	_add_sculpted_hull(length, 0.52, 0.19, cx, mats)
	_add_box(Vector3(0.60, 0.22, 0.32), Vector3(cx - 0.04, 0.38, 0), mats["hull"])
	_add_bridge_windows(cx + 0.26, 0.41, 0.24, mats)
	_add_box(Vector3(0.30, 0.14, 0.24), Vector3(cx - 0.02, 0.55, 0), mats["sec"])
	_add_cyl(0.025, 0.04, 0.30, Vector3(cx - 0.06, 0.72, 0), mats["gunmetal"])
	_add_gun_turret(cx + 0.48, 0.31, 1.0, 1, mats)
	_add_nav_lights(cx, 0.48, 0.20, mats)

func _build_gunboat(_commander_id: String, mats: Dictionary) -> void:
	_add_sculpted_hull(0.84, 0.52, 0.18, 0.0, mats)
	_add_box(Vector3(0.32, 0.20, 0.28), Vector3(-0.08, 0.35, 0), mats["hull"])
	_add_bridge_windows(0.08, 0.37, 0.20, mats)
	_add_gun_turret(0.18, 0.30, 1.0, 1, mats)

func _add_faction_ship_signature(commander_id: String, size: int, cx: float, length: float, mats: Dictionary) -> void:
	var half_w := 0.37 if size >= 4 else 0.30

	if commander_id == "SPLITTER":
		# Atlantic NATO Modular Coalition: Armored side-coupling bulkheads & blue-steel radar arrays
		for side in [-1.0, 1.0]:
			_add_box(Vector3(length * 0.52, 0.05, 0.04), Vector3(cx, 0.23, side * half_w), mats["sec"])
			_add_box(Vector3(0.16, 0.14, 0.07), Vector3(cx + 0.28, 0.26, side * (half_w + 0.01)), mats["gunmetal"])
			_add_box(Vector3(0.16, 0.14, 0.07), Vector3(cx - 0.28, 0.26, side * (half_w + 0.01)), mats["gunmetal"])
			_add_box(Vector3(0.10, 0.03, 0.08), Vector3(cx + 0.28, 0.28, side * (half_w + 0.02)), mats["trim"])

	elif commander_id == "PHANTOM":
		# Abyssal Zumwalt Stealth: Smooth low-profile side armor skirts & glowing violet trim
		for side in [-1.0, 1.0]:
			_add_box(Vector3(length * 0.44, 0.12, 0.05), Vector3(cx - 0.10, 0.36, side * (half_w - 0.04)), mats["sec"])
			_add_box(Vector3(length * 0.56, 0.035, 0.03), Vector3(cx, 0.22, side * half_w), mats["trim"])

	elif commander_id == "EVACUATOR":
		# Pacific High-Speed Interceptor: Hydrofoil outrigger sponsons, crimson ensign stripe & aft jet nozzles
		for side in [-1.0, 1.0]:
			_add_box(Vector3(length * 0.44, 0.10, 0.09), Vector3(cx - 0.08, 0.14, side * (half_w + 0.08)), mats["sec"])
			_add_box(Vector3(0.20, 0.04, 0.14), Vector3(cx - 0.08, 0.18, side * (half_w + 0.02)), mats["gunmetal"])
			_add_cyl(0.055, 0.075, 0.14, Vector3(cx - length * 0.44, 0.17, side * 0.13), mats["gunmetal"], Vector3(0, 0, 90))
			_add_cyl(0.035, 0.035, 0.04, Vector3(cx - length * 0.48, 0.17, side * 0.13), mats["trim"], Vector3(0, 0, 90))

	elif commander_id == "SONAR":
		# Far-East AEGIS Recon: Geodesic white/brass radar domes & side sonar pods
		_add_sphere(0.15, Vector3(cx - 0.18, 0.84 if size >= 4 else 0.70, 0), mats["white"])
		_add_cyl(0.16, 0.16, 0.035, Vector3(cx - 0.18, 0.82 if size >= 4 else 0.68, 0), mats["sec"])
		for side in [-1.0, 1.0]:
			_add_cyl(0.065, 0.065, 0.11, Vector3(cx + 0.12, 0.22, side * (half_w + 0.03)), mats["sec"])

	elif commander_id == "FOG":
		# Arctic Icebreaker: Rounded reinforced international-orange bow bumper + twin polar smokestacks
		_add_cyl(0.18, 0.22, 0.22, Vector3(cx + length * 0.40, 0.20, 0), mats["sec"])
		for side in [-1.0, 1.0]:
			_add_box(Vector3(length * 0.52, 0.08, 0.07), Vector3(cx, 0.17, side * (half_w + 0.02)), mats["sec"])
		if size >= 3:
			_add_cyl(0.075, 0.095, 0.40, Vector3(cx - 0.52, 0.72, -0.09), mats["sec"])
			_add_cyl(0.075, 0.095, 0.40, Vector3(cx - 0.52, 0.72, 0.09), mats["sec"])
			_add_cyl(0.08, 0.08, 0.06, Vector3(cx - 0.52, 0.92, -0.09), mats["gunmetal"])
			_add_cyl(0.08, 0.08, 0.06, Vector3(cx - 0.52, 0.92, 0.09), mats["gunmetal"])
