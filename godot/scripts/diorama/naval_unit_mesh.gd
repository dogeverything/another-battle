class_name NavalUnitMesh3D
extends Node3D

var unit_id: String = ""
var is_decoy: bool = false
var is_sunk: bool = false
var is_ghost: bool = false
var is_command_base: bool = false
var _bob_phase: float = 0.0
var _base_y: float = 0.04
var _radar_node: Node3D = null
var _model_root: Node3D = null
var _is_sinking_anim: bool = false
var _is_dropping_anim: bool = false
var _anim_tween: Tween = null
var _recoil_offset: float = 0.0

static var _steel_shader: Shader = null
static var _phantom_shader: Shader = null
static var _carrier_deck_tex: Texture2D = null
static var _faction_mats_cache: Dictionary = {}
static var _hull_mesh_cache: Dictionary = {}
static var _box_mesh_cache: Dictionary = {}
static var _cyl_mesh_cache: Dictionary = {}
static var _sphere_mesh_cache: Dictionary = {}
static var _torus_mesh_cache: Dictionary = {}

func _ready() -> void:
	_bob_phase = randf() * TAU

func _process(delta: float) -> void:
	if _model_root == null or is_sunk:
		return
	_bob_phase += delta * 1.85
	if _recoil_offset > 0.001:
		_recoil_offset = maxf(0.0, _recoil_offset - delta * 2.2)
	if not _is_sinking_anim and not _is_dropping_anim and not is_ghost:
		_model_root.position.y = _base_y + sin(_bob_phase) * 0.018 - _recoil_offset * 0.08
		if is_command_base:
			_model_root.rotation.z = sin(_bob_phase * 0.7) * 0.014 + sin(_recoil_offset * 18.0) * _recoil_offset * 0.14
			_model_root.rotation.x = cos(_bob_phase * 0.5) * 0.010
		else:
			# Roll port/starboard (2 bên mạn) around local X hull axis when hit
			_model_root.rotation.z = sin(_bob_phase * 0.7) * 0.014
			_model_root.rotation.x = cos(_bob_phase * 0.5) * 0.010 + sin(_recoil_offset * 18.0) * _recoil_offset * 0.22
	if _radar_node != null:
		_radar_node.rotate_y(delta * 2.2)

func play_hit_recoil() -> void:
	_recoil_offset = 1.0

