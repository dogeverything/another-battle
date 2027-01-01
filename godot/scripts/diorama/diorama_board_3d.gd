class_name DioramaBoard3D
extends Node3D

const CELL_SIZE := 1.0

var is_enemy_board: bool = false
var show_hidden_ships: bool = true
var grid_width: int = GameConstants.GRID_SIZE
var grid_height: int = GameConstants.GRID_SIZE
var col_label_offset: int = 0
var seamless_open_side: String = "" # "", "RIGHT", "LEFT"
var is_arctic_theme: bool = false

var _basin_root: Node3D
var _water_mesh: MeshInstance3D
var _terrain_container: Node3D
var _terrain_signature: String = ""
var _units_container: Node3D
var _markers_container: Node3D
var _hover_container: Node3D
var _review_highlights_container: Node3D
var _ghost_unit: NavalUnitMesh3D
var _lifted_target_pos: Vector3 = Vector3.ZERO
var _lifted_active: bool = false
var _lifted_cache_key: String = ""
var _units_signature: String = ""
var _fog_root: Node3D
var _fog_materials: Array[ShaderMaterial] = []
var _fog_light: OmniLight3D
var _fog_active: bool = false
var _fog_tween: Tween = null
var _dim_veil: MeshInstance3D = null
var _dim_mat: StandardMaterial3D = null
var _dim_tween: Tween = null
var _is_dimmed: bool = false
var _frame_wood_mat: StandardMaterial3D = null
var _frame_trim_mat: StandardMaterial3D = null
var _wood_rails_root: Node3D = null
var _bamboo_frame_root: Node3D = null
var _applied_frame_cmd_id: String = ""
var _ember_nodes: Array[Node3D] = []
var _radar_ring_nodes: Array[Node3D] = []
var _sonar_nodes: Array[Node3D] = []
var _sunk_smoke_nodes: Array[Node3D] = []
var _reticle_spin_node: Node3D = null
var _reticle_pulse_node: Node3D = null
var _cell_marker_cache: Dictionary = {}
var _pulse_time: float = 0.0
var _bamboo_rail_w: float = 0.58
var _bamboo_span_outer: float = 11.16

var _miss_mat: StandardMaterial3D
var _hit_mat: StandardMaterial3D
var _ember_mat: StandardMaterial3D
var _char_mat: StandardMaterial3D
var _sonar_mat: StandardMaterial3D
var _trap_armed_mat: StandardMaterial3D
var _trap_triggered_mat: StandardMaterial3D
var _sunk_tile_mat: StandardMaterial3D
var _sunk_cmd_tile_mat: StandardMaterial3D
var _sunk_cmd_gold_mat: StandardMaterial3D
var _sunk_decoy_tile_mat: StandardMaterial3D
var _sunk_decoy_ring_mat: StandardMaterial3D
var _sunk_smoke_mat: StandardMaterial3D
var _ice_deep_mat: StandardMaterial3D
var _ice_base_mat: StandardMaterial3D
var _ice_peak_mat: StandardMaterial3D
var _ice_snow_mat: StandardMaterial3D
var _hover_shadow_mat: StandardMaterial3D
var _hover_mat_cache: Dictionary = {}

# Shared cached marker & hover meshes (zero per-shot / per-hover GPU mesh allocations)
static var _mesh_cache_ready: bool = false
static var _miss_ring_mesh: TorusMesh
static var _miss_peg_mesh: CylinderMesh
static var _hit_ring_mesh: TorusMesh
static var _hit_tick_h_mesh: BoxMesh
static var _hit_tick_v_mesh: BoxMesh
static var _char_disc_mesh: CylinderMesh
static var _ember_mesh: SphereMesh
static var _sunk_tile_mesh: BoxMesh
static var _sunk_bar_mesh: BoxMesh
static var _sunk_cmd_ring_mesh: TorusMesh
static var _sunk_cmd_diamond_mesh: BoxMesh
static var _sonar_ring_mesh: TorusMesh
static var _sonar_prism_mesh: BoxMesh
static var _trap_armed_ring_mesh: TorusMesh
static var _trap_armed_core_mesh: SphereMesh
static var _trap_trig_ring_mesh: TorusMesh
static var _trap_trig_buoy_mesh: SphereMesh
static var _hover_tile_mesh: BoxMesh
static var _hover_shadow_mesh: BoxMesh
static var _hover_beam_mesh: CylinderMesh
static var _flare_tile_mesh: BoxMesh
static var _reticle_arm_h_mesh: BoxMesh
static var _reticle_arm_v_mesh: BoxMesh
static var _sunk_smoke_mesh: SphereMesh
static var _bamboo_node_mesh: TorusMesh
static var _fog_noise_tex: ImageTexture
static var _fog_plane_meshes: Dictionary = {}

static func _ensure_shared_meshes() -> void:
	if _mesh_cache_ready:
		return
	_mesh_cache_ready = true
	_miss_ring_mesh = TorusMesh.new()
	_miss_ring_mesh.inner_radius = 0.22
	_miss_ring_mesh.outer_radius = 0.30
	_miss_ring_mesh.rings = 24
	_miss_ring_mesh.ring_segments = 10
	_miss_peg_mesh = CylinderMesh.new()
	_miss_peg_mesh.top_radius = 0.09
	_miss_peg_mesh.bottom_radius = 0.13
	_miss_peg_mesh.height = 0.22
	_miss_peg_mesh.radial_segments = 16
	_miss_peg_mesh.rings = 1
	_hit_ring_mesh = TorusMesh.new()
	_hit_ring_mesh.inner_radius = 0.34
	_hit_ring_mesh.outer_radius = 0.39
	_hit_ring_mesh.rings = 24
	_hit_ring_mesh.ring_segments = 10
	_hit_tick_h_mesh = BoxMesh.new()
	_hit_tick_h_mesh.size = Vector3(0.14, 0.03, 0.045)
	_hit_tick_v_mesh = BoxMesh.new()
	_hit_tick_v_mesh.size = Vector3(0.045, 0.03, 0.14)
	_char_disc_mesh = CylinderMesh.new()
	_char_disc_mesh.top_radius = 0.24
	_char_disc_mesh.bottom_radius = 0.26
	_char_disc_mesh.height = 0.03
	_char_disc_mesh.radial_segments = 16
	_char_disc_mesh.rings = 1
	_ember_mesh = SphereMesh.new()
	_ember_mesh.radius = 0.16
	_ember_mesh.height = 0.32
	_ember_mesh.radial_segments = 14
	_ember_mesh.rings = 8
	_sunk_tile_mesh = BoxMesh.new()
	_sunk_tile_mesh.size = Vector3(0.84, 0.05, 0.84)
	_sunk_bar_mesh = BoxMesh.new()
	_sunk_bar_mesh.size = Vector3(0.62, 0.03, 0.09)
	_sunk_cmd_ring_mesh = TorusMesh.new()
	_sunk_cmd_ring_mesh.inner_radius = 0.25
	_sunk_cmd_ring_mesh.outer_radius = 0.32
	_sunk_cmd_ring_mesh.rings = 24
	_sunk_cmd_ring_mesh.ring_segments = 10
	_sunk_cmd_diamond_mesh = BoxMesh.new()
	_sunk_cmd_diamond_mesh.size = Vector3(0.30, 0.05, 0.30)
	_sonar_ring_mesh = TorusMesh.new()
	_sonar_ring_mesh.inner_radius = 0.28
	_sonar_ring_mesh.outer_radius = 0.34
	_sonar_ring_mesh.rings = 24
	_sonar_ring_mesh.ring_segments = 10
	_sonar_prism_mesh = BoxMesh.new()
	_sonar_prism_mesh.size = Vector3(0.28, 0.28, 0.28)
	_trap_armed_ring_mesh = TorusMesh.new()
	_trap_armed_ring_mesh.inner_radius = 0.24
	_trap_armed_ring_mesh.outer_radius = 0.30
	_trap_armed_ring_mesh.rings = 24
	_trap_armed_ring_mesh.ring_segments = 10
	_trap_armed_core_mesh = SphereMesh.new()
	_trap_armed_core_mesh.radius = 0.09
	_trap_armed_core_mesh.height = 0.18
	_trap_armed_core_mesh.radial_segments = 12
	_trap_armed_core_mesh.rings = 6
	_trap_trig_ring_mesh = TorusMesh.new()
	_trap_trig_ring_mesh.inner_radius = 0.30
	_trap_trig_ring_mesh.outer_radius = 0.37
	_trap_trig_ring_mesh.rings = 24
	_trap_trig_ring_mesh.ring_segments = 10
	_trap_trig_buoy_mesh = SphereMesh.new()
	_trap_trig_buoy_mesh.radius = 0.18
	_trap_trig_buoy_mesh.height = 0.36
	_trap_trig_buoy_mesh.radial_segments = 14
	_trap_trig_buoy_mesh.rings = 8
	_hover_tile_mesh = BoxMesh.new()
	_hover_tile_mesh.size = Vector3(0.92, 0.04, 0.92)
	_hover_shadow_mesh = BoxMesh.new()
	_hover_shadow_mesh.size = Vector3(0.74, 0.015, 0.74)
	_hover_beam_mesh = CylinderMesh.new()
	_hover_beam_mesh.top_radius = 0.018
	_hover_beam_mesh.bottom_radius = 0.024
	_hover_beam_mesh.height = 0.84
	_hover_beam_mesh.radial_segments = 8
	_hover_beam_mesh.rings = 1
	_flare_tile_mesh = BoxMesh.new()
	_flare_tile_mesh.size = Vector3(0.92, 0.05, 0.92)
	_reticle_arm_h_mesh = BoxMesh.new()
	_reticle_arm_h_mesh.size = Vector3(0.24, 0.032, 0.055)
	_reticle_arm_v_mesh = BoxMesh.new()
	_reticle_arm_v_mesh.size = Vector3(0.055, 0.032, 0.24)
	_sunk_smoke_mesh = SphereMesh.new()
	_sunk_smoke_mesh.radius = 0.14
	_sunk_smoke_mesh.height = 0.24
	_sunk_smoke_mesh.radial_segments = 10
	_sunk_smoke_mesh.rings = 5

static func _get_fog_noise_texture() -> ImageTexture:
	if _fog_noise_tex != null:
		return _fog_noise_tex
	var fnl := FastNoiseLite.new()
	fnl.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fnl.frequency = 0.032
	fnl.fractal_type = FastNoiseLite.FRACTAL_FBM
	fnl.fractal_octaves = 4
	fnl.fractal_lacunarity = 2.0
	fnl.fractal_gain = 0.5
	var img := fnl.get_seamless_image(128, 128)
	_fog_noise_tex = ImageTexture.create_from_image(img)
	return _fog_noise_tex

static func prewarm_shared_resources() -> void:
	_ensure_shared_meshes()
	_get_fog_noise_texture()

func _ready() -> void:
	_init_shared_materials()
	_build_table_basin()

	_terrain_container = Node3D.new()
	_terrain_container.name = "Terrain"
	add_child(_terrain_container)

	_units_container = Node3D.new()
	_units_container.name = "Units"
	add_child(_units_container)

	_markers_container = Node3D.new()
	_markers_container.name = "Markers"
	add_child(_markers_container)

	_hover_container = Node3D.new()
	_hover_container.name = "Hover"
	add_child(_hover_container)

	_review_highlights_container = Node3D.new()
	_review_highlights_container.name = "ReviewHighlights"
	add_child(_review_highlights_container)

	_ghost_unit = NavalUnitMesh3D.new()
	_ghost_unit.visible = false
	add_child(_ghost_unit)

	_build_fog_overlay()

func board_span_x() -> float:
	return float(grid_width) * CELL_SIZE

func board_span_z() -> float:
	return float(grid_height) * CELL_SIZE

