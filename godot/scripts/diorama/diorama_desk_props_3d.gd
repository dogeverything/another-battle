class_name DioramaDeskProps3D
extends Node3D

var _compass_needle: Node3D
var _dust_motes: Array[Dictionary] = []

func build_props() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_compass_needle = null
	_dust_motes.clear()

	var table_y := -0.22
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

	# 2. Sculpted Brass Naval Compass
	var comp := Node3D.new()
	comp.position = Vector3(7.6, table_y, 3.7)
	add_child(comp)
	_prop_cyl(0.94, 1.02, 0.10, Vector3(0, 0.05, 0), dark_brass, Vector3.ZERO, comp, 32)
	_prop_cyl(0.90, 0.94, 0.16, Vector3(0, 0.16, 0), brass, Vector3.ZERO, comp, 32)
	_prop_torus(0.80, 0.92, Vector3(0, 0.24, 0), brass, Vector3.ZERO, comp)
	_prop_cyl(0.10, 0.12, 0.16, Vector3(0, 0.18, -0.96), brass, Vector3(90, 0, 0), comp)
	_prop_torus(0.15, 0.21, Vector3(0, 0.18, -1.16), brass, Vector3.ZERO, comp)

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

	_compass_needle = Node3D.new()
	_compass_needle.position = Vector3(0, 0.268, 0)
	comp.add_child(_compass_needle)
	_prop_cyl(0.008, 0.065, 0.62, Vector3(0.31, 0, 0), crimson, Vector3(0, 0, -90), _compass_needle, 6)
	_prop_cyl(0.008, 0.065, 0.62, Vector3(-0.31, 0, 0), dark_metal, Vector3(0, 0, 90), _compass_needle, 6)
	_prop_cyl(0.075, 0.095, 0.07, Vector3(0, 0.01, 0), brass, Vector3.ZERO, _compass_needle, 16)

	var dome := MeshInstance3D.new()
	var dsph := SphereMesh.new()
	dsph.radius = 0.80
	dsph.height = 0.22
	dome.mesh = dsph
	dome.material_override = glass_dome
	dome.position = Vector3(0, 0.25, 0)
	comp.add_child(dome)

	# 3. Fanned Naval Sea Chart Folio, Parallel Brass Ruler & Sculpted Fountain Pen
	var folio := Node3D.new()
	folio.position = Vector3(7.95, table_y, -1.6)
	folio.rotation_degrees = Vector3(0, -8, 0)
	add_child(folio)
	_prop_box(Vector3(3.35, 0.045, 4.35), Vector3(0, 0.022, 0), leather, Vector3.ZERO, folio)
	for c_pt in [Vector3(-1.58, 0.048, -2.08), Vector3(1.58, 0.048, -2.08), Vector3(-1.58, 0.048, 2.08), Vector3(1.58, 0.048, 2.08)]:
		_prop_box(Vector3(0.24, 0.02, 0.24), c_pt, brass, Vector3.ZERO, folio)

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

	_prop_cyl(0.26, 0.34, 0.14, Vector3(0.85, 0.14, -1.35), brass, Vector3.ZERO, folio, 24)
	_prop_cyl(0.14, 0.26, 0.08, Vector3(0.85, 0.24, -1.35), dark_brass, Vector3.ZERO, folio, 24)
	_prop_cyl(0.07, 0.07, 0.09, Vector3(0.85, 0.31, -1.35), brass, Vector3.ZERO, folio, 16)

	var pen := Node3D.new()
	pen.position = Vector3(6.85, table_y + 0.125, 0.45)
	pen.rotation_degrees = Vector3(0, 32, 0)
	add_child(pen)
	_prop_cyl(0.048, 0.056, 1.35, Vector3(0, 0, 0), dark_metal, Vector3(0, 0, 90), pen, 16)
	_prop_cyl(0.058, 0.058, 0.14, Vector3(0.28, 0, 0), brass, Vector3(0, 0, 90), pen, 16)
	_prop_cyl(0.012, 0.046, 0.34, Vector3(0.84, 0, 0), brass, Vector3(0, 0, -90), pen, 12)
	_prop_cyl(0.046, 0.036, 0.24, Vector3(-0.78, 0, 0), dark_metal, Vector3(0, 0, 90), pen, 12)
	_prop_box(Vector3(0.45, 0.022, 0.028), Vector3(-0.32, 0.06, 0), brass, Vector3.ZERO, pen)

	var ruler := Node3D.new()
	ruler.position = Vector3(9.85, table_y + 0.025, 0.8)
	ruler.rotation_degrees = Vector3(0, -10, 0)
	add_child(ruler)
	_prop_box(Vector3(0.24, 0.035, 3.2), Vector3(-0.22, 0, 0), dark_metal, Vector3.ZERO, ruler)
	_prop_box(Vector3(0.24, 0.035, 3.2), Vector3(0.22, 0, 0), dark_metal, Vector3.ZERO, ruler)
	for rz in [-0.9, 0.9]:
		_prop_box(Vector3(0.56, 0.022, 0.08), Vector3(0, 0.03, rz), brass, Vector3(0, 26, 0), ruler)
		_prop_cyl(0.055, 0.055, 0.04, Vector3(-0.22, 0.035, rz - 0.11), brass, Vector3.ZERO, ruler, 12)
		_prop_cyl(0.055, 0.055, 0.04, Vector3(0.22, 0.035, rz + 0.11), brass, Vector3.ZERO, ruler, 12)

	# 4. Sculpted Turned-Brass Officer Banker's Desk Lamp
	var lamp := Node3D.new()
	lamp.position = Vector3(8.3, table_y, -6.2)
	lamp.rotation_degrees = Vector3(0, -40, 0)
	add_child(lamp)
	_prop_cyl(0.68, 0.76, 0.10, Vector3(0, 0.05, 0), dark_brass, Vector3.ZERO, lamp, 28)
	_prop_cyl(0.54, 0.66, 0.10, Vector3(0, 0.15, 0), brass, Vector3.ZERO, lamp, 28)
	_prop_cyl(0.24, 0.42, 0.14, Vector3(0, 0.27, 0), brass, Vector3.ZERO, lamp, 24)
	_prop_cyl(0.07, 0.09, 2.05, Vector3(0, 1.32, 0), brass, Vector3.ZERO, lamp, 16)
	_prop_cyl(0.13, 0.13, 0.14, Vector3(0, 1.25, 0), dark_brass, Vector3.ZERO, lamp, 16)
	_prop_cyl(0.10, 0.10, 0.22, Vector3(0, 2.38, 0), dark_brass, Vector3(0, 0, 90), lamp, 16)
	_prop_cyl(0.055, 0.065, 0.88, Vector3(0, 2.52, 0.40), brass, Vector3(68, 0, 0), lamp, 14)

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

	# 5. Sculpted Naval Officer Binoculars
	var bino := Node3D.new()
	bino.position = Vector3(-7.5, table_y + 0.25, -4.5)
	bino.rotation_degrees = Vector3(0, 34, 0)
	add_child(bino)
	for bz in [-0.33, 0.33]:
		_prop_cyl(0.17, 0.26, 1.05, Vector3(-0.08, 0, bz), rubber_grip, Vector3(0, 0, 90), bino, 20)
		_prop_cyl(0.265, 0.275, 0.12, Vector3(-0.62, 0, bz), brass, Vector3(0, 0, 90), bino, 20)
		_prop_cyl(0.21, 0.21, 0.04, Vector3(-0.67, 0, bz), lens_mat, Vector3(0, 0, 90), bino, 20)
		_prop_cyl(0.16, 0.18, 0.26, Vector3(0.55, 0, bz), dark_metal, Vector3(0, 0, 90), bino, 18)
		_prop_cyl(0.13, 0.15, 0.14, Vector3(0.73, 0, bz), rubber_grip, Vector3(0, 0, 90), bino, 18)
		_prop_cyl(0.10, 0.10, 0.03, Vector3(0.80, 0, bz), lens_mat, Vector3(0, 0, 90), bino, 16)
	_prop_cyl(0.06, 0.06, 1.05, Vector3(0.08, 0.03, 0), dark_metal, Vector3(0, 0, 90), bino, 14)
	_prop_cyl(0.11, 0.11, 0.24, Vector3(0.18, 0.03, 0), brass, Vector3(0, 0, 90), bino, 16)
	_prop_box(Vector3(0.18, 0.08, 0.62), Vector3(-0.22, 0.03, 0), dark_brass, Vector3.ZERO, bino)
	_prop_box(Vector3(0.18, 0.08, 0.56), Vector3(0.42, 0.03, 0), dark_brass, Vector3.ZERO, bino)

	# 6. Officer Naval Ceramic Mug with Brass Coaster
	var mug := Node3D.new()
	mug.position = Vector3(-7.6, table_y, 3.7)
	mug.rotation_degrees = Vector3(0, -28, 0)
	add_child(mug)
	_prop_cyl(0.56, 0.58, 0.04, Vector3(0, 0.02, 0), dark_brass, Vector3.ZERO, mug, 28)
	_prop_torus(0.52, 0.58, Vector3(0, 0.045, 0), brass, Vector3.ZERO, mug)
	_prop_cyl(0.39, 0.34, 0.72, Vector3(0, 0.40, 0), ceramic_navy, Vector3.ZERO, mug, 24)
	_prop_torus(0.35, 0.40, Vector3(0, 0.75, 0), brass, Vector3.ZERO, mug)
	_prop_cyl(0.33, 0.33, 0.03, Vector3(0, 0.71, 0), coffee_mat, Vector3.ZERO, mug, 24)
	_prop_torus(0.16, 0.22, Vector3(0.39, 0.42, 0), ceramic_navy, Vector3(90, 0, 0), mug)

	# 7. Left-Side Mission Dossier & Brass Tactical Peg Tray
	var dossier := Node3D.new()
	dossier.position = Vector3(-8.0, table_y, -0.45)
	dossier.rotation_degrees = Vector3(0, 14, 0)
	add_child(dossier)
	_prop_box(Vector3(2.45, 0.11, 3.05), Vector3(0, 0.055, 0), leather, Vector3.ZERO, dossier)
	_prop_box(Vector3(0.28, 0.03, 0.46), Vector3(1.18, 0.115, 0), brass, Vector3.ZERO, dossier)
	_prop_box(Vector3(2.15, 0.025, 2.75), Vector3(0.06, 0.125, -0.04), paper, Vector3(0, 4, 0), dossier)

	var tray := Node3D.new()
	tray.position = Vector3(-6.95, table_y, 1.85)
	tray.rotation_degrees = Vector3(0, -12, 0)
	add_child(tray)
	_prop_box(Vector3(1.55, 0.08, 0.76), Vector3(0, 0.04, 0), leather, Vector3.ZERO, tray)
	for rail in [
		[Vector3(1.62, 0.12, 0.06), Vector3(0, 0.07, -0.38)],
		[Vector3(1.62, 0.12, 0.06), Vector3(0, 0.07, 0.38)],
		[Vector3(0.06, 0.12, 0.76), Vector3(-0.78, 0.07, 0)],
		[Vector3(0.06, 0.12, 0.76), Vector3(0.78, 0.07, 0)]
	]:
		_prop_box(rail[0], rail[1], brass, Vector3.ZERO, tray)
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

	# 8. Dried Coffee-Cup Ring Stain & Drifting Dust Motes
	var stain_mat := StandardMaterial3D.new()
	stain_mat.albedo_color = Color(0.14, 0.08, 0.04, 0.42)
	stain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stain_mat.roughness = 0.88
	_prop_torus(0.32, 0.37, Vector3(-6.45, table_y + 0.012, 4.35), stain_mat, Vector3.ZERO, self)

	_build_dust_motes()

func update_ambient(delta: float, orbit_angle: float) -> void:
	if _compass_needle != null:
		_compass_needle.rotation.y = sin(orbit_angle * 2.5) * 0.25
	for dm in _dust_motes:
		var n: Node3D = dm["node"]
		if is_instance_valid(n):
			dm["phase"] = float(dm["phase"]) + delta * float(dm["speed"])
			var ph := float(dm["phase"])
			var bp: Vector3 = dm["base"]
			n.position = bp + Vector3(sin(ph) * 0.35, cos(ph * 0.7) * 0.22, cos(ph * 0.9) * 0.35)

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
	for _i in range(mote_count):
		var mi := MeshInstance3D.new()
		mi.mesh = sph
		mi.material_override = mote_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var base_p := Vector3(randf_range(-9.5, 9.5), randf_range(0.5, 4.4), randf_range(-7.5, 7.5))
		mi.position = base_p
		var s := randf_range(0.55, 1.35)
		mi.scale = Vector3(s, s, s)
		add_child(mi)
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
	(parent if parent != null else self).add_child(mi)
	return mi

func _prop_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	(parent if parent != null else self).add_child(mi)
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
	(parent if parent != null else self).add_child(mi)
	return mi