func play_drop_animation(from_height: float = 0.92) -> void:
	if _model_root == null or _is_sinking_anim:
		return
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_is_dropping_anim = true
	_model_root.position.y = from_height
	_model_root.rotation.z = 0.08
	_anim_tween = create_tween()
	_anim_tween.set_parallel(true)
	_anim_tween.tween_property(_model_root, "position:y", _base_y, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_anim_tween.tween_property(_model_root, "rotation:z", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.chain().tween_callback(func() -> void:
		_is_dropping_anim = false
		_recoil_offset = 0.72
	)

func play_sink_sequence() -> void:
	if _model_root == null or _is_sinking_anim:
		return
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_is_dropping_anim = false
	_is_sinking_anim = true
	_anim_tween = create_tween()
	_anim_tween.set_parallel(true)
	_anim_tween.tween_property(_model_root, "rotation:z", 0.52, 0.80).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_anim_tween.tween_property(_model_root, "rotation:x", 0.22, 0.80).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_anim_tween.tween_property(_model_root, "position:y", -0.95, 0.82).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

func build_from_unit(unit: Dictionary, commander_id: String, ghost_mode: bool = false, ghost_valid: bool = true) -> void:
	unit_id = String(unit.get("id", ""))
	is_decoy = bool(unit.get("isDecoy", false))
	is_sunk = bool(unit.get("isSunk", false))
	is_ghost = ghost_mode
	_is_sinking_anim = false
	_is_dropping_anim = false
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_model_root = Node3D.new()
	add_child(_model_root)
	_radar_node = null
	if is_sunk:
		_model_root.position.y = -0.15
		_model_root.rotation.z = 0.25
		_model_root.rotation.x = 0.12

	if _steel_shader == null:
		_steel_shader = load("res://shaders/naval_steel.gdshader")
	if _phantom_shader == null:
		_phantom_shader = load("res://shaders/phantom_spectral.gdshader")

	var mat_key := "%s_%s_%s_%s_%s" % [commander_id, str(is_sunk), str(ghost_mode), str(ghost_valid), str(is_decoy)]
	var mats: Dictionary
	if _faction_mats_cache.has(mat_key):
		mats = _faction_mats_cache[mat_key]
	else:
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

		mats = {
			"hull": _make_steel_mat(hull_col, 0.42, 0.70, 0.0, ghost_mode, ghost_valid, is_decoy),
			"deck": _make_steel_mat(deck_col, 0.22, 0.84, 1.0, ghost_mode, ghost_valid, is_decoy),
			"sec": _make_steel_mat(sec_col, 0.38, 0.66, 0.0, ghost_mode, ghost_valid, is_decoy),
			"gunmetal": _make_steel_mat(Color("#2E353E"), 0.72, 0.46, 0.0, ghost_mode, ghost_valid, is_decoy),
			"boot": _make_steel_mat(Color("#5C2323"), 0.18, 0.80, 0.0, ghost_mode, ghost_valid, is_decoy),
			"glass": _make_std_mat(Color("#1A3A4F"), 0.75, 0.14, ghost_mode, ghost_valid, is_decoy, true, 0.42),
			"white": _make_steel_mat(Color("#E3E9EE"), 0.15, 0.72, 1.0, ghost_mode, ghost_valid, is_decoy),
			"lifeboat": _make_std_mat(Color("#E6EBF0"), 0.1, 0.6, ghost_mode, ghost_valid, is_decoy, false),
			"trim": _make_std_mat(trim_col, 0.4, 0.30, ghost_mode, ghost_valid, is_decoy, true, 1.15),
			"red_nav": _make_std_mat(Color("#FF3B5C"), 0.1, 0.25, ghost_mode, ghost_valid, is_decoy, true, 1.2),
			"green_nav": _make_std_mat(Color("#2CEAA3"), 0.1, 0.25, ghost_mode, ghost_valid, is_decoy, true, 1.2)
		}
		_faction_mats_cache[mat_key] = mats

	var unit_type := String(unit.get("type", "ship"))
	var size := int(unit.get("size", 2))
	var orientation := String(unit.get("orientation", "H"))
	is_command_base = (unit_type == "base" and not bool(unit.get("isSplitPart", false)))

	if is_command_base:
		_build_command_base(commander_id, mats)
	elif is_decoy and not ghost_mode:
		_build_phantom_decoy(size, mats)
		if orientation == "V":
			_model_root.rotation.y = - PI * 0.5
	else:
		if is_decoy and ghost_mode:
			_build_phantom_decoy(size, mats, ghost_valid)
		elif size >= 5:
			_build_carrier(size, commander_id, mats)
		elif size == 4:
			_build_battleship(size, commander_id, mats)
		elif size == 3:
			if unit_id == "cruiser_2":
				_build_submarine(size, commander_id, mats)
			else:
				_build_cruiser(size, commander_id, mats)
		elif size == 2:
			_build_scout(size, commander_id, mats)
		else:
			_build_gunboat(commander_id, mats)

		if orientation == "V":
			_model_root.rotation.y = - PI * 0.5

# ==============================================================================
# MATERIALS & PRIMITIVE HELPERS
# ==============================================================================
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
	sm.set_shader_parameter("weather_strength", 0.28)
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
	var key := "%.3f_%.3f_%.3f" % [size.x, size.y, size.z]
	var box: BoxMesh = _box_mesh_cache.get(key, null)
	if box == null:
		box = BoxMesh.new()
		box.size = size
		_box_mesh_cache[key] = box
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	(parent if parent != null else _model_root).add_child(mi)
	return mi

func _add_cyl(top_r: float, bot_r: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null, segs: int = 14) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var key := "%.3f_%.3f_%.3f_%d" % [top_r, bot_r, height, segs]
	var cyl: CylinderMesh = _cyl_mesh_cache.get(key, null)
	if cyl == null:
		cyl = CylinderMesh.new()
		cyl.top_radius = top_r
		cyl.bottom_radius = bot_r
		cyl.height = height
		cyl.radial_segments = segs
		cyl.rings = 1
		_cyl_mesh_cache[key] = cyl
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	(parent if parent != null else _model_root).add_child(mi)
	return mi

func _add_sphere(radius: float, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var key := "%.3f" % radius
	var sph: SphereMesh = _sphere_mesh_cache.get(key, null)
	if sph == null:
		sph = SphereMesh.new()
		sph.radius = radius
		sph.height = radius * 2.0
		sph.radial_segments = 10
		sph.rings = 6
		_sphere_mesh_cache[key] = sph
	mi.mesh = sph
	mi.material_override = mat
	mi.position = pos
	(parent if parent != null else _model_root).add_child(mi)
	return mi

func _add_torus(inner_r: float, outer_r: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var key := "%.3f_%.3f" % [inner_r, outer_r]
	var t: TorusMesh = _torus_mesh_cache.get(key, null)
	if t == null:
		t = TorusMesh.new()
		t.inner_radius = inner_r
		t.outer_radius = outer_r
		t.rings = 20
		t.ring_segments = 10
		_torus_mesh_cache[key] = t
	mi.mesh = t
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	(parent if parent != null else _model_root).add_child(mi)
	return mi

# ==============================================================================
# FACTION-SPECIFIC HULL ARCHITECTURES (RADICALLY DISTINCT SILHOUETTES)
# ==============================================================================
func _create_curved_hull_mesh(length: float, beam: float, height: float, bottom_taper: float = 0.82, bulky_bow: bool = false) -> ArrayMesh:
	var cache_key := "%.3f_%.3f_%.3f_%.3f_%d" % [length, beam, height, bottom_taper, 1 if bulky_bow else 0]
	var cached: ArrayMesh = _hull_mesh_cache.get(cache_key, null)
	if cached != null:
		return cached
	var hl := length * 0.5
	var hb := beam * 0.5
	var profile := [
		[1.00, 0.34 if bulky_bow else 0.14],
		[0.93, 0.64 if bulky_bow else 0.42],
		[0.80, 0.88 if bulky_bow else 0.72],
		[0.60, 0.98 if bulky_bow else 0.92],
		[0.30, 1.00],
		[-0.35, 0.98],
		[-0.72, 0.92 if bulky_bow else 0.88],
		[-0.94, 0.78 if bulky_bow else 0.70],
		[-1.00, 0.66 if bulky_bow else 0.54]
	]

	var top_pts: Array[Vector3] = []
	var bot_pts: Array[Vector3] = []
	for p in profile:
		var xn: float = p[0]
		var zn: float = p[1]
		var x_top := xn * hl
		var x_bot := (xn * hl - 0.10) if xn > 0.7 else (xn * hl + 0.04 if xn < -0.7 else xn * hl)
		top_pts.append(Vector3(x_top, height, zn * hb))
		bot_pts.append(Vector3(x_bot, 0.0, zn * hb * bottom_taper))
	for i in range(profile.size() - 1, -1, -1):
		var p = profile[i]
		var xn: float = p[0]
		var zn: float = p[1]
		var x_top := xn * hl
		var x_bot := (xn * hl - 0.10) if xn > 0.7 else (xn * hl + 0.04 if xn < -0.7 else xn * hl)
		top_pts.append(Vector3(x_top, height, -zn * hb))
		bot_pts.append(Vector3(x_bot, 0.0, -zn * hb * bottom_taper))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := top_pts.size()
	for i in range(n):
		var j := (i + 1) % n
		st.add_vertex(top_pts[i]); st.add_vertex(bot_pts[j]); st.add_vertex(top_pts[j])
		st.add_vertex(top_pts[i]); st.add_vertex(bot_pts[i]); st.add_vertex(bot_pts[j])
	var top_center := Vector3(0.0, height, 0.0)
	for i in range(n):
		var j := (i + 1) % n
		st.add_vertex(top_center); st.add_vertex(top_pts[i]); st.add_vertex(top_pts[j])
	st.generate_normals()
	var committed := st.commit()
	_hull_mesh_cache[cache_key] = committed
	return committed

func _add_hull_piece(length: float, width: float, height: float, pos: Vector3, mat: Material, bottom_taper: float = 0.82, bulky_bow: bool = false) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _create_curved_hull_mesh(length, width, height, bottom_taper, bulky_bow)
	mi.material_override = mat
	mi.position = pos
	_model_root.add_child(mi)

func _add_faction_hull(commander_id: String, length: float, width: float, height: float, cx: float, mats: Dictionary) -> void:
	if commander_id == "SPLITTER":
		# 1. KAEL VANCE — TWIN-HULL CATAMARAN MODULAR ARCHITECTURE
		var twin_w := width * 0.36
		var offset_z := width * 0.34
		for side in [-1.0, 1.0]:
			_add_hull_piece(length - 0.04, twin_w * 0.90, 0.07, Vector3(cx, 0.0, side * offset_z), mats["boot"], 0.88)
			_add_hull_piece(length, twin_w, height, Vector3(cx, 0.06, side * offset_z), mats["hull"], 0.86)
			_add_hull_piece(length - 0.14, twin_w * 0.80, 0.03, Vector3(cx, 0.06 + height, side * offset_z), mats["deck"], 1.0)
		# Armored cross-bridges + glowing cyan modular split seams linking both hulls
		var bridges := maxi(2, int(round(length)))
		for i in range(bridges):
			var frac := (float(i) + 0.5) / float(bridges) - 0.5
			var bx := cx + frac * (length * 0.74)
			_add_box(Vector3(0.38, height * 0.55, offset_z * 1.9), Vector3(bx, 0.06 + height * 0.72, 0), mats["sec"])
			_add_box(Vector3(0.08, 0.05, offset_z * 2.15), Vector3(bx, 0.08 + height, 0), mats["trim"])
		# Central deck walkway spine
		_add_box(Vector3(length * 0.68, 0.06, offset_z * 1.15), Vector3(cx, 0.06 + height * 0.95, 0), mats["deck"])

	elif commander_id == "PHANTOM":
		# 2. VESPERA NOCTIS — ZUMWALT WAVE-PIERCING TUMBLEHOME STEALTH HULL
		# Inverted tumblehome: wider at waterline (1.22), sloping INWARD cleanly to stealth deck!
		_add_hull_piece(length, width * 0.94, 0.07, Vector3(cx, 0.0, 0), mats["gunmetal"], 1.04)
		_add_hull_piece(length, width * 0.76, height * 1.12, Vector3(cx, 0.06, 0), mats["hull"], 1.24)
		_add_hull_piece(length - 0.18, width * 0.62, 0.03, Vector3(cx, 0.06 + height * 1.12, 0), mats["deck"], 1.0)
		# Sleek neon-violet stealth energy channels along the upper tumblehome edges
		for side in [-1.0, 1.0]:
			_add_box(Vector3(length * 0.66, 0.03, 0.035), Vector3(cx - 0.04, 0.06 + height * 0.85, side * width * 0.37), mats["trim"])

	elif commander_id == "EVACUATOR":
		# 3. AKIRA SATO — HIGH-SPEED TRIMARAN HYDROFOIL INTERCEPTOR
		var main_w := width * 0.58
		_add_hull_piece(length, main_w * 0.88, 0.07, Vector3(cx, 0.0, 0), mats["boot"], 0.84)
		_add_hull_piece(length + 0.06, main_w, height, Vector3(cx, 0.06, 0), mats["hull"], 0.82)
		_add_hull_piece(length - 0.12, main_w * 0.82, 0.03, Vector3(cx, 0.06 + height, 0), mats["deck"], 1.0)
		# Two swept-wing trimaran side outrigger pontoons with bold crimson racing stripes!
		var out_len := maxf(0.68, length * 0.54)
		var out_z := width * 0.54
		for side in [-1.0, 1.0]:
			_add_hull_piece(out_len, 0.22, height * 0.72, Vector3(cx - length * 0.10, 0.04, side * out_z), mats["hull"], 0.82)
			_add_box(Vector3(out_len * 0.76, 0.04, 0.08), Vector3(cx - length * 0.10, 0.05 + height * 0.72, side * out_z), mats["sec"])
			# Swept hydrofoil connector wing
			_add_box(Vector3(0.42, 0.06, out_z), Vector3(cx - length * 0.08, 0.06 + height * 0.65, side * out_z * 0.5), mats["sec"], Vector3(0, -18.0 * side, 0))
			# Glowing twin aft turbo jet thruster pods
			_add_cyl(0.065, 0.085, 0.22, Vector3(cx - length * 0.45, 0.16, side * 0.14), mats["gunmetal"], Vector3(0, 0, 90))
			_add_cyl(0.048, 0.048, 0.05, Vector3(cx - length * 0.51, 0.16, side * 0.14), mats["trim"], Vector3(0, 0, 90))

	elif commander_id == "TRAPPER":
		# 6. TRẦN ĐẠI NGHĨA (VIỆT NAM) — GEPARD STEALTH COASTAL MINELAYER FRIGATE
		_add_hull_piece(length - 0.04, width * 0.88, 0.07, Vector3(cx, 0.0, 0), mats["boot"], 0.84)
		_add_hull_piece(length, width * 0.94, height, Vector3(cx, 0.06, 0), mats["hull"], 0.86)
		_add_hull_piece(length - 0.14, width * 0.82, 0.03, Vector3(cx, 0.06 + height, 0), mats["deck"], 1.0)
		# Red-and-gold flank stripes + twin aft sea-mine / sensor buoy launcher rails
		for side in [-1.0, 1.0]:
			_add_box(Vector3(length * 0.62, 0.045, 0.045), Vector3(cx + 0.06, 0.08 + height * 0.72, side * width * 0.44), mats["sec"])
			_add_box(Vector3(length * 0.24, 0.035, 0.05), Vector3(cx - length * 0.26, 0.09 + height, side * width * 0.34), mats["gunmetal"])
			_add_sphere(0.055, Vector3(cx - length * 0.34, 0.14 + height, side * width * 0.34), mats["trim"])

	elif commander_id == "SONAR":
		# 4. LYRA CHEN — AEGIS RECONNAISSANCE / AWACS HULL
		_add_hull_piece(length - 0.04, width * 0.90, 0.07, Vector3(cx, 0.0, 0), mats["boot"], 0.86)
		_add_hull_piece(length, width * 0.96, height, Vector3(cx, 0.06, 0), mats["hull"], 0.82)
		_add_hull_piece(length - 0.14, width * 0.84, 0.03, Vector3(cx, 0.06 + height, 0), mats["deck"], 1.0)
		# Brass side hydrophone sonar pods protruding neatly along midship flanks
		for side in [-1.0, 1.0]:
			_add_cyl(0.075, 0.09, 0.18, Vector3(cx + length * 0.10, 0.18, side * width * 0.48), mats["sec"])
			_add_sphere(0.06, Vector3(cx + length * 0.10, 0.28, side * width * 0.48), mats["trim"])
			_add_box(Vector3(length * 0.42, 0.04, 0.06), Vector3(cx - 0.05, 0.17, side * width * 0.46), mats["sec"])

	else:
		# 5. VIKTOR KRANE (FOG) — HEAVY BULKY ARCTIC ICEBREAKER HULL
		var ice_w := width * 1.12
		_add_hull_piece(length, ice_w * 0.96, 0.08, Vector3(cx, 0.0, 0), mats["gunmetal"], 0.92, true)
		_add_hull_piece(length, ice_w, height * 1.12, Vector3(cx, 0.07, 0), mats["hull"], 0.90, true)
		_add_hull_piece(length - 0.16, ice_w * 0.86, 0.03, Vector3(cx, 0.07 + height * 1.12, 0), mats["deck"], 1.0, true)
		# Massive reinforced international-orange ice-plough bow prow & heavy ice-belt fenders
		_add_hull_piece(minf(0.95, length * 0.34), ice_w * 0.96, height * 1.18, Vector3(cx + length * 0.34, 0.06, 0), mats["sec"], 0.80, true)
		for side in [-1.0, 1.0]:
			_add_box(Vector3(length * 0.58, 0.11, 0.08), Vector3(cx - 0.06, 0.18, side * (ice_w * 0.50)), mats["sec"])

# ==============================================================================
# FACTION-SPECIFIC BRIDGES, RADARS & TURRETS
# ==============================================================================
func _add_awacs_rotodome(pos: Vector3, radius: float, mats: Dictionary) -> void:
	# Signature rotating AWACS circular radar dish for Lyra Chen
	_add_cyl(0.05, 0.07, 0.20, pos - Vector3(0, 0.10, 0), mats["gunmetal"])
	var rot := Node3D.new()
	rot.position = pos
	_model_root.add_child(rot)
	_radar_node = rot
	_add_cyl(radius * 0.92, radius, 0.07, Vector3.ZERO, mats["white"], Vector3.ZERO, rot, 20)
	_add_cyl(radius * 0.55, radius * 0.92, 0.045, Vector3(0, 0.055, 0), mats["sec"], Vector3.ZERO, rot, 20)
	_add_box(Vector3(radius * 1.85, 0.035, 0.08), Vector3(0, 0.05, 0), mats["trim"], Vector3.ZERO, rot)

func _add_faction_bridge(commander_id: String, pos: Vector3, scale_f: float, mats: Dictionary) -> void:
	if commander_id == "SPLITTER":
		# Modular twin-pillar command gantry bridge with glowing cyan core
		for side in [-1.0, 1.0]:
			_add_box(Vector3(0.54, 0.34, 0.16) * scale_f, pos + Vector3(0, 0.17 * scale_f, side * 0.18 * scale_f), mats["hull"])
		_add_box(Vector3(0.46, 0.16, 0.52) * scale_f, pos + Vector3(0.04 * scale_f, 0.36 * scale_f, 0), mats["sec"])
		_add_box(Vector3(0.04, 0.06, 0.42) * scale_f, pos + Vector3(0.28 * scale_f, 0.37 * scale_f, 0), mats["glass"])
		_add_box(Vector3(0.08, 0.04, 0.54) * scale_f, pos + Vector3(0.04 * scale_f, 0.46 * scale_f, 0), mats["trim"])
		_add_cyl(0.025, 0.04, 0.32 * scale_f, pos + Vector3(-0.08 * scale_f, 0.58 * scale_f, 0), mats["gunmetal"])

	elif commander_id == "PHANTOM":
		# Faceted Zumwalt Stealth Pyramid Superstructure (zero smokestacks, sleek sloped walls!)
		_add_cyl(0.22 * scale_f, 0.44 * scale_f, 0.42 * scale_f, pos + Vector3(0, 0.21 * scale_f, 0), mats["hull"], Vector3(0, 45, 0), null, 4)
		_add_cyl(0.10 * scale_f, 0.22 * scale_f, 0.22 * scale_f, pos + Vector3(0.02 * scale_f, 0.50 * scale_f, 0), mats["sec"], Vector3(0, 45, 0), null, 4)
		_add_box(Vector3(0.04, 0.05, 0.24) * scale_f, pos + Vector3(0.23 * scale_f, 0.36 * scale_f, 0), mats["glass"])
		_add_box(Vector3(0.32, 0.03, 0.04) * scale_f, pos + Vector3(0, 0.62 * scale_f, 0), mats["trim"])

	elif commander_id == "EVACUATOR":
		# Aerodynamic swept-back interceptor speedboat bridge with crimson racing stripe
		_add_box(Vector3(0.76, 0.24, 0.32) * scale_f, pos + Vector3(-0.04 * scale_f, 0.12 * scale_f, 0), mats["hull"])
		_add_box(Vector3(0.46, 0.20, 0.26) * scale_f, pos + Vector3(-0.08 * scale_f, 0.32 * scale_f, 0), mats["hull"], Vector3(0, 0, 14))
		_add_box(Vector3(0.05, 0.07, 0.24) * scale_f, pos + Vector3(0.16 * scale_f, 0.32 * scale_f, 0), mats["glass"], Vector3(0, 0, 18))
		_add_box(Vector3(0.54, 0.04, 0.10) * scale_f, pos + Vector3(-0.10 * scale_f, 0.44 * scale_f, 0), mats["sec"])
		_add_cyl(0.02, 0.04, 0.36 * scale_f, pos + Vector3(-0.18 * scale_f, 0.56 * scale_f, 0), mats["gunmetal"], Vector3(0, 0, 22))

	elif commander_id == "TRAPPER":
		# Sleek Vietnamese stealth frigate bridge with red-gold star beacon mast
		_add_box(Vector3(0.70, 0.26, 0.38) * scale_f, pos + Vector3(0, 0.13 * scale_f, 0), mats["hull"])
		_add_box(Vector3(0.46, 0.20, 0.30) * scale_f, pos + Vector3(0.06 * scale_f, 0.34 * scale_f, 0), mats["hull"])
		_add_box(Vector3(0.04, 0.06, 0.26) * scale_f, pos + Vector3(0.30 * scale_f, 0.36 * scale_f, 0), mats["glass"])
		_add_box(Vector3(0.48, 0.045, 0.32) * scale_f, pos + Vector3(0.06 * scale_f, 0.46 * scale_f, 0), mats["sec"])
		_add_cyl(0.028, 0.045, 0.38 * scale_f, pos + Vector3(-0.08 * scale_f, 0.60 * scale_f, 0), mats["gunmetal"])
		_add_sphere(0.065 * scale_f, pos + Vector3(-0.08 * scale_f, 0.80 * scale_f, 0), mats["trim"])

	elif commander_id == "SONAR":
		# Recon AEGIS bridge topped with twin white geodesic radomes + rotating AWACS rotodome!
		_add_box(Vector3(0.72, 0.26, 0.38) * scale_f, pos + Vector3(0, 0.13 * scale_f, 0), mats["hull"])
		_add_box(Vector3(0.42, 0.18, 0.30) * scale_f, pos + Vector3(0.08 * scale_f, 0.34 * scale_f, 0), mats["sec"])
		_add_box(Vector3(0.04, 0.06, 0.26) * scale_f, pos + Vector3(0.30 * scale_f, 0.35 * scale_f, 0), mats["glass"])
		_add_sphere(0.14 * scale_f, pos + Vector3(0.12 * scale_f, 0.52 * scale_f, 0), mats["white"])
		_add_awacs_rotodome(pos + Vector3(-0.22 * scale_f, 0.64 * scale_f, 0), 0.30 * scale_f, mats)

	else:
		# VIKTOR KRANE (FOG): Blocky Armored Arctic Blizzard Bridge + Tall Twin Industrial Smokestacks!
		_add_box(Vector3(0.86, 0.32, 0.52) * scale_f, pos + Vector3(0.04 * scale_f, 0.16 * scale_f, 0), mats["hull"])
		_add_box(Vector3(0.52, 0.26, 0.44) * scale_f, pos + Vector3(0.14 * scale_f, 0.44 * scale_f, 0), mats["hull"])
		_add_box(Vector3(0.05, 0.08, 0.36) * scale_f, pos + Vector3(0.41 * scale_f, 0.47 * scale_f, 0), mats["glass"])
		_add_box(Vector3(0.56, 0.05, 0.48) * scale_f, pos + Vector3(0.14 * scale_f, 0.59 * scale_f, 0), mats["sec"])
		# Tall twin polar diesel-nuclear smokestacks
		for side in [-1.0, 1.0]:
			_add_cyl(0.085 * scale_f, 0.11 * scale_f, 0.56 * scale_f, pos + Vector3(-0.28 * scale_f, 0.54 * scale_f, side * 0.14 * scale_f), mats["sec"])
			_add_cyl(0.092 * scale_f, 0.092 * scale_f, 0.09 * scale_f, pos + Vector3(-0.28 * scale_f, 0.84 * scale_f, side * 0.14 * scale_f), mats["gunmetal"])

func _add_gun_turret(x: float, y: float, dir: float, barrels: int, commander_id: String, mats: Dictionary) -> void:
	_add_gun_turret_at(Vector3(x, y, 0.0), 0.0 if dir >= 0.0 else 180.0, barrels, commander_id, mats)

func _add_gun_turret_at(pos: Vector3, yaw_deg: float, barrels: int, commander_id: String, mats: Dictionary) -> void:
	var turret := Node3D.new()
	turret.position = pos
	turret.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	_model_root.add_child(turret)

	if commander_id == "PHANTOM":
		# Sleek stealth faceted turret cupola
		_add_cyl(0.10, 0.19, 0.13, Vector3(0, 0.04, 0), mats["hull"], Vector3(0, 45, 0), turret, 4)
	elif commander_id == "FOG":
		# Heavy boxy Russian/Arctic armored gun turret
		_add_box(Vector3(0.28, 0.15, 0.26), Vector3(-0.02, 0.06, 0), mats["hull"], Vector3.ZERO, turret)
		_add_box(Vector3(0.22, 0.04, 0.22), Vector3(-0.02, 0.15, 0), mats["sec"], Vector3.ZERO, turret)
	else:
		_add_cyl(0.14, 0.18, 0.09, Vector3(0, 0, 0), mats["gunmetal"], Vector3.ZERO, turret)
		_add_cyl(0.12, 0.15, 0.11, Vector3(-0.01, 0.06, 0), mats["hull"], Vector3.ZERO, turret)
		_add_box(Vector3(0.16, 0.08, 0.16), Vector3(0.02, 0.06, 0), mats["sec"], Vector3.ZERO, turret)

	var offsets := [0.0] if barrels == 1 else ([-0.052, 0.052] if barrels == 2 else [-0.070, 0.0, 0.070])
	for oz in offsets:
		# Rotate -85° around Z so narrow muzzle (top_r) points outward (+X) and pitches 5° upward
		_add_cyl(0.018, 0.023, 0.34, Vector3(0.24, 0.08, oz), mats["gunmetal"], Vector3(0, 0, -(90.0 - 5.0)), turret)

func _outward_yaw_deg(arm: Vector3) -> float:
	if absf(arm.x) >= absf(arm.z):
		return 0.0 if arm.x >= 0.0 else 180.0
	return -90.0 if arm.z >= 0.0 else 90.0

func _add_nav_lights(x: float, y: float, half_z: float, mats: Dictionary) -> void:
	_add_sphere(0.030, Vector3(x, y, -half_z), mats["red_nav"])
	_add_sphere(0.030, Vector3(x, y, half_z), mats["green_nav"])

func _add_lifeboats(cx: float, y: float, half_z: float, mats: Dictionary) -> void:
	for side in [-1.0, 1.0]:
		_add_cyl(0.034, 0.034, 0.20, Vector3(cx, y, side * half_z), mats["lifeboat"], Vector3(0, 0, 90))

func _add_deck_crane(pos: Vector3, yaw_deg: float, mats: Dictionary) -> void:
	var crane := Node3D.new()
	crane.position = pos
	crane.rotation_degrees = Vector3(0, yaw_deg, 0)
	_model_root.add_child(crane)
	_add_cyl(0.045, 0.06, 0.15, Vector3(0, 0.075, 0), mats["sec"], Vector3.ZERO, crane)
	_add_box(Vector3(0.30, 0.032, 0.038), Vector3(0.13, 0.19, 0), mats["gunmetal"], Vector3(0, 0, 22), crane)

# ==============================================================================
# 6 UNIT CLASSES WITH FULL FACTION ARCHITECTURAL IDENTITY
# ==============================================================================
func _build_command_base(commander_id: String, mats: Dictionary) -> void:
	if commander_id == "SPLITTER":
		# 5 Hexagonal Modular Fortress Pods linked by glowing cyan conduits!
		_add_cyl(0.56, 0.64, 0.42, Vector3(0, 0.21, 0), mats["hull"], Vector3.ZERO, null, 6)
		_add_cyl(0.40, 0.48, 0.28, Vector3(0, 0.56, 0), mats["sec"], Vector3.ZERO, null, 6)
		_add_cyl(0.41, 0.41, 0.07, Vector3(0, 0.58, 0), mats["glass"], Vector3.ZERO, null, 6)
		for arm in [Vector3(-1.05, 0, 0), Vector3(1.05, 0, 0), Vector3(0, 0, -1.05), Vector3(0, 0, 1.05)]:
			_add_cyl(0.44, 0.48, 0.28, arm + Vector3(0, 0.14, 0), mats["hull"], Vector3.ZERO, null, 6)
			_add_cyl(0.36, 0.36, 0.04, arm + Vector3(0, 0.29, 0), mats["deck"], Vector3.ZERO, null, 6)
			_add_box(Vector3(0.65, 0.12, 0.22) if absf(arm.x) > 0.1 else Vector3(0.22, 0.12, 0.65), arm * 0.5 + Vector3(0, 0.18, 0), mats["sec"])
			_add_box(Vector3(0.60, 0.04, 0.06) if absf(arm.x) > 0.1 else Vector3(0.06, 0.04, 0.60), arm * 0.5 + Vector3(0, 0.26, 0), mats["trim"])
			_add_gun_turret_at(arm + Vector3(0, 0.32, 0), _outward_yaw_deg(arm), 2, commander_id, mats)
		_radar_node = Node3D.new()
		_radar_node.position = Vector3(0, 0.88, 0)
		_model_root.add_child(_radar_node)
		_add_box(Vector3(0.68, 0.06, 0.06), Vector3.ZERO, mats["trim"], Vector3.ZERO, _radar_node)

	elif commander_id == "PHANTOM":
		# Faceted Stealth Pyramid Citadel + Rotating Violet Holo-Ring
		_add_box(Vector3(2.84, 0.22, 0.72), Vector3(0, 0.11, 0), mats["hull"])
		_add_box(Vector3(0.72, 0.22, 2.84), Vector3(0, 0.11, 0), mats["hull"])
		_add_box(Vector3(2.50, 0.04, 0.08), Vector3(0, 0.24, 0), mats["trim"])
		_add_box(Vector3(0.08, 0.04, 2.50), Vector3(0, 0.24, 0), mats["trim"])
		_add_cyl(0.18, 0.76, 0.88, Vector3(0, 0.52, 0), mats["hull"], Vector3(0, 45, 0), null, 4)
		_add_cyl(0.06, 0.22, 0.30, Vector3(0, 1.06, 0), mats["sec"], Vector3(0, 45, 0), null, 4)
		_radar_node = Node3D.new()
		_radar_node.position = Vector3(0, 0.74, 0)
		_model_root.add_child(_radar_node)
		_add_torus(0.58, 0.64, Vector3.ZERO, mats["trim"], Vector3.ZERO, _radar_node)
		for arm in [Vector3(-1.10, 0.24, 0), Vector3(1.10, 0.24, 0), Vector3(0, 0.24, -1.10), Vector3(0, 0.24, 1.10)]:
			_add_gun_turret_at(arm, _outward_yaw_deg(arm), 2, commander_id, mats)

	elif commander_id == "EVACUATOR":
		# High-Speed Crimson-White Swept-Wing Sea Platform with Perimeter Jet Vents
		_add_box(Vector3(2.86, 0.22, 0.68), Vector3(0, 0.11, 0), mats["hull"])
		_add_box(Vector3(0.68, 0.22, 2.86), Vector3(0, 0.11, 0), mats["hull"])
		_add_box(Vector3(2.70, 0.04, 0.18), Vector3(0, 0.24, 0), mats["sec"])
		_add_box(Vector3(0.18, 0.04, 2.70), Vector3(0, 0.24, 0), mats["sec"])
		for diag in [Vector3(-0.62, 0.18, -0.62), Vector3(0.62, 0.18, -0.62), Vector3(-0.62, 0.18, 0.62), Vector3(0.62, 0.18, 0.62)]:
			_add_box(Vector3(0.46, 0.10, 0.24), diag, mats["sec"], Vector3(0, 45 if diag.x * diag.z < 0 else -45, 0))
			_add_cyl(0.08, 0.08, 0.06, diag + Vector3(0, 0.08, 0), mats["trim"])
		_add_cyl(0.36, 0.56, 0.52, Vector3(0, 0.44, 0), mats["hull"], Vector3.ZERO, null, 8)
		_add_cyl(0.38, 0.38, 0.08, Vector3(0, 0.56, 0), mats["glass"], Vector3.ZERO, null, 8)
		_add_cyl(0.18, 0.34, 0.24, Vector3(0, 0.80, 0), mats["sec"], Vector3.ZERO, null, 8)
		for arm in [Vector3(-1.12, 0.28, 0), Vector3(1.12, 0.28, 0), Vector3(0, 0.28, -1.12), Vector3(0, 0.28, 1.12)]:
			_add_gun_turret_at(arm, _outward_yaw_deg(arm), 2, commander_id, mats)

	elif commander_id == "SONAR":
		# AWACS Oceanic Listening Citadel: Massive Rotating Rotodome + 4 White Geodesic Radomes!
		_add_box(Vector3(2.84, 0.24, 0.78), Vector3(0, 0.12, 0), mats["hull"])
		_add_box(Vector3(0.78, 0.24, 2.84), Vector3(0, 0.12, 0), mats["hull"])
		_add_box(Vector3(2.68, 0.04, 0.62), Vector3(0, 0.26, 0), mats["deck"])
		_add_box(Vector3(0.62, 0.04, 2.68), Vector3(0, 0.26, 0), mats["deck"])
		_add_cyl(0.46, 0.60, 0.46, Vector3(0, 0.46, 0), mats["hull"], Vector3.ZERO, null, 12)
		_add_cyl(0.47, 0.47, 0.08, Vector3(0, 0.52, 0), mats["glass"], Vector3.ZERO, null, 12)
		_add_awacs_rotodome(Vector3(0, 0.94, 0), 0.58, mats)
		for arm in [Vector3(-1.08, 0.34, 0), Vector3(1.08, 0.34, 0), Vector3(0, 0.34, -1.08), Vector3(0, 0.34, 1.08)]:
			_add_cyl(0.24, 0.28, 0.14, arm, mats["sec"])
			_add_sphere(0.22, arm + Vector3(0, 0.18, 0), mats["white"])

	elif commander_id == "TRAPPER":
		# TRẦN ĐẠI NGHĨA (TRAPPER): Vietnamese Naval Engineering Sea-Fortress with Mine-Control Citadel
		_add_box(Vector3(2.88, 0.24, 0.80), Vector3(0, 0.12, 0), mats["hull"])
		_add_box(Vector3(0.80, 0.24, 2.88), Vector3(0, 0.12, 0), mats["hull"])
		_add_box(Vector3(2.70, 0.04, 0.62), Vector3(0, 0.26, 0), mats["deck"])
		_add_box(Vector3(0.62, 0.04, 2.70), Vector3(0, 0.26, 0), mats["deck"])
		# Crimson-gold engineering conduit ribs along all 4 arms
		_add_box(Vector3(2.58, 0.03, 0.12), Vector3(0, 0.29, 0), mats["sec"])
		_add_box(Vector3(0.12, 0.03, 2.58), Vector3(0, 0.29, 0), mats["sec"])
		# 4 diagonal mine-bay sponsons with glowing golden sensor relays
		for diag in [Vector3(-0.62, 0.18, -0.62), Vector3(0.62, 0.18, -0.62), Vector3(-0.62, 0.18, 0.62), Vector3(0.62, 0.18, 0.62)]:
			_add_cyl(0.20, 0.25, 0.22, diag, mats["hull"], Vector3.ZERO, null, 6)
			_add_cyl(0.14, 0.16, 0.06, diag + Vector3(0, 0.13, 0), mats["sec"], Vector3.ZERO, null, 6)
			_add_sphere(0.08, diag + Vector3(0, 0.20, 0), mats["trim"])
		# Octagonal armored engineering bunker + crimson collar + golden star-crest spire
		_add_cyl(0.50, 0.62, 0.44, Vector3(0, 0.46, 0), mats["hull"], Vector3.ZERO, null, 8)
		_add_cyl(0.52, 0.52, 0.08, Vector3(0, 0.54, 0), mats["glass"], Vector3.ZERO, null, 8)
		_add_cyl(0.46, 0.50, 0.10, Vector3(0, 0.72, 0), mats["sec"], Vector3.ZERO, null, 8)
		_add_cyl(0.28, 0.36, 0.22, Vector3(0, 0.86, 0), mats["hull"], Vector3.ZERO, null, 8)
		_add_torus(0.26, 0.31, Vector3(0, 0.96, 0), mats["trim"])
		_radar_node = Node3D.new()
		_radar_node.position = Vector3(0, 1.08, 0)
		_model_root.add_child(_radar_node)
		_add_cyl(0.03, 0.05, 0.22, Vector3(0, 0.02, 0), mats["sec"], Vector3.ZERO, _radar_node)
		_add_box(Vector3(0.62, 0.055, 0.06), Vector3(0, 0.08, 0), mats["trim"], Vector3.ZERO, _radar_node)
		_add_sphere(0.06, Vector3(0, 0.15, 0), mats["trim"], _radar_node)
		# 4 outward-facing twin coastal-defense turrets
		for arm in [Vector3(-1.08, 0.30, 0), Vector3(1.08, 0.30, 0), Vector3(0, 0.30, -1.08), Vector3(0, 0.30, 1.08)]:
			_add_gun_turret_at(arm, _outward_yaw_deg(arm), 2, commander_id, mats)

	else:
		# VIKTOR KRANE (FOG): Heavy Arctic Polar Ice-Fortress + 4 Industrial Smokestacks!
		_add_box(Vector3(2.94, 0.28, 0.92), Vector3(0, 0.14, 0), mats["hull"])
		_add_box(Vector3(0.92, 0.28, 2.94), Vector3(0, 0.14, 0), mats["hull"])
		_add_box(Vector3(2.74, 0.05, 0.72), Vector3(0, 0.30, 0), mats["deck"])
		_add_box(Vector3(0.72, 0.05, 2.74), Vector3(0, 0.30, 0), mats["deck"])
		# Orange ice-breaking bumpers on all 4 arm tips
		for tip in [Vector3(-1.42, 0.18, 0), Vector3(1.42, 0.18, 0), Vector3(0, 0.18, -1.42), Vector3(0, 0.18, 1.42)]:
			_add_box(Vector3(0.22, 0.30, 0.94) if absf(tip.x) > 0.1 else Vector3(0.94, 0.30, 0.22), tip, mats["sec"])
		# Heavy blocky bunker citadel + 4 tall polar smokestacks
		_add_box(Vector3(1.05, 0.56, 1.05), Vector3(0, 0.56, 0), mats["hull"])
		_add_box(Vector3(1.09, 0.09, 0.72), Vector3(0, 0.66, 0), mats["glass"])
		_add_box(Vector3(0.72, 0.09, 1.09), Vector3(0, 0.66, 0), mats["glass"])
		_add_box(Vector3(1.12, 0.06, 1.12), Vector3(0, 0.87, 0), mats["sec"])
		for st_pos in [Vector3(-0.36, 0.96, -0.36), Vector3(0.36, 0.96, -0.36), Vector3(-0.36, 0.96, 0.36), Vector3(0.36, 0.96, 0.36)]:
			_add_cyl(0.09, 0.12, 0.54, st_pos, mats["sec"])
			_add_cyl(0.098, 0.098, 0.08, st_pos + Vector3(0, 0.28, 0), mats["gunmetal"])
		for arm in [Vector3(-1.05, 0.36, 0), Vector3(1.05, 0.36, 0), Vector3(0, 0.36, -1.05), Vector3(0, 0.36, 1.05)]:
			_add_gun_turret_at(arm, _outward_yaw_deg(arm), 2, commander_id, mats)

func _build_carrier(size: int, commander_id: String, mats: Dictionary) -> void:
	var length := float(size) - 0.14
	var cx := (float(size) - 1.0) * 0.5
	_add_faction_hull(commander_id, length - 0.10, 0.74, 0.28, cx, mats)

	# Flight deck slab + real textured non-skid carrier surface ("01", runway, catapults)
	_add_box(Vector3(length - 0.12, 0.06, 0.88), Vector3(cx, 0.38, 0), mats["deck"])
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
			deck_plane.position = Vector3(cx, 0.415, 0)
			_model_root.add_child(deck_plane)
	else:
		for i in range(5):
			_add_box(Vector3(0.45, 0.015, 0.035), Vector3(cx - 1.5 + float(i) * 0.78, 0.415, -0.10), mats["white"])

	# Faction-specific Starboard Island Superstructure!
	var island_pos := Vector3(cx - 0.48, 0.42, 0.28)
	if commander_id == "PHANTOM":
		_add_cyl(0.14, 0.36, 0.48, island_pos + Vector3(0, 0.24, 0), mats["hull"], Vector3(0, 45, 0), null, 4)
		_add_box(Vector3(length - 0.4, 0.02, 0.04), Vector3(cx, 0.42, -0.40), mats["trim"])
	elif commander_id == "SONAR":
		_add_box(Vector3(0.86, 0.36, 0.22), island_pos + Vector3(0, 0.18, 0), mats["hull"])
		_add_box(Vector3(0.24, 0.07, 0.24), island_pos + Vector3(0.18, 0.32, 0), mats["glass"])
		_add_awacs_rotodome(island_pos + Vector3(-0.08, 0.56, 0), 0.34, mats)
		_add_sphere(0.14, island_pos + Vector3(0.24, 0.44, 0), mats["white"])
	elif commander_id == "FOG":
		_add_box(Vector3(0.95, 0.44, 0.24), island_pos + Vector3(0, 0.22, 0), mats["hull"])
		_add_box(Vector3(0.98, 0.06, 0.26), island_pos + Vector3(0, 0.46, 0), mats["sec"])
		_add_cyl(0.08, 0.10, 0.48, island_pos + Vector3(-0.28, 0.64, 0), mats["sec"])
		_add_cyl(0.085, 0.085, 0.08, island_pos + Vector3(-0.28, 0.90, 0), mats["gunmetal"])
	else:
		_add_box(Vector3(0.92, 0.38, 0.22), island_pos + Vector3(0, 0.19, 0), mats["hull"])
		_add_box(Vector3(0.52, 0.20, 0.20), island_pos + Vector3(0.08, 0.46, 0), mats["sec"])
		_add_box(Vector3(0.24, 0.07, 0.22), island_pos + Vector3(0.20, 0.46, 0), mats["glass"])
		_radar_node = Node3D.new()
		_radar_node.position = island_pos + Vector3(0.06, 0.70, 0)
		_model_root.add_child(_radar_node)
		_add_box(Vector3(0.38, 0.045, 0.04), Vector3.ZERO, mats["trim"], Vector3.ZERO, _radar_node)

	_add_nav_lights(cx - 0.40, 0.88, 0.42, mats)
	_add_deck_crane(Vector3(cx - 1.25, 0.42, 0.32), 140.0, mats)
	_add_lifeboats(cx + 0.55, 0.31, 0.40, mats)

	# 4 Sculpted naval fighter jets parked on deck
	for i in range(4):
		var jx := cx - 1.55 + float(i) * 0.90
		_add_cyl(0.015, 0.036, 0.32, Vector3(jx, 0.445, -0.22), mats["hull"], Vector3(0, 0, -90))
		_add_box(Vector3(0.11, 0.022, 0.28), Vector3(jx - 0.03, 0.445, -0.22), mats["sec"])
		_add_box(Vector3(0.07, 0.06, 0.02), Vector3(jx - 0.12, 0.475, -0.26), mats["gunmetal"], Vector3(18, 0, 0))
		_add_box(Vector3(0.07, 0.06, 0.02), Vector3(jx - 0.12, 0.475, -0.18), mats["gunmetal"], Vector3(-18, 0, 0))

func _build_battleship(size: int, commander_id: String, mats: Dictionary) -> void:
	var length := float(size) - 0.16
	var cx := (float(size) - 1.0) * 0.5
	_add_faction_hull(commander_id, length, 0.72, 0.27, cx, mats)
	_add_faction_bridge(commander_id, Vector3(cx - 0.04, 0.36, 0), 1.15, mats)
	_add_nav_lights(cx + 0.14, 0.82, 0.26, mats)
	_add_gun_turret(cx + 1.12, 0.39, 1.0, 3, commander_id, mats)
	_add_gun_turret(cx + 0.64, 0.48, 1.0, 2, commander_id, mats)
	_add_gun_turret(cx - 1.10, 0.39, -1.0, 3, commander_id, mats)
	if commander_id != "PHANTOM":
		_add_lifeboats(cx - 0.22, 0.40, 0.28, mats)

func _build_cruiser(size: int, commander_id: String, mats: Dictionary) -> void:
	var length := float(size) - 0.16
	var cx := (float(size) - 1.0) * 0.5
	_add_faction_hull(commander_id, length, 0.62, 0.23, cx, mats)
	_add_faction_bridge(commander_id, Vector3(cx + 0.04, 0.32, 0), 0.92, mats)
	_add_nav_lights(cx + 0.14, 0.66, 0.22, mats)
	_add_gun_turret(cx + 0.88, 0.35, 1.0, 2, commander_id, mats)
	_add_cyl(0.20, 0.20, 0.02, Vector3(cx - 0.80, 0.34, 0), mats["gunmetal"])
	_add_box(Vector3(0.12, 0.025, 0.03), Vector3(cx - 0.80, 0.35, 0), mats["white"])

func _build_submarine(size: int, _commander_id: String, mats: Dictionary) -> void:
	# Sleek low-riding semi-submerged naval attack submarine (3 cells, anchor at cell 0, spanning +X)
	var cx := (float(size) - 1.0) * 0.5
	var hull_y := 0.04
	var hull_r := 0.22

	# Main cylindrical pressure hull along X (lower half submerged beneath waves)
	_add_cyl(hull_r, hull_r, 1.84, Vector3(cx + 0.04, hull_y, 0.0), mats["hull"], Vector3(0.0, 0.0, 90.0), null, 18)

	# Smooth rounded sonar nose dome at bow (+X)
	var nose := _add_sphere(hull_r, Vector3(cx + 0.96, hull_y, 0.0), mats["hull"])
	nose.scale = Vector3(1.55, 0.96, 0.98)

	# Tapered hydrodynamic tail cone toward stern (-X), staying cleanly inside 3-cell bounds
	_add_cyl(0.065, hull_r, 0.54, Vector3(cx - 1.15, hull_y, 0.0), mats["hull"], Vector3(0.0, 0.0, 90.0), null, 16)

	# Flat non-skid dorsal casing & vertical launch hatches along spine
	_add_box(Vector3(1.72, 0.075, 0.25), Vector3(cx + 0.02, hull_y + 0.19, 0.0), mats["deck"])
	for i in range(3):
		var hx := cx - 0.34 - float(i) * 0.24
		_add_cyl(0.065, 0.070, 0.03, Vector3(hx, hull_y + 0.24, 0.0), mats["sec"], Vector3.ZERO, null, 12)

	# Subtle hull trim along port & starboard flanks just above the waterline
	for side_z in [-1.0, 1.0]:
		_add_box(Vector3(1.62, 0.032, 0.024), Vector3(cx + 0.04, hull_y + 0.08, float(side_z) * (hull_r + 0.004)), mats["sec"])

	# Streamlined Conning Tower (Sail) rising clearly above the waves
	var sail_x := cx + 0.28
	_add_box(Vector3(0.54, 0.38, 0.19), Vector3(sail_x, hull_y + 0.37, 0.0), mats["hull"])
	_add_cyl(0.095, 0.095, 0.38, Vector3(sail_x + 0.27, hull_y + 0.37, 0.0), mats["hull"], Vector3.ZERO, null, 12)
	_add_cyl(0.075, 0.085, 0.38, Vector3(sail_x - 0.27, hull_y + 0.37, 0.0), mats["hull"], Vector3.ZERO, null, 12)
	# Upper sail collar + bridge viewport slit
	_add_box(Vector3(0.56, 0.05, 0.205), Vector3(sail_x, hull_y + 0.54, 0.0), mats["sec"])
	_add_box(Vector3(0.14, 0.055, 0.205), Vector3(sail_x + 0.18, hull_y + 0.46, 0.0), mats["glass"])

	# Fairwater diving planes (horizontal wing fins on both sides of the sail)
	_add_box(Vector3(0.18, 0.03, 0.62), Vector3(sail_x + 0.04, hull_y + 0.40, 0.0), mats["gunmetal"])

	# Periscope, radar mast & glowing tactical tip atop sail
	_add_cyl(0.018, 0.024, 0.34, Vector3(sail_x + 0.08, hull_y + 0.72, 0.0), mats["gunmetal"], Vector3.ZERO, null, 8)
	_add_box(Vector3(0.08, 0.028, 0.032), Vector3(sail_x + 0.11, hull_y + 0.87, 0.0), mats["trim"])
	_add_cyl(0.012, 0.016, 0.24, Vector3(sail_x - 0.10, hull_y + 0.67, 0.0), mats["gunmetal"], Vector3.ZERO, null, 8)

	# Forward bow hydroplanes sitting low near the waterline
	_add_box(Vector3(0.14, 0.024, 0.54), Vector3(cx + 0.86, hull_y + 0.05, 0.0), mats["gunmetal"])

	# Stern rudder fin peeking cleanly above water + submerged stabilizers
	var tail_x := cx - 1.26
	_add_box(Vector3(0.22, 0.34, 0.032), Vector3(tail_x, hull_y + 0.11, 0.0), mats["sec"])
	_add_box(Vector3(0.20, 0.028, 0.48), Vector3(tail_x, hull_y + 0.02, 0.0), mats["gunmetal"])
	_add_torus(0.055, 0.08, Vector3(cx - 1.42, hull_y, 0.0), mats["gunmetal"], Vector3(0.0, 0.0, 90.0))

	# Port/starboard navigation lights on the sail
	_add_nav_lights(sail_x + 0.10, hull_y + 0.54, 0.115, mats)

func _build_scout(size: int, commander_id: String, mats: Dictionary) -> void:
	var length := float(size) - 0.18
	var cx := (float(size) - 1.0) * 0.5
	_add_faction_hull(commander_id, length, 0.52, 0.19, cx, mats)
	_add_faction_bridge(commander_id, Vector3(cx - 0.08, 0.28, 0), 0.72, mats)
	_add_gun_turret(cx + 0.48, 0.30, 1.0, 1, commander_id, mats)
	_add_nav_lights(cx, 0.46, 0.19, mats)

func _build_phantom_decoy(size: int, mats: Dictionary, ghost_valid: bool = true) -> void:
	# Haunted Cracked-Armor Warship: full sleek dark warship hull with glowing Voronoi violet fissures!
	var length := float(size) - 0.14
	var cx := (float(size) - 1.0) * 0.5

	var cracked_hull_mat: Material
	var cracked_deck_mat: Material
	var core_glow_mat: StandardMaterial3D

	if is_ghost:
		cracked_hull_mat = _make_std_mat(Color("#C77DFF"), 0.2, 0.3, true, ghost_valid, false, true)
		cracked_deck_mat = cracked_hull_mat
		core_glow_mat = _make_std_mat(Color("#00F5D4"), 0.2, 0.2, true, ghost_valid, false, true)
	else:
		var sm_hull := ShaderMaterial.new()
		sm_hull.shader = _phantom_shader
		sm_hull.set_shader_parameter("hull_color", Color("#1C1D26"))
		sm_hull.set_shader_parameter("crack_scale", 3.1)
		sm_hull.set_shader_parameter("crack_width", 0.095)
		cracked_hull_mat = sm_hull

		var sm_deck := ShaderMaterial.new()
		sm_deck.shader = _phantom_shader
		sm_deck.set_shader_parameter("hull_color", Color("#252433"))
		sm_deck.set_shader_parameter("crack_scale", 3.6)
		sm_deck.set_shader_parameter("crack_width", 0.085)
		cracked_deck_mat = sm_deck

		core_glow_mat = StandardMaterial3D.new()
		core_glow_mat.albedo_color = Color("#F5CCFF")
		core_glow_mat.emission_enabled = true
		core_glow_mat.emission = Color("#D65CFF")
		core_glow_mat.emission_energy_multiplier = 2.5

	var decoy_mats := mats.duplicate()
	decoy_mats["hull"] = cracked_hull_mat
	decoy_mats["deck"] = cracked_deck_mat
	decoy_mats["sec"] = cracked_hull_mat
	decoy_mats["glass"] = core_glow_mat
	decoy_mats["trim"] = core_glow_mat

	# Full cohesive sleek stealth warship silhouette with glowing cracks across hull, deck, bridge & turret
	_add_hull_piece(length, 0.64, 0.07, Vector3(cx, 0.0, 0), mats["gunmetal"], 1.04)
	_add_hull_piece(length, 0.56, 0.26, Vector3(cx, 0.06, 0), cracked_hull_mat, 1.22)
	_add_hull_piece(length - 0.16, 0.44, 0.03, Vector3(cx, 0.32, 0), cracked_deck_mat, 1.0)

	# Glowing violet fissure seam along the deck spine & waterline exhaust vents
	_add_box(Vector3(length * 0.68, 0.025, 0.045), Vector3(cx, 0.355, 0), core_glow_mat)
	for side in [-1.0, 1.0]:
		_add_box(Vector3(length * 0.52, 0.03, 0.03), Vector3(cx - 0.05, 0.24, side * 0.28), core_glow_mat)

	# Armored stealth pyramid bridge with glowing violet visor slit & cracked hull plating
	_add_cyl(0.20, 0.42, 0.40, Vector3(cx + 0.04, 0.52, 0), cracked_hull_mat, Vector3(0, 45, 0), null, 4)
	_add_cyl(0.09, 0.20, 0.20, Vector3(cx + 0.06, 0.80, 0), cracked_deck_mat, Vector3(0, 45, 0), null, 4)
	_add_box(Vector3(0.05, 0.055, 0.24), Vector3(cx + 0.27, 0.66, 0), core_glow_mat)

	# Fore stealth turret + aft violet reactor core ring
	_add_gun_turret(cx + 0.88, 0.36, 1.0, 2, "PHANTOM", decoy_mats)
	_radar_node = Node3D.new()
	_radar_node.position = Vector3(cx - 0.78, 0.38, 0)
	_model_root.add_child(_radar_node)
	_add_torus(0.16, 0.20, Vector3.ZERO, core_glow_mat, Vector3.ZERO, _radar_node)
	_add_sphere(0.08, Vector3(0, 0.03, 0), core_glow_mat, _radar_node)

	# Subtle violet spectral waterline glow hugging the hull
	if not is_ghost:
		var mist_mat := StandardMaterial3D.new()
		mist_mat.albedo_color = Color(0.68, 0.28, 1.0, 0.22)
		mist_mat.emission_enabled = true
		mist_mat.emission = Color("#A84DFF")
		mist_mat.emission_energy_multiplier = 0.85
		mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var mist := MeshInstance3D.new()
		mist.mesh = _create_curved_hull_mesh(length + 0.24, 0.78, 0.025, 1.0)
		mist.material_override = mist_mat
		mist.position = Vector3(cx, 0.015, 0)
		_model_root.add_child(mist)

func _build_gunboat(commander_id: String, mats: Dictionary) -> void:
	_add_faction_hull(commander_id, 0.84, 0.52, 0.18, 0.0, mats)
	_add_faction_bridge(commander_id, Vector3(-0.10, 0.26, 0), 0.55, mats)
	_add_gun_turret(0.20, 0.29, 1.0, 1, commander_id, mats)