func _process(delta: float) -> void:
	_pulse_time += delta
	for i in range(_ember_nodes.size()):
		var en := _ember_nodes[i]
		if is_instance_valid(en):
			var s := 0.88 + sin(_pulse_time * 5.2 + float(i) * 1.4) * 0.16
			en.scale = Vector3(s, 0.36 + cos(_pulse_time * 6.0 + float(i)) * 0.08, s)
	for i in range(_radar_ring_nodes.size()):
		var rn := _radar_ring_nodes[i]
		if is_instance_valid(rn):
			rn.rotate_y(delta * 0.85)
	for i in range(_sonar_nodes.size()):
		var sn := _sonar_nodes[i]
		if is_instance_valid(sn):
			sn.rotate_y(delta * 2.4)
			sn.position.y = 0.42 + sin(_pulse_time * 4.5 + float(i)) * 0.08
	for i in range(_sunk_smoke_nodes.size()):
		var sm := _sunk_smoke_nodes[i]
		if is_instance_valid(sm):
			var ph := fmod(_pulse_time * 0.48 + float(i) * 0.37, 1.0)
			var env := sin(ph * PI)
			sm.position = Vector3(sin(_pulse_time * 1.4 + float(i)) * 0.08 * ph, 0.10 + ph * 0.68, cos(_pulse_time * 1.1 + float(i)) * 0.06 * ph)
			var sc := (0.45 + ph * 0.95) * env
			sm.scale = Vector3(sc, sc * 0.85, sc)
	if is_instance_valid(_reticle_spin_node):
		_reticle_spin_node.rotate_y(delta * 1.65)
	if is_instance_valid(_reticle_pulse_node):
		var rp := 1.0 + sin(_pulse_time * 6.0) * 0.055
		_reticle_pulse_node.scale = Vector3(rp, 1.0, rp)
	if _lifted_active and is_instance_valid(_ghost_unit) and _ghost_unit.visible:
		# Smoothly glide lifted ship in mid-air above the waves with gentle hover bobbing
		var bob_y := sin(_pulse_time * 3.8) * 0.055
		var target := _lifted_target_pos + Vector3(0.0, bob_y, 0.0)
		_ghost_unit.position = _ghost_unit.position.lerp(target, minf(1.0, delta * 18.0))
		_ghost_unit.rotation.z = sin(_pulse_time * 2.4) * 0.045 + 0.04
		_ghost_unit.rotation.x = cos(_pulse_time * 1.9) * 0.03

func _init_shared_materials() -> void:
	_miss_mat = StandardMaterial3D.new()
	_miss_mat.albedo_color = Color("#CFE9F5")
	_miss_mat.roughness = 0.25
	_miss_mat.emission_enabled = true
	_miss_mat.emission = Color("#74C7EC")
	_miss_mat.emission_energy_multiplier = 0.35

	_hit_mat = StandardMaterial3D.new()
	_hit_mat.albedo_color = Color("#FF3B5C")
	_hit_mat.roughness = 0.2
	_hit_mat.emission_enabled = true
	_hit_mat.emission = Color("#FF3B5C")
	_hit_mat.emission_energy_multiplier = 1.4

	_trap_armed_mat = StandardMaterial3D.new()
	_trap_armed_mat.albedo_color = Color(0.98, 0.80, 0.08, 0.55)
	_trap_armed_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trap_armed_mat.roughness = 0.25
	_trap_armed_mat.emission_enabled = true
	_trap_armed_mat.emission = Color("#FACC15")
	_trap_armed_mat.emission_energy_multiplier = 0.85

	_trap_triggered_mat = StandardMaterial3D.new()
	_trap_triggered_mat.albedo_color = Color("#FF3B30")
	_trap_triggered_mat.roughness = 0.2
	_trap_triggered_mat.emission_enabled = true
	_trap_triggered_mat.emission = Color("#FF595E")
	_trap_triggered_mat.emission_energy_multiplier = 1.8

	_sunk_tile_mat = StandardMaterial3D.new()
	_sunk_tile_mat.albedo_color = Color("#4A1822")
	_sunk_tile_mat.roughness = 0.82
	_sunk_tile_mat.emission_enabled = true
	_sunk_tile_mat.emission = Color("#8F1D2C")
	_sunk_tile_mat.emission_energy_multiplier = 0.35

	_sunk_cmd_tile_mat = StandardMaterial3D.new()
	_sunk_cmd_tile_mat.albedo_color = Color("#3D2B16")
	_sunk_cmd_tile_mat.roughness = 0.65
	_sunk_cmd_tile_mat.metallic = 0.35
	_sunk_cmd_tile_mat.emission_enabled = true
	_sunk_cmd_tile_mat.emission = Color("#A8741E")
	_sunk_cmd_tile_mat.emission_energy_multiplier = 0.45

	_sunk_cmd_gold_mat = StandardMaterial3D.new()
	_sunk_cmd_gold_mat.albedo_color = Color("#FFD166")
	_sunk_cmd_gold_mat.roughness = 0.22
	_sunk_cmd_gold_mat.metallic = 0.65
	_sunk_cmd_gold_mat.emission_enabled = true
	_sunk_cmd_gold_mat.emission = Color("#F59E0B")
	_sunk_cmd_gold_mat.emission_energy_multiplier = 1.35

	_sunk_decoy_tile_mat = StandardMaterial3D.new()
	_sunk_decoy_tile_mat.albedo_color = Color("#2C1940")
	_sunk_decoy_tile_mat.roughness = 0.62
	_sunk_decoy_tile_mat.emission_enabled = true
	_sunk_decoy_tile_mat.emission = Color("#5B3A82")
	_sunk_decoy_tile_mat.emission_energy_multiplier = 0.55

	_sunk_decoy_ring_mat = StandardMaterial3D.new()
	_sunk_decoy_ring_mat.albedo_color = Color("#DF7BFF")
	_sunk_decoy_ring_mat.roughness = 0.25
	_sunk_decoy_ring_mat.emission_enabled = true
	_sunk_decoy_ring_mat.emission = Color("#C77DFF")
	_sunk_decoy_ring_mat.emission_energy_multiplier = 1.65

	_sunk_smoke_mat = StandardMaterial3D.new()
	_sunk_smoke_mat.albedo_color = Color(0.08, 0.09, 0.12, 0.46)
	_sunk_smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sunk_smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_hover_shadow_mat = StandardMaterial3D.new()
	_hover_shadow_mat.albedo_color = Color(0.01, 0.03, 0.06, 0.45)
	_hover_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hover_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_ice_deep_mat = StandardMaterial3D.new()
	_ice_deep_mat.albedo_color = Color("#244357")
	_ice_deep_mat.roughness = 0.36
	_ice_deep_mat.metallic = 0.06
	_ice_deep_mat.metallic_specular = 0.32

	_ice_base_mat = StandardMaterial3D.new()
	_ice_base_mat.albedo_color = Color("#466B82")
	_ice_base_mat.roughness = 0.46
	_ice_base_mat.metallic = 0.04
	_ice_base_mat.metallic_specular = 0.28

	_ice_peak_mat = StandardMaterial3D.new()
	_ice_peak_mat.albedo_color = Color("#6D92A8")
	_ice_peak_mat.roughness = 0.42
	_ice_peak_mat.metallic = 0.03
	_ice_peak_mat.metallic_specular = 0.24

	_ice_snow_mat = StandardMaterial3D.new()
	_ice_snow_mat.albedo_color = Color("#9CB3C2")
	_ice_snow_mat.roughness = 0.88
	_ice_snow_mat.metallic = 0.0
	_ice_snow_mat.metallic_specular = 0.10

	_ensure_shared_meshes()

	_ember_mat = StandardMaterial3D.new()
	_ember_mat.albedo_color = Color("#FF7B29")
	_ember_mat.emission_enabled = true
	_ember_mat.emission = Color("#FF5A1F")
	_ember_mat.emission_energy_multiplier = 2.1
	_ember_mat.roughness = 0.45

	_char_mat = StandardMaterial3D.new()
	_char_mat.albedo_color = Color("#1A1315")
	_char_mat.roughness = 0.92

	_sonar_mat = StandardMaterial3D.new()
	_sonar_mat.albedo_color = Color("#FFE66D")
	_sonar_mat.emission_enabled = true
	_sonar_mat.emission = Color("#FFE66D")
	_sonar_mat.emission_energy_multiplier = 1.7

func configure(enemy_mode: bool, _title_text: String = "", show_ships: bool = true) -> void:
	is_enemy_board = enemy_mode
	show_hidden_ships = show_ships
	if _water_mesh != null and _water_mesh.material_override is ShaderMaterial:
		var sm: ShaderMaterial = _water_mesh.material_override
		sm.set_shader_parameter("is_enemy_tint", 1.0 if enemy_mode else 0.0)
		sm.set_shader_parameter("is_arctic_theme", 1.0 if is_arctic_theme else 0.0)
		sm.set_shader_parameter("grid_dims", Vector2(float(grid_width), float(grid_height)))

func configure_map(w: int, h: int, open_side: String = "", arctic: bool = false, col_offset: int = 0) -> void:
	var changed := (w != grid_width or h != grid_height or open_side != seamless_open_side or arctic != is_arctic_theme or col_offset != col_label_offset)
	grid_width = maxi(1, w)
	grid_height = maxi(1, h)
	seamless_open_side = open_side
	is_arctic_theme = arctic
	col_label_offset = col_offset
	if changed and is_inside_tree():
		_applied_frame_cmd_id = ""
		_terrain_signature = ""
		_build_table_basin()
		_build_fog_overlay()
	configure(is_enemy_board, "", show_hidden_ships)

func _build_table_basin() -> void:
	if _basin_root != null:
		remove_child(_basin_root)
		_basin_root.queue_free()
	_basin_root = Node3D.new()
	_basin_root.name = "BasinRoot"
	add_child(_basin_root)
	move_child(_basin_root, 0)
	_bamboo_frame_root = null

	var span_x := board_span_x()
	var span_z := board_span_z()
	var open_right := seamless_open_side == "RIGHT"
	var open_left := seamless_open_side == "LEFT"

	var wood_mat := StandardMaterial3D.new()
	if is_arctic_theme:
		# Deep obsidian-slate polar icebreaker steel frame
		wood_mat.albedo_color = Color("#111C28")
		wood_mat.roughness = 0.42
		wood_mat.metallic = 0.56
		wood_mat.metallic_specular = 0.50
	else:
		var wood_tex := ThemeHelper.load_texture_safe("res://assets/textures/tex_walnut_wood.jpg")
		if wood_tex != null:
			wood_mat.albedo_texture = wood_tex
			wood_mat.albedo_color = Color("#C9B29B")
			wood_mat.uv1_triplanar = true
			wood_mat.uv1_scale = Vector3(0.24, 0.24, 0.24)
		else:
			wood_mat.albedo_color = Color("#241914")
		wood_mat.roughness = 0.66
		wood_mat.metallic = 0.02
		wood_mat.metallic_specular = 0.25
	_frame_wood_mat = wood_mat

	var brass_mat := StandardMaterial3D.new()
	if is_arctic_theme:
		brass_mat.albedo_color = Color("#3B6B8A")
		brass_mat.metallic = 0.55
		brass_mat.roughness = 0.30
		brass_mat.emission_enabled = true
		brass_mat.emission = Color("#1E567A")
		brass_mat.emission_energy_multiplier = 0.28
	else:
		brass_mat.albedo_color = Color("#C89B52")
		brass_mat.metallic = 0.68
		brass_mat.roughness = 0.44
		brass_mat.metallic_specular = 0.38
	_frame_trim_mat = brass_mat

	# Sunken basin floor under water
	var floor_mi := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(span_x + 0.2, 0.2, span_z + 0.2)
	floor_mi.mesh = floor_box
	floor_mi.position = Vector3(0, -0.35, 0)
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#081B2C") if is_arctic_theme else Color("#061320")
	floor_mi.material_override = floor_mat
	_basin_root.add_child(floor_mi)

	# Stylized ocean plane
	_water_mesh = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(span_x, span_z)
	plane.subdivide_width = 24
	plane.subdivide_depth = 24
	_water_mesh.mesh = plane
	_water_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var water_shader: Shader = load("res://shaders/ocean_diorama.gdshader")
	var sm := ShaderMaterial.new()
	sm.shader = water_shader
	sm.set_shader_parameter("is_enemy_tint", 1.0 if is_enemy_board else 0.0)
	sm.set_shader_parameter("is_arctic_theme", 1.0 if is_arctic_theme else 0.0)
	sm.set_shader_parameter("grid_dims", Vector2(float(grid_width), float(grid_height)))
	_water_mesh.material_override = sm
	_water_mesh.position = Vector3(0, 0.0, 0)
	_basin_root.add_child(_water_mesh)

	# Raised wooden war-table frame rails around the basin (open edge omitted on seamless map)
	_wood_rails_root = Node3D.new()
	_wood_rails_root.name = "WoodRails"
	_basin_root.add_child(_wood_rails_root)

	var rail_h := 0.42
	var rail_w := 0.58
	var extra_left := 0.0 if open_left else rail_w
	var extra_right := 0.0 if open_right else rail_w
	var top_bot_w := span_x + extra_left + extra_right
	var top_bot_cx := (extra_right - extra_left) * 0.5

	var rails: Array = [
		[Vector3(top_bot_w, rail_h, rail_w), Vector3(top_bot_cx, 0.05, -span_z * 0.5 - rail_w * 0.5)],
		[Vector3(top_bot_w, rail_h, rail_w), Vector3(top_bot_cx, 0.05, span_z * 0.5 + rail_w * 0.5)]
	]
	if not open_left:
		rails.append([Vector3(rail_w, rail_h, span_z), Vector3(-span_x * 0.5 - rail_w * 0.5, 0.05, 0)])
	if not open_right:
		rails.append([Vector3(rail_w, rail_h, span_z), Vector3(span_x * 0.5 + rail_w * 0.5, 0.05, 0)])

	for r in rails:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = r[0]
		mi.mesh = b
		mi.position = r[1]
		mi.material_override = wood_mat
		_wood_rails_root.add_child(mi)

	_bamboo_rail_w = rail_w
	_bamboo_span_outer = span_x + rail_w * 2.0

	# Inner brass trim strips
	var trim_h := 0.06
	var trim_w := 0.08
	var trims: Array = [
		[Vector3(span_x + (0.0 if open_left else 0.08) + (0.0 if open_right else 0.08), trim_h, trim_w), Vector3(((0.0 if open_right else 0.08) - (0.0 if open_left else 0.08)) * 0.5, 0.27, -span_z * 0.5 - 0.04)],
		[Vector3(span_x + (0.0 if open_left else 0.08) + (0.0 if open_right else 0.08), trim_h, trim_w), Vector3(((0.0 if open_right else 0.08) - (0.0 if open_left else 0.08)) * 0.5, 0.27, span_z * 0.5 + 0.04)]
	]
	if not open_left:
		trims.append([Vector3(trim_w, trim_h, span_z), Vector3(-span_x * 0.5 - 0.04, 0.27, 0)])
	if not open_right:
		trims.append([Vector3(trim_w, trim_h, span_z), Vector3(span_x * 0.5 + 0.04, 0.27, 0)])

	for t in trims:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = t[0]
		mi.mesh = b
		mi.position = t[1]
		mi.material_override = brass_mat
		_basin_root.add_child(mi)

	if is_arctic_theme:
		_build_arctic_frame_decor(span_x, span_z, rail_w, open_left, open_right)

	# Coordinate Labels (columns along top rim, rows along outer left/right rim)
	var lbl_col := Color("#94B8D0") if is_arctic_theme else Color("#E7C686")
	for i in range(grid_width):
		var ci := i + col_label_offset
		if ci >= GameConstants.COL_LABELS.size():
			break
		var col_lbl := Label3D.new()
		col_lbl.text = GameConstants.COL_LABELS[ci]
		col_lbl.pixel_size = 0.0080
		col_lbl.font_size = 36
		col_lbl.modulate = lbl_col
		col_lbl.outline_size = 4
		col_lbl.rotation_degrees = Vector3(-90, 0, 0)
		col_lbl.position = Vector3((float(i) - (float(grid_width) - 1.0) * 0.5) * CELL_SIZE, 0.28, -span_z * 0.5 - 0.30)
		_basin_root.add_child(col_lbl)

	if not open_left:
		for j in range(grid_height):
			if j >= GameConstants.ROW_LABELS.size():
				break
			var row_lbl := Label3D.new()
			row_lbl.text = GameConstants.ROW_LABELS[j]
			row_lbl.pixel_size = 0.0080
			row_lbl.font_size = 34
			row_lbl.modulate = lbl_col
			row_lbl.outline_size = 4
			row_lbl.rotation_degrees = Vector3(-90, 0, 0)
			row_lbl.position = Vector3(-span_x * 0.5 - 0.31, 0.28, (float(j) - (float(grid_height) - 1.0) * 0.5) * CELL_SIZE)
			_basin_root.add_child(row_lbl)
	elif not open_right:
		for j in range(grid_height):
			if j >= GameConstants.ROW_LABELS.size():
				break
			var row_lbl_r := Label3D.new()
			row_lbl_r.text = GameConstants.ROW_LABELS[j]
			row_lbl_r.pixel_size = 0.0080
			row_lbl_r.font_size = 34
			row_lbl_r.modulate = lbl_col
			row_lbl_r.outline_size = 4
			row_lbl_r.rotation_degrees = Vector3(-90, 0, 0)
			row_lbl_r.position = Vector3(span_x * 0.5 + 0.31, 0.28, (float(j) - (float(grid_height) - 1.0) * 0.5) * CELL_SIZE)
			_basin_root.add_child(row_lbl_r)

	# Soft focus-dimming veil seated flush on top of the wooden frame
	_dim_veil = MeshInstance3D.new()
	var dv_plane := PlaneMesh.new()
	dv_plane.size = Vector2(span_x + (0.0 if open_left else 0.58) + (0.0 if open_right else 0.58), span_z + 1.16)
	_dim_veil.mesh = dv_plane
	_dim_veil.position = Vector3(top_bot_cx, 0.275, 0.0)
	_dim_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dim_mat = StandardMaterial3D.new()
	_dim_mat.albedo_color = Color(0.02, 0.04, 0.07, 0.0)
	_dim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dim_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_dim_mat.render_priority = 4
	_dim_veil.material_override = _dim_mat
	_dim_veil.visible = false
	_basin_root.add_child(_dim_veil)

func set_focus_dimmed(dimmed: bool, immediate: bool = false) -> void:
	if _dim_veil == null or _dim_mat == null:
		return
	if _is_dimmed == dimmed and not immediate:
		return
	_is_dimmed = dimmed
	if _dim_tween != null and _dim_tween.is_valid():
		_dim_tween.kill()
	var target_a := 0.34 if dimmed else 0.0
	if immediate:
		_dim_mat.albedo_color.a = target_a
		_dim_veil.visible = target_a > 0.005
		return
	if dimmed:
		_dim_veil.visible = true
	var start_a := _dim_mat.albedo_color.a
	_dim_tween = create_tween()
	_dim_tween.tween_method(func(a: float) -> void:
		if _dim_mat != null:
			_dim_mat.albedo_color.a = a
	, start_a, target_a, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not dimmed:
		_dim_tween.tween_callback(func() -> void:
			if is_instance_valid(_dim_veil) and not _is_dimmed:
				_dim_veil.visible = false
		)

func _create_mitered_bamboo_pole_mesh(half_offset: float, culm_r: float, segments: int = 36) -> ArrayMesh:
	# Smooth cylindrical bamboo pole along X with exact 45-degree miter cuts at both ends
	# Local +Z faces outward from the board center so 4 rotated instances meet at sharp 90-degree corners.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segments):
		var t0 := TAU * float(i) / float(segments)
		var t1 := TAU * float(i + 1) / float(segments)
		var n0 := Vector3(0.0, sin(t0), cos(t0))
		var n1 := Vector3(0.0, sin(t1), cos(t1))
		var y0 := culm_r * n0.y
		var z0 := culm_r * n0.z
		var y1 := culm_r * n1.y
		var z1 := culm_r * n1.z
		var x0 := half_offset + z0
		var x1 := half_offset + z1

		var p00 := Vector3(-x0, y0, z0)
		var p10 := Vector3(x0, y0, z0)
		var p01 := Vector3(-x1, y1, z1)
		var p11 := Vector3(x1, y1, z1)

		var v0 := float(i) / float(segments)
		var v1 := float(i + 1) / float(segments)

		# CW winding viewed from outside (+Z at t=0, +Y at t=PI/2)
		st.set_normal(n0)
		st.set_uv(Vector2(0.0, v0))
		st.add_vertex(p00)
		st.set_normal(n1)
		st.set_uv(Vector2(0.0, v1))
		st.add_vertex(p01)
		st.set_normal(n1)
		st.set_uv(Vector2(1.0, v1))
		st.add_vertex(p11)

		st.set_normal(n0)
		st.set_uv(Vector2(0.0, v0))
		st.add_vertex(p00)
		st.set_normal(n1)
		st.set_uv(Vector2(1.0, v1))
		st.add_vertex(p11)
		st.set_normal(n0)
		st.set_uv(Vector2(1.0, v0))
		st.add_vertex(p10)
	return st.commit()

func _build_bamboo_frame(rail_w: float, _span_outer: float) -> void:
	# Bamboo frame is only used on closed square boards (not seamless open-edge boards)
	if seamless_open_side != "":
		return
	_bamboo_frame_root = Node3D.new()
	_bamboo_frame_root.name = "BambooFrame"
	_bamboo_frame_root.visible = false
	_basin_root.add_child(_bamboo_frame_root)

	# Aged smoked Vietnamese bamboo (tre già) harmonized with the darker war-table woods
	var culm_mat := StandardMaterial3D.new()
	var grain_tex := ThemeHelper.load_texture_safe("res://assets/textures/tex_walnut_wood.jpg")
	if grain_tex != null:
		culm_mat.albedo_texture = grain_tex
		culm_mat.albedo_color = Color("#8A6E3E")
		culm_mat.uv1_triplanar = true
		culm_mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	else:
		culm_mat.albedo_color = Color("#544021")
	culm_mat.roughness = 0.60
	culm_mat.metallic = 0.02
	culm_mat.metallic_specular = 0.26

	# Darker aged bamboo internode ridge
	var node_mat := StandardMaterial3D.new()
	node_mat.albedo_color = Color("#342512")
	node_mat.roughness = 0.68
	node_mat.metallic = 0.02
	node_mat.metallic_specular = 0.22

	var half_offset := board_span_x() * 0.5 + rail_w * 0.5
	var culm_r := 0.275
	var culm_y := -0.01

	# Smooth 45-degree miter-cut bamboo pole mesh sized to current board span
	var pole_mesh := _create_mitered_bamboo_pole_mesh(half_offset, culm_r, 20)

	# Smooth organic rounded bamboo node ring (cached statically, low-poly)
	if _bamboo_node_mesh == null:
		_bamboo_node_mesh = TorusMesh.new()
		_bamboo_node_mesh.inner_radius = culm_r - 0.018
		_bamboo_node_mesh.outer_radius = culm_r + 0.018
		_bamboo_node_mesh.rings = 16
		_bamboo_node_mesh.ring_segments = 8
	var node_mesh := _bamboo_node_mesh

	# Place bamboo joints cleanly between coordinate labels A-J / 1-10
	var joint_offsets := [-4.0, -2.0, 0.0, 2.0, 4.0]

	# Four mitered sides: South (+Z), North (-Z), East (+X), West (-X)
	var sides := [
		{"pos": Vector3(0.0, culm_y, half_offset), "rot_y": 0.0},
		{"pos": Vector3(0.0, culm_y, -half_offset), "rot_y": 180.0},
		{"pos": Vector3(half_offset, culm_y, 0.0), "rot_y": 90.0},
		{"pos": Vector3(-half_offset, culm_y, 0.0), "rot_y": -90.0}
	]
	for s in sides:
		var side_root := Node3D.new()
		side_root.position = s["pos"]
		side_root.rotation_degrees = Vector3(0.0, float(s["rot_y"]), 0.0)
		_bamboo_frame_root.add_child(side_root)

		var pole := MeshInstance3D.new()
		pole.mesh = pole_mesh
		pole.material_override = culm_mat
		side_root.add_child(pole)

		for jx in joint_offsets:
			var ring := MeshInstance3D.new()
			ring.mesh = node_mesh
			ring.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			ring.position = Vector3(jx, 0.0, 0.0)
			ring.material_override = node_mat
			side_root.add_child(ring)

func _build_arctic_frame_decor(span_x: float, span_z: float, rail_w: float, open_left: bool, open_right: bool) -> void:
	var decor := Node3D.new()
	decor.name = "ArcticFrameDecor"
	_basin_root.add_child(decor)

	var armor_mat := StandardMaterial3D.new()
	armor_mat.albedo_color = Color("#1A2B3C")
	armor_mat.metallic = 0.65
	armor_mat.roughness = 0.34

	var dark_lip_mat := StandardMaterial3D.new()
	dark_lip_mat.albedo_color = Color("#0B131C")
	dark_lip_mat.metallic = 0.50
	dark_lip_mat.roughness = 0.48

	var rivet_mat := StandardMaterial3D.new()
	rivet_mat.albedo_color = Color("#5A819E")
	rivet_mat.metallic = 0.78
	rivet_mat.roughness = 0.26

	var frost_accent_mat := StandardMaterial3D.new()
	frost_accent_mat.albedo_color = Color("#2C5370")
	frost_accent_mat.roughness = 0.32
	frost_accent_mat.metallic = 0.22
	frost_accent_mat.emission_enabled = true
	frost_accent_mat.emission = Color("#1B4965")
	frost_accent_mat.emission_energy_multiplier = 0.25

	# Dark outer stepped armor bumper along outer perimeter
	var extra_l := 0.0 if open_left else (rail_w + 0.14)
	var extra_r := 0.0 if open_right else (rail_w + 0.14)
	var bumper_w := span_x + extra_l + extra_r
	var bumper_cx := (extra_r - extra_l) * 0.5
	for bz_sign in [-1.0, 1.0]:
		var b_mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(bumper_w, 0.26, 0.14)
		b_mi.mesh = bm
		b_mi.position = Vector3(bumper_cx, -0.02, float(bz_sign) * (span_z * 0.5 + rail_w + 0.07))
		b_mi.material_override = dark_lip_mat
		decor.add_child(b_mi)
	if not open_left:
		var bl := MeshInstance3D.new()
		var blm := BoxMesh.new()
		blm.size = Vector3(0.14, 0.26, span_z + rail_w * 2.0)
		bl.mesh = blm
		bl.position = Vector3(-span_x * 0.5 - rail_w - 0.07, -0.02, 0.0)
		bl.material_override = dark_lip_mat
		decor.add_child(bl)
	if not open_right:
		var br := MeshInstance3D.new()
		var brm := BoxMesh.new()
		brm.size = Vector3(0.14, 0.26, span_z + rail_w * 2.0)
		br.mesh = brm
		br.position = Vector3(span_x * 0.5 + rail_w + 0.07, -0.02, 0.0)
		br.material_override = dark_lip_mat
		decor.add_child(br)

	# Sleek armored steel corner gussets + flush rivets at closed outer corners
	var corner_xs: Array[float] = []
	if not open_left:
		corner_xs.append(-span_x * 0.5 - rail_w * 0.5)
	if not open_right:
		corner_xs.append(span_x * 0.5 + rail_w * 0.5)
	var corner_zs: Array[float] = [-span_z * 0.5 - rail_w * 0.5, span_z * 0.5 + rail_w * 0.5]

	var rivet_mesh := CylinderMesh.new()
	rivet_mesh.top_radius = 0.045
	rivet_mesh.bottom_radius = 0.05
	rivet_mesh.height = 0.04
	rivet_mesh.radial_segments = 10

	for cx in corner_xs:
		for cz in corner_zs:
			var plate := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(rail_w + 0.16, 0.46, rail_w + 0.16)
			plate.mesh = pm
			plate.position = Vector3(cx, 0.07, cz)
			plate.material_override = armor_mat
			decor.add_child(plate)

			# Subtle frosted chamfer strip on top of corner plate
			var inset := MeshInstance3D.new()
			var im := BoxMesh.new()
			im.size = Vector3(rail_w * 0.62, 0.04, rail_w * 0.62)
			inset.mesh = im
			inset.position = Vector3(cx, 0.31, cz)
			inset.material_override = frost_accent_mat
			decor.add_child(inset)

			for rx in [-0.22, 0.22]:
				for rz in [-0.22, 0.22]:
					var rv := MeshInstance3D.new()
					rv.mesh = rivet_mesh
					rv.position = Vector3(cx + float(rx), 0.315, cz + float(rz))
					rv.material_override = rivet_mat
					decor.add_child(rv)

	# Sleek armored seam ribs along the bottom rail
	var bot_z := span_z * 0.5 + rail_w * 0.5
	var rib_xs := [-span_x * 0.33, 0.0, span_x * 0.33]
	for rx in rib_xs:
		var rib := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.42, 0.05, rail_w + 0.06)
		rib.mesh = rm
		rib.position = Vector3(float(rx), 0.275, bot_z)
		rib.material_override = armor_mat
		decor.add_child(rib)

func apply_commander_frame(commander_id: String) -> void:
	if commander_id == "" or commander_id == _applied_frame_cmd_id:
		return
	_applied_frame_cmd_id = commander_id
	# Special Arctic map keeps its signature Frosted Steel & Ice Crystal frame
	if is_arctic_theme:
		if _wood_rails_root != null:
			_wood_rails_root.visible = true
		if _bamboo_frame_root != null:
			_bamboo_frame_root.visible = false
		return
	var cmd := GameConstants.get_commander(commander_id)
	var style := String(cmd.get("frameStyle", "wood"))
	var wood_col: Color = cmd.get("frameWoodColor", Color("#A98465"))
	var wood_rough := float(cmd.get("frameWoodRoughness", 0.46))
	var trim_col: Color = cmd.get("frameTrimColor", Color("#C89B52"))

	if _frame_trim_mat != null:
		_frame_trim_mat.albedo_color = trim_col
	if style == "bamboo" and seamless_open_side == "" and grid_width == grid_height:
		if _wood_rails_root != null:
			_wood_rails_root.visible = false
		if _bamboo_frame_root == null:
			_build_bamboo_frame(_bamboo_rail_w, _bamboo_span_outer)
		if _bamboo_frame_root != null:
			_bamboo_frame_root.visible = true
	else:
		if _wood_rails_root != null:
			_wood_rails_root.visible = true
		if _bamboo_frame_root != null:
			_bamboo_frame_root.visible = false
		if _frame_wood_mat != null:
			_frame_wood_mat.albedo_color = wood_col if not is_arctic_theme else wood_col.lerp(Color("#8FB4CC"), 0.38)
			_frame_wood_mat.roughness = wood_rough

func _build_fog_overlay() -> void:
	if _fog_root != null:
		remove_child(_fog_root)
		_fog_root.queue_free()
	_fog_root = Node3D.new()
	_fog_root.name = "ArcticFog"
	_fog_root.visible = false
	add_child(_fog_root)
	_fog_materials.clear()

	var fog_shader: Shader = load("res://shaders/fog_cloud.gdshader")
	var noise_tex := _get_fog_noise_texture()
	var sx := board_span_x()
	var sz := board_span_z()
	# Heavy dry-ice smoke pooled snugly inside the basin
	var layer_cfgs := [
		{"y": 0.14, "pad": 0.04, "scale": 1.15, "seed": 0.8, "dir": Vector2(0.018, -0.014), "base_op": 1.0, "spill": 0.0, "alpha": 1.0},
		{"y": 0.25, "pad": 0.06, "scale": 1.55, "seed": 3.1, "dir": Vector2(-0.020, 0.018), "base_op": 0.0, "spill": 0.0, "alpha": 0.72},
		{"y": 0.34, "pad": 1.15, "scale": 1.75, "seed": 6.4, "dir": Vector2(0.016, -0.013), "base_op": 0.0, "spill": 1.0, "alpha": 0.62}
	]
	for idx in range(layer_cfgs.size()):
		var cfg: Dictionary = layer_cfgs[idx]
		var pad := float(cfg["pad"])
		var pw := sx + pad
		var ph := sz + pad
		var pkey := "%.2fx%.2f" % [pw, ph]
		var plane: PlaneMesh = _fog_plane_meshes.get(pkey, null)
		if plane == null:
			plane = PlaneMesh.new()
			plane.size = Vector2(pw, ph)
			plane.subdivide_width = 12
			plane.subdivide_depth = 12
			_fog_plane_meshes[pkey] = plane
		var mi := MeshInstance3D.new()
		mi.mesh = plane
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm := ShaderMaterial.new()
		sm.shader = fog_shader
		sm.render_priority = idx
		sm.set_shader_parameter("noise_tex", noise_tex)
		sm.set_shader_parameter("density", 0.0)
		sm.set_shader_parameter("base_opacity", float(cfg["base_op"]))
		sm.set_shader_parameter("is_spill_layer", float(cfg["spill"]))
		sm.set_shader_parameter("max_alpha", float(cfg["alpha"]))
		sm.set_shader_parameter("noise_scale", float(cfg["scale"]))
		sm.set_shader_parameter("layer_seed", float(cfg["seed"]))
		sm.set_shader_parameter("scroll_dir", cfg["dir"])
		mi.material_override = sm
		mi.position = Vector3(0, float(cfg["y"]), 0)
		_fog_root.add_child(mi)
		_fog_materials.append(sm)

	# Soft icy-blue glow pooled right inside the basin
	_fog_light = OmniLight3D.new()
	_fog_light.light_color = Color("#8BD8F2")
	_fog_light.light_energy = 0.0
	_fog_light.omni_range = 7.5
	_fog_light.position = Vector3(0, 0.85, 0)
	_fog_root.add_child(_fog_light)

func _set_fog_visible(active: bool) -> void:
	if _fog_active == active and (_fog_root.visible == active or _fog_tween != null):
		return
	_fog_active = active
	if _fog_tween != null and _fog_tween.is_valid():
		_fog_tween.kill()

	if active:
		_fog_root.visible = true
		# Smoothly rise from bottom of the basin to fill up to the rim like pouring heavy smoke into a cup!
		_fog_root.position.y = -0.22
		_fog_root.scale = Vector3(0.98, 0.35, 0.98)
		_fog_tween = create_tween()
		_fog_tween.set_parallel(true)
		_fog_tween.tween_property(_fog_root, "position:y", 0.0, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_fog_tween.tween_property(_fog_root, "scale", Vector3.ONE, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if _fog_light != null:
			_fog_tween.tween_property(_fog_light, "light_energy", 0.65, 0.75)
		_fog_tween.tween_method(func(v: float) -> void:
			for sm in _fog_materials:
				sm.set_shader_parameter("density", v)
		, 0.0, 1.0, 0.75)
	else:
		_fog_tween = create_tween()
		_fog_tween.set_parallel(true)
		_fog_tween.tween_property(_fog_root, "position:y", -0.18, 0.60)
		if _fog_light != null:
			_fog_tween.tween_property(_fog_light, "light_energy", 0.0, 0.55)
		_fog_tween.tween_method(func(v: float) -> void:
			for sm in _fog_materials:
				sm.set_shader_parameter("density", v)
		, 1.0, 0.0, 0.60)
		_fog_tween.chain().tween_callback(func() -> void:
			if not _fog_active:
				_fog_root.visible = false
				_fog_root.position.y = 0.0
		)

func cell_to_local(x: int, y: int, height: float = 0.0) -> Vector3:
	return Vector3(
		(float(x) - (float(grid_width) - 1.0) * 0.5) * CELL_SIZE,
		height,
		(float(y) - (float(grid_height) - 1.0) * 0.5) * CELL_SIZE
	)

func cell_to_world(x: int, y: int, height: float = 0.0) -> Vector3:
	return to_global(cell_to_local(x, y, height))

func world_to_cell(world_pos: Vector3) -> Vector2i:
	var local := to_local(world_pos)
	var gx := int(floor(local.x / CELL_SIZE + float(grid_width) * 0.5))
	var gy := int(floor(local.z / CELL_SIZE + float(grid_height) * 0.5))
	if gx < 0 or gx >= grid_width or gy < 0 or gy >= grid_height:
		return Vector2i(-1, -1)
	return Vector2i(gx, gy)

func get_unit_mesh(unit_id: String) -> NavalUnitMesh3D:
	if _units_container == null:
		return null
	for child in _units_container.get_children():
		if child is NavalUnitMesh3D and not child.is_queued_for_deletion() and child.unit_id == unit_id:
			return child
	return null

func play_unit_hit_recoil(unit_id: String) -> void:
	var ship := get_unit_mesh(unit_id)
	if ship != null:
		ship.play_hit_recoil()

func play_unit_sink_animation(unit_id: String, fallback_unit: Dictionary = {}, commander_id: String = "SPLITTER") -> void:
	_units_signature = ""
	var ship := get_unit_mesh(unit_id)
	if ship == null and not fallback_unit.is_empty():
		# Enemy ship was hidden by Fog of War -> reveal its real 3D model so player sees it list & sink!
		var reveal_unit := fallback_unit.duplicate(true)
		reveal_unit["isSunk"] = false
		var ax := int(reveal_unit.get("anchorX", -1))
		var ay := int(reveal_unit.get("anchorY", -1))
		var cells: Array = reveal_unit.get("cells", [])
		if (ax < 0 or ay < 0) and not cells.is_empty():
			if String(reveal_unit.get("type", "")) == "base":
				var sx := 0
				var sy := 0
				for pt in cells:
					sx += int(pt["x"])
					sy += int(pt["y"])
				ax = int(round(float(sx) / float(cells.size())))
				ay = int(round(float(sy) / float(cells.size())))
			else:
				var min_x := 99
				var min_y := 99
				var max_y := -1
				for pt in cells:
					var px := int(pt["x"])
					var py := int(pt["y"])
					if px < min_x: min_x = px
					if py < min_y: min_y = py
					if py > max_y: max_y = py
				ax = min_x
				ay = min_y
				reveal_unit["orientation"] = "V" if max_y > min_y else "H"
		if ax >= 0 and ay >= 0:
			ship = NavalUnitMesh3D.new()
			ship.position = cell_to_local(ax, ay, 0.03)
			_units_container.add_child(ship)
			ship.build_from_unit(reveal_unit, commander_id, false, true)
	if ship != null:
		ship.play_sink_sequence()

func play_unit_drop_animation(unit_id: String, from_height: float = 0.92) -> void:
	var ship := get_unit_mesh(unit_id)
	if ship != null:
		ship.play_drop_animation(from_height)

static func _ice_hash(n: int) -> float:
	var x := ((n * 1664525 + 1013904223) & 0x7FFFFFFF)
	return float(x % 1000) / 1000.0

static func _create_faceted_ice_mesh(
	radius_bot: float,
	radius_top: float,
	height: float,
	sides: int,
	seed_id: int,
	top_offset: Vector2 = Vector2.ZERO
) -> ArrayMesh:
	# Flat-shaded irregular low-poly glacial prism/spire for crisp carved ice cliff facets
	var bot_pts: Array[Vector3] = []
	var top_pts: Array[Vector3] = []
	var bot_center := Vector3(0.0, 0.0, 0.0)
	var top_center := Vector3(top_offset.x, height, top_offset.y)

	for i in range(sides):
		var ang := TAU * float(i) / float(sides) + (_ice_hash(seed_id + i * 13) - 0.5) * 0.22
		var rb := radius_bot * (0.82 + _ice_hash(seed_id + i * 29 + 7) * 0.34)
		var rt := radius_top * (0.76 + _ice_hash(seed_id + i * 43 + 19) * 0.42)
		var h_var := height * (0.86 + _ice_hash(seed_id + i * 61 + 3) * 0.26)
		bot_pts.append(Vector3(cos(ang) * rb, 0.0, sin(ang) * rb))
		top_pts.append(Vector3(top_offset.x + cos(ang + 0.14) * rt, h_var, top_offset.y + sin(ang + 0.14) * rt))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add_tri := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		var n := (c - a).cross(b - a).normalized()
		if n.length_squared() < 0.001:
			n = Vector3.UP
		st.set_normal(n)
		st.add_vertex(a)
		st.set_normal(n)
		st.add_vertex(b)
		st.set_normal(n)
		st.add_vertex(c)

	for i in range(sides):
		var j := (i + 1) % sides
		var b0 := bot_pts[i]
		var b1 := bot_pts[j]
		var t0 := top_pts[i]
		var t1 := top_pts[j]
		# Side quad split into 2 crisp flat-shaded triangles
		add_tri.call(b0, b1, t1)
		add_tri.call(b0, t1, t0)
		# Sculpted uneven glacier roof triangle
		add_tri.call(t0, t1, top_center)
		# Bottom cap
		add_tri.call(b1, b0, bot_center)

	return st.commit()

func _sync_terrain(board: Dictionary) -> void:
	if _terrain_container == null:
		return
	var cells_grid: Array = board.get("cells", [])
	var ice_pts: Array = []
	var ice_set: Dictionary = {}
	var sig_parts: PackedStringArray = []
	for y in range(cells_grid.size()):
		for x in range(cells_grid[y].size()):
			var c: Dictionary = cells_grid[y][x]
			if String(c.get("terrain", GameConstants.TERRAIN_NONE)) == GameConstants.TERRAIN_ICEBERG:
				ice_pts.append({"x": x, "y": y})
				ice_set["%d,%d" % [x, y]] = true
				sig_parts.append("%d,%d" % [x, y])
	var sig := "|".join(sig_parts)
	if sig == _terrain_signature:
		return
	_terrain_signature = sig
	for child in _terrain_container.get_children():
		_terrain_container.remove_child(child)
		child.queue_free()

	for pt in ice_pts:
		var ix := int(pt["x"])
		var iy := int(pt["y"])
		var seed_id := ix * 73 + iy * 199 + 17
		var h_seed := _ice_hash(seed_id)
		var variant := (ix * 17 + iy * 31) % 4

		var has_r := ice_set.has("%d,%d" % [ix + 1, iy])
		var has_d := ice_set.has("%d,%d" % [ix, iy + 1])
		var has_rd := ice_set.has("%d,%d" % [ix + 1, iy + 1])

		var root := Node3D.new()
		root.position = cell_to_local(ix, iy, 0.0)

		# 1. Organic jagged submerged glacial shelf (stays cleanly inside outer cell borders)
		var sub_mi := MeshInstance3D.new()
		sub_mi.mesh = _create_faceted_ice_mesh(0.47, 0.43, 0.10, 8, seed_id + 3, Vector2((h_seed - 0.5) * 0.04, (0.5 - h_seed) * 0.04))
		sub_mi.position = Vector3(0.0, -0.02, 0.0)
		sub_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sub_mi.material_override = _ice_deep_mat
		root.add_child(sub_mi)

		# 2. Natural irregular faceted ice floe base (no boxy square edges)
		var deck_h := 0.15 + h_seed * 0.06
		var floe_mi := MeshInstance3D.new()
		floe_mi.mesh = _create_faceted_ice_mesh(0.44, 0.37, deck_h, 7, seed_id + 13, Vector2((0.5 - h_seed) * 0.05, (h_seed - 0.5) * 0.05))
		floe_mi.position = Vector3(0.0, 0.04, 0.0)
		floe_mi.material_override = _ice_base_mat
		root.add_child(floe_mi)

		# 3. Sculpted matte snow ledge perched organically on the floe
		var snow_mi := MeshInstance3D.new()
		snow_mi.mesh = _create_faceted_ice_mesh(0.36, 0.28, 0.075, 7, seed_id + 27, Vector2((h_seed - 0.5) * 0.06, (h_seed - 0.5) * 0.04))
		snow_mi.position = Vector3(0.0, 0.04 + deck_h * 0.78, 0.0)
		snow_mi.material_override = _ice_snow_mat
		root.add_child(snow_mi)

		# 4. Sculpted flat-shaded glacial peaks & crevasse detail per variant
		var body := Node3D.new()
		body.position = Vector3(0.0, 0.04 + deck_h * 0.68, 0.0)
		root.add_child(body)

		if variant == 0:
			# Twin jagged glacial spires + fractured snow shoulder
			var main_peak := MeshInstance3D.new()
			main_peak.mesh = _create_faceted_ice_mesh(0.34, 0.06, 0.56 + h_seed * 0.22, 6, seed_id, Vector2(0.08, -0.05))
			main_peak.position = Vector3(0.05, 0.0, -0.04)
			main_peak.material_override = _ice_peak_mat
			body.add_child(main_peak)

			var sub_peak := MeshInstance3D.new()
			sub_peak.mesh = _create_faceted_ice_mesh(0.24, 0.05, 0.34 + (1.0 - h_seed) * 0.16, 5, seed_id + 55, Vector2(-0.06, 0.05))
			sub_peak.position = Vector3(-0.16, 0.0, 0.14)
			sub_peak.material_override = _ice_snow_mat
			body.add_child(sub_peak)

			var crag := MeshInstance3D.new()
			crag.mesh = _create_faceted_ice_mesh(0.18, 0.08, 0.20, 5, seed_id + 91, Vector2(0.03, 0.02))
			crag.position = Vector3(0.18, 0.0, 0.16)
			crag.material_override = _ice_deep_mat
			body.add_child(crag)

		elif variant == 1:
			# Terraced tabular Antarctic glacier cliff with stepped matte snow plateau
			var cliff := MeshInstance3D.new()
			cliff.mesh = _create_faceted_ice_mesh(0.38, 0.28, 0.26 + h_seed * 0.10, 7, seed_id, Vector2(-0.02, 0.02))
			cliff.material_override = _ice_base_mat
			body.add_child(cliff)

			var plateau := MeshInstance3D.new()
			plateau.mesh = _create_faceted_ice_mesh(0.29, 0.21, 0.13, 7, seed_id + 33, Vector2(0.03, -0.02))
			plateau.position = Vector3(0.0, 0.22 + h_seed * 0.08, 0.0)
			plateau.material_override = _ice_snow_mat
			body.add_child(plateau)

			var ridge := MeshInstance3D.new()
			ridge.mesh = _create_faceted_ice_mesh(0.16, 0.05, 0.22, 5, seed_id + 77, Vector2(-0.04, -0.03))
			ridge.position = Vector3(-0.12, 0.30 + h_seed * 0.08, -0.08)
			ridge.material_override = _ice_peak_mat
			body.add_child(ridge)

		elif variant == 2:
			# Fractured crevasse ridge (3 angled carved ice slabs)
			var s1 := MeshInstance3D.new()
			s1.mesh = _create_faceted_ice_mesh(0.30, 0.10, 0.48 + h_seed * 0.18, 5, seed_id + 11, Vector2(0.06, 0.04))
			s1.position = Vector3(-0.05, 0.0, 0.02)
			s1.material_override = _ice_peak_mat
			body.add_child(s1)

			var s2 := MeshInstance3D.new()
			s2.mesh = _create_faceted_ice_mesh(0.24, 0.11, 0.30, 6, seed_id + 47, Vector2(-0.05, -0.04))
			s2.position = Vector3(0.16, 0.0, -0.12)
			s2.material_override = _ice_base_mat
			body.add_child(s2)

			var s3 := MeshInstance3D.new()
			s3.mesh = _create_faceted_ice_mesh(0.20, 0.07, 0.26, 5, seed_id + 83, Vector2(0.02, 0.05))
			s3.position = Vector3(-0.17, 0.0, -0.14)
			s3.material_override = _ice_snow_mat
			body.add_child(s3)

		else:
			# Broad glacier massif with matte snow crest + sharp side horn
			var massif := MeshInstance3D.new()
			massif.mesh = _create_faceted_ice_mesh(0.38, 0.20, 0.32 + h_seed * 0.12, 7, seed_id + 5, Vector2(0.02, 0.0))
			massif.material_override = _ice_base_mat
			body.add_child(massif)

			var crest := MeshInstance3D.new()
			crest.mesh = _create_faceted_ice_mesh(0.24, 0.09, 0.20, 6, seed_id + 29, Vector2(-0.04, 0.03))
			crest.position = Vector3(-0.04, 0.26 + h_seed * 0.10, 0.04)
			crest.material_override = _ice_snow_mat
			body.add_child(crest)

			var horn := MeshInstance3D.new()
			horn.mesh = _create_faceted_ice_mesh(0.18, 0.04, 0.42, 5, seed_id + 67, Vector2(0.08, -0.06))
			horn.position = Vector3(0.15, 0.04, -0.10)
			horn.material_override = _ice_peak_mat
			body.add_child(horn)

		# 5. Organic sculpted saddles bridging ONLY interior seams between adjacent ice cells (keeps outer shoreline natural!)
		if has_r:
			var sub_bx := MeshInstance3D.new()
			sub_bx.mesh = _create_faceted_ice_mesh(0.38, 0.34, 0.10, 6, seed_id + 201, Vector2.ZERO)
			sub_bx.position = Vector3(CELL_SIZE * 0.5, -0.01, 0.0)
			sub_bx.scale = Vector3(1.25, 1.0, 0.92)
			sub_bx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sub_bx.material_override = _ice_deep_mat
			root.add_child(sub_bx)

			var floe_bx := MeshInstance3D.new()
			floe_bx.mesh = _create_faceted_ice_mesh(0.36, 0.26, deck_h + 0.06, 6, seed_id + 211, Vector2(0.0, (h_seed - 0.5) * 0.08))
			floe_bx.position = Vector3(CELL_SIZE * 0.5, 0.04, 0.0)
			floe_bx.scale = Vector3(1.22, 1.0, 0.88)
			floe_bx.material_override = _ice_base_mat
			root.add_child(floe_bx)

			var ridge_x := MeshInstance3D.new()
			ridge_x.mesh = _create_faceted_ice_mesh(0.28, 0.10, 0.22 + h_seed * 0.10, 5, seed_id + 223, Vector2(0.0, (h_seed - 0.5) * 0.08))
			ridge_x.position = Vector3(CELL_SIZE * 0.5, 0.04 + deck_h * 0.72, 0.0)
			ridge_x.material_override = _ice_snow_mat if (ix + iy) % 2 == 0 else _ice_peak_mat
			root.add_child(ridge_x)

		if has_d:
			var sub_bz := MeshInstance3D.new()
			sub_bz.mesh = _create_faceted_ice_mesh(0.38, 0.34, 0.10, 6, seed_id + 307, Vector2.ZERO)
			sub_bz.position = Vector3(0.0, -0.01, CELL_SIZE * 0.5)
			sub_bz.scale = Vector3(0.92, 1.0, 1.25)
			sub_bz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sub_bz.material_override = _ice_deep_mat
			root.add_child(sub_bz)

			var floe_bz := MeshInstance3D.new()
			floe_bz.mesh = _create_faceted_ice_mesh(0.36, 0.26, deck_h + 0.06, 6, seed_id + 317, Vector2((h_seed - 0.5) * 0.08, 0.0))
			floe_bz.position = Vector3(0.0, 0.04, CELL_SIZE * 0.5)
			floe_bz.scale = Vector3(0.88, 1.0, 1.22)
			floe_bz.material_override = _ice_base_mat
			root.add_child(floe_bz)

			var ridge_z := MeshInstance3D.new()
			ridge_z.mesh = _create_faceted_ice_mesh(0.28, 0.10, 0.22 + (1.0 - h_seed) * 0.10, 5, seed_id + 331, Vector2((h_seed - 0.5) * 0.08, 0.0))
			ridge_z.position = Vector3(0.0, 0.04 + deck_h * 0.72, CELL_SIZE * 0.5)
			ridge_z.material_override = _ice_peak_mat if (ix + iy) % 2 == 0 else _ice_snow_mat
			root.add_child(ridge_z)

		# 6. If 2x2 cluster exists, crown the shared center corner with a tall glacial peak so it reads as 1 natural island
		if has_r and has_d and has_rd:
			var center_massif := MeshInstance3D.new()
			center_massif.mesh = _create_faceted_ice_mesh(0.48, 0.10, 0.66 + h_seed * 0.20, 7, seed_id + 409, Vector2(0.04, -0.04))
			center_massif.position = Vector3(CELL_SIZE * 0.5, 0.04 + deck_h * 0.65, CELL_SIZE * 0.5)
			center_massif.material_override = _ice_peak_mat
			root.add_child(center_massif)

		_terrain_container.add_child(root)

func sync_from_board(board: Dictionary, reveal_all_ships: bool = false, show_fog_cover: bool = false) -> void:
	if board.is_empty():
		return

	var bw := BoardEngine.get_grid_width(board)
	var bh := BoardEngine.get_grid_height(board)
	if bw != grid_width or bh != grid_height:
		configure_map(bw, bh, seamless_open_side, is_arctic_theme, col_label_offset)
	_sync_terrain(board)

	var commander_id := String(board.get("commanderId", "SPLITTER"))
	apply_commander_frame(commander_id)
	var sunk_cell_keys: Dictionary = {}
	var sunk_cmd_keys: Dictionary = {}
	var sunk_decoy_keys: Dictionary = {}
	var should_draw_ships := show_hidden_ships or reveal_all_ships
	var sig_parts: PackedStringArray = [commander_id, "1" if should_draw_ships else "0"]
	for unit in board.get("units", []):
		if not bool(unit.get("placed", false)):
			continue
		var is_sunk := bool(unit.get("isSunk", false))
		if is_sunk:
			if bool(unit.get("isDecoy", false)):
				for pt in unit.get("cells", []):
					sunk_decoy_keys["%d,%d" % [int(pt["x"]), int(pt["y"])]] = true
			else:
				var uid := String(unit.get("id", ""))
				var is_cmd_base := uid == "command_base" or uid.begins_with("command_base_split_")
				for pt in unit.get("cells", []):
					var ckey := "%d,%d" % [int(pt["x"]), int(pt["y"])]
					sunk_cell_keys[ckey] = true
					if is_cmd_base:
						sunk_cmd_keys[ckey] = true
			continue
		if should_draw_ships:
			sig_parts.append("%s:%d:%d:%s:%d:%s" % [
				String(unit.get("id", "")),
				int(unit.get("anchorX", -1)),
				int(unit.get("anchorY", -1)),
				String(unit.get("orientation", "H")),
				int(unit.get("size", 1)),
				"1" if bool(unit.get("isDecoy", false)) else "0"
			])

	var new_sig := "|".join(sig_parts)
	var needs_rebuild := (new_sig != _units_signature) or (not should_draw_ships and _units_container.get_child_count() > 0)
	if needs_rebuild:
		_units_signature = new_sig
		# Rebuild ships only when fleet layout/sunk state actually changed
		for child in _units_container.get_children():
			_units_container.remove_child(child)
			child.queue_free()

		if should_draw_ships:
			for unit in board.get("units", []):
				if not bool(unit.get("placed", false)) or bool(unit.get("isSunk", false)):
					continue
				var ax := int(unit.get("anchorX", -1))
				var ay := int(unit.get("anchorY", -1))
				if ax < 0 or ay < 0:
					var cells: Array = unit.get("cells", [])
					if cells.is_empty():
						continue
					ax = int(cells[0]["x"])
					ay = int(cells[0]["y"])

				var ship := NavalUnitMesh3D.new()
				ship.position = cell_to_local(ax, ay, 0.02)
				_units_container.add_child(ship)
				ship.build_from_unit(unit, commander_id, false, true)

	# Diff-update cell markers so unchanged cells aren't destroyed & recreated on every shot
	var desired_states: Dictionary = {}
	var cells_grid: Array = board.get("cells", [])
	for y in range(cells_grid.size()):
		for x in range(cells_grid[y].size()):
			var c: Dictionary = cells_grid[y][x]
			var ckey := "%d,%d" % [x, y]
			var state := ""
			if bool(c.get("isShot", false)):
				if bool(c.get("isHit", false)):
					if sunk_cmd_keys.has(ckey):
						state = "sunk_cmd"
					elif sunk_decoy_keys.has(ckey):
						state = "sunk_decoy"
					elif sunk_cell_keys.has(ckey):
						state = "sunk"
					else:
						state = "hit_s" if show_hidden_ships else "hit_w"
				else:
					state = "miss"
			elif not show_hidden_ships and not reveal_all_ships and bool(c.get("trapTriggered", false)):
				state = "trap_trig"
			elif bool(c.get("sonarDetected", false)):
				state = "sonar"
			elif not show_hidden_ships and not reveal_all_ships and bool(c.get("trapArmed", false)):
				state = "trap_armed"
			if state != "":
				desired_states[ckey] = {"state": state, "x": x, "y": y}

	var changed := false
	for existing_key in _cell_marker_cache.keys():
		var want: Dictionary = desired_states.get(existing_key, {})
		var entry: Dictionary = _cell_marker_cache[existing_key]
		if want.is_empty() or String(entry["state"]) != String(want["state"]):
			var node: Node3D = entry["node"]
			if is_instance_valid(node):
				_markers_container.remove_child(node)
				node.queue_free()
			_cell_marker_cache.erase(existing_key)
			changed = true

	for ckey in desired_states.keys():
		if _cell_marker_cache.has(ckey):
			continue
		var info: Dictionary = desired_states[ckey]
		var st := String(info["state"])
		var mx := int(info["x"])
		var my := int(info["y"])
		var spawned: Dictionary = {}
		if st == "sunk_cmd":
			spawned = _spawn_sunk_command_base_marker(mx, my)
		elif st == "sunk_decoy":
			spawned = _spawn_sunk_decoy_marker(mx, my)
		elif st == "sunk":
			spawned = _spawn_sunk_cell_marker(mx, my)
		elif st == "hit_s" or st == "hit_w":
			spawned = _spawn_hit_marker(mx, my)
		elif st == "miss":
			spawned = _spawn_miss_marker(mx, my)
		elif st == "trap_trig":
			spawned = _spawn_trap_triggered_marker(mx, my)
		elif st == "sonar":
			spawned = _spawn_sonar_marker(mx, my)
		elif st == "trap_armed":
			spawned = _spawn_trap_armed_marker(mx, my)
		if not spawned.is_empty():
			spawned["state"] = st
			_cell_marker_cache[ckey] = spawned
			changed = true

	if changed:
		_rebuild_animated_marker_lists()

	_markers_container.visible = not show_fog_cover
	_set_fog_visible(show_fog_cover)

func _rebuild_animated_marker_lists() -> void:
	_ember_nodes.clear()
	_radar_ring_nodes.clear()
	_sonar_nodes.clear()
	_sunk_smoke_nodes.clear()
	for entry in _cell_marker_cache.values():
		var e = entry.get("ember", null)
		if e != null and is_instance_valid(e):
			_ember_nodes.append(e)
		var r = entry.get("radar", null)
		if r != null and is_instance_valid(r):
			_radar_ring_nodes.append(r)
		var s = entry.get("sonar", null)
		if s != null and is_instance_valid(s):
			_sonar_nodes.append(s)
		var sm = entry.get("smoke", null)
		if sm != null and is_instance_valid(sm):
			_sunk_smoke_nodes.append(sm)

func _clear_all_markers() -> void:
	for child in _markers_container.get_children():
		_markers_container.remove_child(child)
		child.queue_free()
	_cell_marker_cache.clear()
	_ember_nodes.clear()
	_radar_ring_nodes.clear()
	_sonar_nodes.clear()
	_sunk_smoke_nodes.clear()

func _spawn_miss_marker(x: int, y: int) -> Dictionary:
	var root := Node3D.new()
	root.position = cell_to_local(x, y, 0.04)
	_markers_container.add_child(root)

	var ring := MeshInstance3D.new()
	ring.mesh = _miss_ring_mesh
	ring.material_override = _miss_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	var peg := MeshInstance3D.new()
	peg.mesh = _miss_peg_mesh
	peg.position = Vector3(0, 0.10, 0)
	peg.material_override = _miss_mat
	peg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(peg)
	return {"node": root}

func _spawn_hit_marker(x: int, y: int) -> Dictionary:
	# Style 1: Low-profile glowing crimson Radar Target Ring + pulsing Scorched Ember Core
	var y_off := 0.42 if show_hidden_ships else 0.06
	var root := Node3D.new()
	root.position = cell_to_local(x, y, y_off)
	_markers_container.add_child(root)

	# Rotating crimson radar target ring with 4 cardinal reticle ticks
	var ring_group := Node3D.new()
	root.add_child(ring_group)

	var ring := MeshInstance3D.new()
	ring.mesh = _hit_ring_mesh
	ring.material_override = _hit_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring_group.add_child(ring)

	for tick in [
		[_hit_tick_h_mesh, Vector3(0.39, 0.01, 0)],
		[_hit_tick_h_mesh, Vector3(-0.39, 0.01, 0)],
		[_hit_tick_v_mesh, Vector3(0, 0.01, 0.39)],
		[_hit_tick_v_mesh, Vector3(0, 0.01, -0.39)]
	]:
		var t_mi := MeshInstance3D.new()
		t_mi.mesh = tick[0]
		t_mi.position = tick[1]
		t_mi.material_override = _hit_mat
		t_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring_group.add_child(t_mi)

	# Dark charred scorch disc in center
	var char_disc := MeshInstance3D.new()
	char_disc.mesh = _char_disc_mesh
	char_disc.material_override = _char_mat
	char_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(char_disc)

	# Low pulsing glowing orange-red ember core
	var ember := MeshInstance3D.new()
	ember.mesh = _ember_mesh
	ember.position = Vector3(0, 0.04, 0)
	ember.scale = Vector3(1.0, 0.36, 1.0)
	ember.material_override = _ember_mat
	ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ember)
	return {"node": root, "radar": ring_group, "ember": ember}

func _spawn_sunk_cell_marker(x: int, y: int) -> Dictionary:
	# Low-profile scorched wreck tile at waterline (never occludes adjacent cells)
	var root := Node3D.new()
	root.position = cell_to_local(x, y, 0.04)
	_markers_container.add_child(root)

	var tile := MeshInstance3D.new()
	tile.mesh = _sunk_tile_mesh
	tile.material_override = _sunk_tile_mat
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tile)

	# Subtle X cross marking confirmed sunk cell
	for ang in [45.0, -45.0]:
		var bar := MeshInstance3D.new()
		bar.mesh = _sunk_bar_mesh
		bar.position = Vector3(0, 0.04, 0)
		bar.rotation_degrees = Vector3(0, ang, 0)
		bar.material_override = _hit_mat
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bar)
	var out := {"node": root}
	if (x + y) % 2 == 0:
		var smoke := MeshInstance3D.new()
		smoke.mesh = _sunk_smoke_mesh
		smoke.material_override = _sunk_smoke_mat
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smoke.position = Vector3(0, 0.14, 0)
		root.add_child(smoke)
		out["smoke"] = smoke
	return out

func _spawn_sunk_command_base_marker(x: int, y: int) -> Dictionary:
	# Distinctive golden-brass ring + diamond star crest for sunk Command Base cells (instead of X)
	var root := Node3D.new()
	root.position = cell_to_local(x, y, 0.04)
	_markers_container.add_child(root)

	var tile := MeshInstance3D.new()
	tile.mesh = _sunk_tile_mesh
	tile.material_override = _sunk_cmd_tile_mat
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tile)

	var ring := MeshInstance3D.new()
	ring.mesh = _sunk_cmd_ring_mesh
	ring.position = Vector3(0, 0.04, 0)
	ring.material_override = _sunk_cmd_gold_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	var diamond := MeshInstance3D.new()
	diamond.mesh = _sunk_cmd_diamond_mesh
	diamond.position = Vector3(0, 0.045, 0)
	diamond.rotation_degrees = Vector3(0, 45.0, 0)
	diamond.material_override = _sunk_cmd_gold_mat
	diamond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(diamond)
	var out := {"node": root}
	if (x + y) % 2 == 0:
		var smoke := MeshInstance3D.new()
		smoke.mesh = _sunk_smoke_mesh
		smoke.material_override = _sunk_smoke_mat
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smoke.position = Vector3(0, 0.14, 0)
		root.add_child(smoke)
		out["smoke"] = smoke
	return out

func _spawn_sunk_decoy_marker(x: int, y: int) -> Dictionary:
	# Distinctive spectral purple ghost tile + ring + diamond for destroyed Phantom decoy
	var root := Node3D.new()
	root.position = cell_to_local(x, y, 0.04)
	_markers_container.add_child(root)

	var tile := MeshInstance3D.new()
	tile.mesh = _sunk_tile_mesh
	tile.material_override = _sunk_decoy_tile_mat
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tile)

	var ring := MeshInstance3D.new()
	ring.mesh = _sunk_cmd_ring_mesh
	ring.position = Vector3(0, 0.04, 0)
	ring.material_override = _sunk_decoy_ring_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	var diamond := MeshInstance3D.new()
	diamond.mesh = _sunk_cmd_diamond_mesh
	diamond.position = Vector3(0, 0.048, 0)
	diamond.rotation_degrees = Vector3(0, 45.0, 0)
	diamond.scale = Vector3(0.76, 0.9, 0.76)
	diamond.material_override = _sunk_decoy_ring_mat
	diamond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(diamond)
	return {"node": root}

func clear_post_match_tactical_highlights() -> void:
	if _review_highlights_container == null:
		return
	for child in _review_highlights_container.get_children():
		_review_highlights_container.remove_child(child)
		child.queue_free()

func show_post_match_tactical_highlights(board: Dictionary) -> void:
	clear_post_match_tactical_highlights()
	if _review_highlights_container == null or board.is_empty():
		return

	# 1. Evacuator history: amber ghost tiles at oldCells + glowing connector line to newCells
	var evac = board.get("lastEvac", null)
	if evac is Dictionary and not evac.is_empty():
		var old_cells: Array = evac.get("oldCells", [])
		var new_cells: Array = evac.get("newCells", [])
		if not old_cells.is_empty():
			var ghost_tile_mat := StandardMaterial3D.new()
			ghost_tile_mat.albedo_color = Color(0.96, 0.62, 0.04, 0.28)
			ghost_tile_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ghost_tile_mat.emission_enabled = true
			ghost_tile_mat.emission = Color("#F59E0B")
			ghost_tile_mat.emission_energy_multiplier = 0.85
			ghost_tile_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

			var ring_mat := StandardMaterial3D.new()
			ring_mat.albedo_color = Color("#FCD34D")
			ring_mat.emission_enabled = true
			ring_mat.emission = Color("#F59E0B")
			ring_mat.emission_energy_multiplier = 1.45
			ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

			var old_center := Vector3.ZERO
			for pt in old_cells:
				var ox := int(pt["x"])
				var oy := int(pt["y"])
				var lp := cell_to_local(ox, oy, 0.075)
				old_center += lp
				var tile := MeshInstance3D.new()
				tile.mesh = _sunk_tile_mesh
				tile.material_override = ghost_tile_mat
				tile.position = lp
				tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_review_highlights_container.add_child(tile)

				var ring := MeshInstance3D.new()
				ring.mesh = _sunk_cmd_ring_mesh
				ring.material_override = ring_mat
				ring.position = lp + Vector3(0, 0.025, 0)
				ring.scale = Vector3(1.05, 0.8, 1.05)
				ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_review_highlights_container.add_child(ring)
			old_center /= float(old_cells.size())

			if not new_cells.is_empty():
				var new_center := Vector3.ZERO
				for pt in new_cells:
					new_center += cell_to_local(int(pt["x"]), int(pt["y"]), 0.075)
				new_center /= float(new_cells.size())
				var diff := new_center - old_center
				var dist := diff.length()
				if dist > 0.2:
					var seg_count := 10
					var arc_h := clampf(dist * 0.22, 0.45, 1.65)
					for s in range(seg_count):
						var t0 := float(s) / float(seg_count)
						var t1 := float(s + 1) / float(seg_count)
						var p0 := old_center.lerp(new_center, t0) + Vector3(0.0, sin(t0 * PI) * arc_h + 0.16, 0.0)
						var p1 := old_center.lerp(new_center, t1) + Vector3(0.0, sin(t1 * PI) * arc_h + 0.16, 0.0)
						var seg_len := p0.distance_to(p1)
						var bar := MeshInstance3D.new()
						var bm := BoxMesh.new()
						bm.size = Vector3(0.06, 0.04, seg_len * 0.92)
						bar.mesh = bm
						bar.material_override = ring_mat
						bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						_review_highlights_container.add_child(bar)
						bar.position = (p0 + p1) * 0.5
						bar.look_at(to_global(p1), Vector3.UP)

	# 2. Arctic Fog 4x4 wiped zone: icy-cyan perimeter border frame
	var fog_z = board.get("lastFogZone", null)
	if fog_z is Dictionary and not fog_z.is_empty():
		var fx := int(fog_z.get("x", 0))
		var fy := int(fog_z.get("y", 0))
		var fw := int(fog_z.get("width", 4))
		var fh := int(fog_z.get("height", 4))
		var p_tl := cell_to_local(fx, fy, 0.12)
		var p_br := cell_to_local(fx + fw - 1, fy + fh - 1, 0.12)
		var center := (p_tl + p_br) * 0.5
		var span_x := float(fw) * CELL_SIZE
		var span_z := float(fh) * CELL_SIZE
		var border_t := 0.095

		var fog_border_mat := StandardMaterial3D.new()
		fog_border_mat.albedo_color = Color(0.45, 0.85, 0.98, 0.92)
		fog_border_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fog_border_mat.emission_enabled = true
		fog_border_mat.emission = Color("#74C7EC")
		fog_border_mat.emission_energy_multiplier = 1.65
		fog_border_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var fog_fill_mat := StandardMaterial3D.new()
		fog_fill_mat.albedo_color = Color(0.45, 0.78, 0.93, 0.12)
		fog_fill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fog_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var fill_mi := MeshInstance3D.new()
		var fill_bm := BoxMesh.new()
		fill_bm.size = Vector3(span_x, 0.02, span_z)
		fill_mi.mesh = fill_bm
		fill_mi.position = Vector3(center.x, 0.09, center.z)
		fill_mi.material_override = fog_fill_mat
		fill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_review_highlights_container.add_child(fill_mi)

		for edge in [
			[Vector3(span_x + border_t, 0.05, border_t), Vector3(center.x, 0.12, center.z - span_z * 0.5)],
			[Vector3(span_x + border_t, 0.05, border_t), Vector3(center.x, 0.12, center.z + span_z * 0.5)],
			[Vector3(border_t, 0.05, span_z), Vector3(center.x - span_x * 0.5, 0.12, center.z)],
			[Vector3(border_t, 0.05, span_z), Vector3(center.x + span_x * 0.5, 0.12, center.z)]
		]:
			var emi := MeshInstance3D.new()
			var ebm := BoxMesh.new()
			ebm.size = edge[0]
			emi.mesh = ebm
			emi.position = edge[1]
			emi.material_override = fog_border_mat
			emi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_review_highlights_container.add_child(emi)

func _spawn_sonar_marker(x: int, y: int) -> Dictionary:
	# Glowing golden sonar target diamond hovering cleanly above a subtle gold lock ring
	var root := Node3D.new()
	root.position = cell_to_local(x, y, 0.0)
	_markers_container.add_child(root)

	var base_ring := MeshInstance3D.new()
	base_ring.mesh = _sonar_ring_mesh
	base_ring.position = Vector3(0, 0.06, 0)
	base_ring.material_override = _sonar_mat
	base_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(base_ring)

	var mi := MeshInstance3D.new()
	mi.mesh = _sonar_prism_mesh
	mi.rotation_degrees = Vector3(45, 45, 0)
	mi.position = Vector3(0, 0.42, 0)
	mi.material_override = _sonar_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return {"node": root, "sonar": mi}

func _spawn_trap_armed_marker(x: int, y: int) -> Dictionary:
	# Subtle golden sensor buoy ring showing where our 1x1 trap is armed on enemy waters
	var root := Node3D.new()
	root.position = cell_to_local(x, y, 0.0)
	_markers_container.add_child(root)

	var ring := MeshInstance3D.new()
	ring.mesh = _trap_armed_ring_mesh
	ring.position = Vector3(0, 0.05, 0)
	ring.material_override = _trap_armed_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	var core := MeshInstance3D.new()
	core.mesh = _trap_armed_core_mesh
	core.position = Vector3(0, 0.10, 0)
	core.material_override = _trap_armed_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core)
	return {"node": root}

func _spawn_trap_triggered_marker(x: int, y: int) -> Dictionary:
	# Bright crimson-gold alarm buoy when an enemy unit is detected on a trapped cell!
	var root := Node3D.new()
	root.position = cell_to_local(x, y, 0.0)
	_markers_container.add_child(root)

	var base_ring := MeshInstance3D.new()
	base_ring.mesh = _trap_trig_ring_mesh
	base_ring.position = Vector3(0, 0.07, 0)
	base_ring.material_override = _trap_triggered_mat
	base_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(base_ring)

	var buoy := MeshInstance3D.new()
	buoy.mesh = _trap_trig_buoy_mesh
	buoy.position = Vector3(0, 0.42, 0)
	buoy.material_override = _trap_triggered_mat
	buoy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(buoy)
	return {"node": root, "sonar": buoy}

func show_trap_planning(traps: Array) -> void:
	# Temporarily hide friendly ships & display placed 1x1 sensor traps on the 10x10 board
	_units_signature = ""
	for child in _units_container.get_children():
		_units_container.remove_child(child)
		child.queue_free()
	_clear_all_markers()
	for pt in traps:
		var tx := int(pt["x"])
		var ty := int(pt["y"])
		var spawned := _spawn_trap_triggered_marker(tx, ty)
		spawned["state"] = "trap_plan"
		_cell_marker_cache["%d,%d" % [tx, ty]] = spawned
	_rebuild_animated_marker_lists()
	_markers_container.visible = true
	_set_fog_visible(false)

func play_flare_zone_flash(cells: Array, enemy_detected: bool) -> void:
	# Illuminates the 3x3 flare zone uniformly (never reveals exact enemy cell!) then fades out
	var col := Color("#FF595E") if enemy_detected else Color("#00F5D4")
	var zone_root := Node3D.new()
	add_child(zone_root)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for pt in cells:
		var x := int(pt["x"])
		var y := int(pt["y"])
		if x < 0 or x >= grid_width or y < 0 or y >= grid_height:
			continue
		var tile := MeshInstance3D.new()
		tile.mesh = _flare_tile_mesh
		tile.position = cell_to_local(x, y, 0.12)
		tile.material_override = mat
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone_root.add_child(tile)

	var tw := create_tween()
	tw.tween_interval(2.5)
	tw.tween_method(func(a: float) -> void:
		mat.albedo_color.a = a * 0.42
		mat.emission_energy_multiplier = a * 1.6
	, 1.0, 0.0, 0.7)
	tw.tween_callback(func() -> void:
		if is_instance_valid(zone_root):
			zone_root.queue_free()
	)

func clear_hover() -> void:
	for child in _hover_container.get_children():
		_hover_container.remove_child(child)
		child.queue_free()
	_reticle_spin_node = null
	_reticle_pulse_node = null
	_ghost_unit.visible = false
	_lifted_active = false
	_lifted_cache_key = ""

func show_hover_cells(cells: Array, color: Color) -> void:
	clear_hover()
	_draw_hover_tiles(cells, color, false)

func show_target_reticle(center_x: int, center_y: int, mode: String, color: Color) -> void:
	clear_hover()
	if center_x < 0 or center_x >= grid_width or center_y < 0 or center_y >= grid_height:
		return

	var is_3x3 := mode == GameConstants.AMMO_CLUSTER or mode == "SONAR" or mode == "FLARE"
	var hover_cells: Array = []
	if is_3x3:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var nx := center_x + dx
				var ny := center_y + dy
				if nx >= 0 and nx < grid_width and ny >= 0 and ny < grid_height:
					hover_cells.append({"x": nx, "y": ny})
	else:
		hover_cells.append({"x": center_x, "y": center_y})

	_draw_hover_tiles(hover_cells, color, false)

	var ret_y := 0.43 if _fog_active else 0.11
	var ckey := color.to_html(false)
	var ret_mat: StandardMaterial3D
	if _hover_mat_cache.has("ret_" + ckey):
		ret_mat = _hover_mat_cache["ret_" + ckey]
	else:
		ret_mat = StandardMaterial3D.new()
		ret_mat.albedo_color = color.lightened(0.18)
		ret_mat.emission_enabled = true
		ret_mat.emission = color
		ret_mat.emission_energy_multiplier = 2.0
		ret_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hover_mat_cache["ret_" + ckey] = ret_mat

	var root := Node3D.new()
	root.position = cell_to_local(center_x, center_y, ret_y)
	_hover_container.add_child(root)

	# Breathing outer corner brackets sized to 1x1 or 3x3
	var pulse_grp := Node3D.new()
	root.add_child(pulse_grp)
	_reticle_pulse_node = pulse_grp

	var half_span := 1.46 if is_3x3 else 0.48
	var arm_off := 0.11
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var h_arm := MeshInstance3D.new()
			h_arm.mesh = _reticle_arm_h_mesh
			h_arm.material_override = ret_mat
			h_arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			h_arm.position = Vector3(sx * (half_span - arm_off), 0.02, sz * half_span)
			pulse_grp.add_child(h_arm)

			var v_arm := MeshInstance3D.new()
			v_arm.mesh = _reticle_arm_v_mesh
			v_arm.material_override = ret_mat
			v_arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			v_arm.position = Vector3(sx * half_span, 0.02, sz * (half_span - arm_off))
			pulse_grp.add_child(v_arm)

	# Rotating inner tactical lock ring tailored per ammo/skill
	var spin_grp := Node3D.new()
	root.add_child(spin_grp)
	_reticle_spin_node = spin_grp

	if mode == GameConstants.AMMO_STANDARD:
		var ring := MeshInstance3D.new()
		ring.mesh = _hit_ring_mesh
		ring.material_override = ret_mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.scale = Vector3(0.76, 0.76, 0.76)
		spin_grp.add_child(ring)
	elif mode == GameConstants.AMMO_CLUSTER:
		var inner_ring := MeshInstance3D.new()
		inner_ring.mesh = _hit_ring_mesh
		inner_ring.material_override = ret_mat
		inner_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inner_ring.scale = Vector3(1.15, 1.0, 1.15)
		spin_grp.add_child(inner_ring)
		for tick in [
			[_hit_tick_h_mesh, Vector3(0.55, 0.02, 0)],
			[_hit_tick_h_mesh, Vector3(-0.55, 0.02, 0)],
			[_hit_tick_v_mesh, Vector3(0, 0.02, 0.55)],
			[_hit_tick_v_mesh, Vector3(0, 0.02, -0.55)]
		]:
			var t_mi := MeshInstance3D.new()
			t_mi.mesh = tick[0]
			t_mi.position = tick[1]
			t_mi.material_override = ret_mat
			t_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spin_grp.add_child(t_mi)
	elif mode == GameConstants.AMMO_RICOCHET:
		# Dual concentric torpedo lock rings + cardinal fins
		for sc in [0.68, 1.08]:
			var r_mi := MeshInstance3D.new()
			r_mi.mesh = _sonar_ring_mesh
			r_mi.material_override = ret_mat
			r_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			r_mi.scale = Vector3(sc, 0.85, sc)
			spin_grp.add_child(r_mi)
		for tick in [
			[_hit_tick_h_mesh, Vector3(0.42, 0.02, 0)],
			[_hit_tick_h_mesh, Vector3(-0.42, 0.02, 0)],
			[_hit_tick_v_mesh, Vector3(0, 0.02, 0.42)],
			[_hit_tick_v_mesh, Vector3(0, 0.02, -0.42)]
		]:
			var t_mi := MeshInstance3D.new()
			t_mi.mesh = tick[0]
			t_mi.position = tick[1]
			t_mi.material_override = ret_mat
			t_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spin_grp.add_child(t_mi)
	else:
		# SONAR / FLARE 3x3 recon lock ring
		var scan_ring := MeshInstance3D.new()
		scan_ring.mesh = _sonar_ring_mesh
		scan_ring.material_override = ret_mat
		scan_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scan_ring.scale = Vector3(2.8, 0.8, 2.8)
		spin_grp.add_child(scan_ring)

func _draw_hover_tiles(cells: Array, color: Color, with_drop_guides: bool) -> void:
	var ckey := color.to_html(false)
	var pair: Array
	if _hover_mat_cache.has(ckey):
		pair = _hover_mat_cache[ckey]
	else:
		var new_mat := StandardMaterial3D.new()
		new_mat.albedo_color = Color(color.r, color.g, color.b, 0.40)
		new_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		new_mat.emission_enabled = true
		new_mat.emission = color
		new_mat.emission_energy_multiplier = 1.1
		new_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var new_guide_mat := StandardMaterial3D.new()
		new_guide_mat.albedo_color = Color(color.r, color.g, color.b, 0.48)
		new_guide_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		new_guide_mat.emission_enabled = true
		new_guide_mat.emission = color
		new_guide_mat.emission_energy_multiplier = 1.2
		new_guide_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		pair = [new_mat, new_guide_mat]
		_hover_mat_cache[ckey] = pair

	var mat: StandardMaterial3D = pair[0]
	var guide_mat: StandardMaterial3D = pair[1]

	var hover_y := 0.39 if _fog_active else 0.06
	for pt in cells:
		var x := int(pt["x"])
		var y := int(pt["y"])
		if x < 0 or x >= grid_width or y < 0 or y >= grid_height:
			continue
		var tile := MeshInstance3D.new()
		tile.mesh = _hover_tile_mesh
		tile.material_override = mat
		tile.position = cell_to_local(x, y, hover_y)
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hover_container.add_child(tile)

		if with_drop_guides:
			# Soft shadow footprint + thin vertical drop alignment beam connecting lifted ship to water cell
			var sh := MeshInstance3D.new()
			sh.mesh = _hover_shadow_mesh
			sh.material_override = _hover_shadow_mat
			sh.position = cell_to_local(x, y, 0.085)
			sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_hover_container.add_child(sh)

			var beam := MeshInstance3D.new()
			beam.mesh = _hover_beam_mesh
			beam.material_override = guide_mat
			beam.position = cell_to_local(x, y, 0.50)
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_hover_container.add_child(beam)

func show_ghost_unit(
	unit: Dictionary,
	commander_id: String,
	anchor_x: int,
	anchor_y: int,
	orientation: String,
	is_valid: bool,
	animate_lift: bool = false
) -> void:
	for child in _hover_container.get_children():
		child.queue_free()

	var preview_cells := BoardEngine.get_unit_cells(unit, anchor_x, anchor_y, orientation)
	_draw_hover_tiles(preview_cells, Color("#00F5D4") if is_valid else Color("#FF3B5C"), true)

	# Show REAL full-detail 3D ship model lifted high in mid-air (turns red ghost if invalid spot)
	var use_ghost_shader := not is_valid
	var cache_key := "%s|%s|%s|%s" % [String(unit.get("id", "")), commander_id, orientation, str(use_ghost_shader)]
	if cache_key != _lifted_cache_key or not _ghost_unit.visible:
		var preview_unit := unit.duplicate(true)
		preview_unit["orientation"] = orientation
		preview_unit["isSunk"] = false
		_ghost_unit.build_from_unit(preview_unit, commander_id, use_ghost_shader, is_valid)
		_lifted_cache_key = cache_key

	var target_pos := cell_to_local(anchor_x, anchor_y, 0.96)
	if not _ghost_unit.visible or animate_lift:
		# Lift up cleanly from water surface into mid-air
		_ghost_unit.position = cell_to_local(anchor_x, anchor_y, 0.12 if animate_lift else 0.96)
	_lifted_target_pos = target_pos
	_ghost_unit.visible = true
	_lifted_active = true
