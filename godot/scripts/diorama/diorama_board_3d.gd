class_name DioramaBoard3D
extends Node3D

const CELL_SIZE := 1.0
const BOARD_SPAN := 10.0

var is_enemy_board: bool = false
var show_hidden_ships: bool = true

var _water_mesh: MeshInstance3D
var _units_container: Node3D
var _markers_container: Node3D
var _hover_container: Node3D
var _ghost_unit: NavalUnitMesh3D
var _fog_root: Node3D
var _fog_materials: Array[ShaderMaterial] = []
var _fog_light: OmniLight3D
var _fog_active: bool = false
var _fog_tween: Tween = null
var _title_label: Label3D
var _ember_nodes: Array[Node3D] = []
var _radar_ring_nodes: Array[Node3D] = []
var _sonar_nodes: Array[Node3D] = []
var _pulse_time: float = 0.0

var _miss_mat: StandardMaterial3D
var _hit_mat: StandardMaterial3D
var _ember_mat: StandardMaterial3D
var _char_mat: StandardMaterial3D
var _sonar_mat: StandardMaterial3D

func _ready() -> void:
	_init_shared_materials()
	_build_table_basin()

	_units_container = Node3D.new()
	_units_container.name = "Units"
	add_child(_units_container)

	_markers_container = Node3D.new()
	_markers_container.name = "Markers"
	add_child(_markers_container)

	_hover_container = Node3D.new()
	_hover_container.name = "Hover"
	add_child(_hover_container)

	_ghost_unit = NavalUnitMesh3D.new()
	_ghost_unit.visible = false
	add_child(_ghost_unit)

	_build_fog_overlay()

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

func configure(enemy_mode: bool, title_text: String, show_ships: bool = true) -> void:
	is_enemy_board = enemy_mode
	show_hidden_ships = show_ships
	if _water_mesh != null and _water_mesh.material_override is ShaderMaterial:
		var sm: ShaderMaterial = _water_mesh.material_override
		sm.set_shader_parameter("is_enemy_tint", 1.0 if enemy_mode else 0.0)
	if _title_label != null:
		_title_label.text = title_text
		_title_label.modulate = Color("#FF7B6B") if enemy_mode else Color("#00F5D4")

func _build_table_basin() -> void:
	var wood_mat := StandardMaterial3D.new()
	var wood_tex := ThemeHelper.load_texture_safe("res://assets/textures/tex_walnut_wood.jpg")
	if wood_tex != null:
		wood_mat.albedo_texture = wood_tex
		wood_mat.albedo_color = Color("#C9B29B")
		wood_mat.uv1_triplanar = true
		wood_mat.uv1_scale = Vector3(0.24, 0.24, 0.24)
	else:
		wood_mat.albedo_color = Color("#241914")
	wood_mat.roughness = 0.46
	wood_mat.metallic = 0.06

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color("#C89B52")
	brass_mat.metallic = 0.82
	brass_mat.roughness = 0.28

	# Sunken basin floor under water
	var floor_mi := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(10.2, 0.2, 10.2)
	floor_mi.mesh = floor_box
	floor_mi.position = Vector3(0, -0.35, 0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#061320")
	floor_mi.material_override = floor_mat
	add_child(floor_mi)

	# Stylized ocean plane (subdivided for smooth wave vertices)
	_water_mesh = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(BOARD_SPAN, BOARD_SPAN)
	plane.subdivide_width = 32
	plane.subdivide_depth = 32
	_water_mesh.mesh = plane
	var water_shader: Shader = load("res://shaders/ocean_diorama.gdshader")
	var sm := ShaderMaterial.new()
	sm.shader = water_shader
	sm.set_shader_parameter("is_enemy_tint", 1.0 if is_enemy_board else 0.0)
	_water_mesh.material_override = sm
	_water_mesh.position = Vector3(0, 0.0, 0)
	add_child(_water_mesh)

	# Raised wooden war-table frame rails around the 10x10 basin
	var rail_h := 0.42
	var rail_w := 0.58
	var span_outer := BOARD_SPAN + rail_w * 2.0
	var rails := [
		[Vector3(span_outer, rail_h, rail_w), Vector3(0, 0.05, -BOARD_SPAN * 0.5 - rail_w * 0.5)],
		[Vector3(span_outer, rail_h, rail_w), Vector3(0, 0.05, BOARD_SPAN * 0.5 + rail_w * 0.5)],
		[Vector3(rail_w, rail_h, BOARD_SPAN), Vector3(-BOARD_SPAN * 0.5 - rail_w * 0.5, 0.05, 0)],
		[Vector3(rail_w, rail_h, BOARD_SPAN), Vector3(BOARD_SPAN * 0.5 + rail_w * 0.5, 0.05, 0)]
	]
	for r in rails:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = r[0]
		mi.mesh = b
		mi.position = r[1]
		mi.material_override = wood_mat
		add_child(mi)

	# Inner brass trim strips
	var trim_h := 0.06
	var trim_w := 0.08
	var trims := [
		[Vector3(BOARD_SPAN + 0.16, trim_h, trim_w), Vector3(0, 0.27, -BOARD_SPAN * 0.5 - 0.04)],
		[Vector3(BOARD_SPAN + 0.16, trim_h, trim_w), Vector3(0, 0.27, BOARD_SPAN * 0.5 + 0.04)],
		[Vector3(trim_w, trim_h, BOARD_SPAN), Vector3(-BOARD_SPAN * 0.5 - 0.04, 0.27, 0)],
		[Vector3(trim_w, trim_h, BOARD_SPAN), Vector3(BOARD_SPAN * 0.5 + 0.04, 0.27, 0)]
	]
	for t in trims:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = t[0]
		mi.mesh = b
		mi.position = t[1]
		mi.material_override = brass_mat
		add_child(mi)

	# Coordinate Labels A-J (top & bottom rim) and 1-10 (left rim)
	for i in range(GameConstants.GRID_SIZE):
		var col_lbl := Label3D.new()
		col_lbl.text = GameConstants.COL_LABELS[i]
		col_lbl.pixel_size = 0.0085
		col_lbl.font_size = 38
		col_lbl.modulate = Color("#E7C686")
		col_lbl.outline_size = 4
		col_lbl.rotation_degrees = Vector3(-90, 0, 0)
		col_lbl.position = Vector3((float(i) - 4.5) * CELL_SIZE, 0.28, -BOARD_SPAN * 0.5 - 0.30)
		add_child(col_lbl)

		var row_lbl := Label3D.new()
		row_lbl.text = GameConstants.ROW_LABELS[i]
		row_lbl.pixel_size = 0.0085
		row_lbl.font_size = 36
		row_lbl.modulate = Color("#E7C686")
		row_lbl.outline_size = 4
		row_lbl.rotation_degrees = Vector3(-90, 0, 0)
		row_lbl.position = Vector3(-BOARD_SPAN * 0.5 - 0.31, 0.28, (float(i) - 4.5) * CELL_SIZE)
		add_child(row_lbl)

	# Board Title plaque along front rim
	_title_label = Label3D.new()
	_title_label.text = "HẠM ĐỘI TA"
	_title_label.pixel_size = 0.009
	_title_label.font_size = 42
	_title_label.modulate = Color("#00F5D4")
	_title_label.outline_size = 6
	_title_label.rotation_degrees = Vector3(-90, 0, 0)
	_title_label.position = Vector3(0, 0.29, BOARD_SPAN * 0.5 + 0.30)
	add_child(_title_label)

func _build_fog_overlay() -> void:
	_fog_root = Node3D.new()
	_fog_root.name = "ArcticFog"
	_fog_root.visible = false
	add_child(_fog_root)
	_fog_materials.clear()

	var fog_shader: Shader = load("res://shaders/fog_cloud.gdshader")
	# Oversized planes (~12.4) so inner 10x10 is 100% opaque while outer rim spills & thins over the frame
	var layer_cfgs := [
		{"y": 0.64, "size": BOARD_SPAN + 2.2, "scale": 3.0, "seed": 1.0, "dir": Vector2(0.04, -0.025), "base_op": 1.0, "alpha": 1.0},
		{"y": 0.96, "size": BOARD_SPAN + 2.6, "scale": 3.9, "seed": 2.7, "dir": Vector2(-0.035, 0.04), "base_op": 0.0, "alpha": 0.78},
		{"y": 1.28, "size": BOARD_SPAN + 2.8, "scale": 5.0, "seed": 4.3, "dir": Vector2(0.025, 0.03), "base_op": 0.0, "alpha": 0.56}
	]
	for cfg in layer_cfgs:
		var mi := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(float(cfg["size"]), float(cfg["size"]))
		plane.subdivide_width = 16
		plane.subdivide_depth = 16
		mi.mesh = plane
		var sm := ShaderMaterial.new()
		sm.shader = fog_shader
		sm.set_shader_parameter("density", 0.0)
		sm.set_shader_parameter("base_opacity", float(cfg["base_op"]))
		sm.set_shader_parameter("max_alpha", float(cfg["alpha"]))
		sm.set_shader_parameter("noise_scale", float(cfg["scale"]))
		sm.set_shader_parameter("layer_seed", float(cfg["seed"]))
		sm.set_shader_parameter("scroll_dir", cfg["dir"])
		mi.material_override = sm
		mi.position = Vector3(0, float(cfg["y"]), 0)
		_fog_root.add_child(mi)
		_fog_materials.append(sm)

	# Subtle cold frost-blue glow illuminating the inner brass rim
	_fog_light = OmniLight3D.new()
	_fog_light.light_color = Color("#7AD7F0")
	_fog_light.light_energy = 0.0
	_fog_light.omni_range = 8.5
	_fog_light.position = Vector3(0, 1.4, 0)
	_fog_root.add_child(_fog_light)

func _set_fog_visible(active: bool) -> void:
	if _fog_active == active and (_fog_root.visible == active or _fog_tween != null):
		return
	_fog_active = active
	if _fog_tween != null and _fog_tween.is_valid():
		_fog_tween.kill()

	if active:
		_fog_root.visible = true
		_fog_root.scale = Vector3(0.92, 0.65, 0.92)
		_fog_tween = create_tween()
		_fog_tween.set_parallel(true)
		_fog_tween.tween_property(_fog_root, "scale", Vector3.ONE, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_fog_tween.tween_property(_fog_light, "light_energy", 0.75, 0.65)
		_fog_tween.tween_method(func(v: float) -> void:
			for sm in _fog_materials:
				sm.set_shader_parameter("density", v)
		, 0.0, 1.0, 0.65)
	else:
		_fog_tween = create_tween()
		_fog_tween.set_parallel(true)
		_fog_tween.tween_property(_fog_light, "light_energy", 0.0, 0.55)
		_fog_tween.tween_method(func(v: float) -> void:
			for sm in _fog_materials:
				sm.set_shader_parameter("density", v)
		, 1.0, 0.0, 0.55)
		_fog_tween.chain().tween_callback(func() -> void:
			if not _fog_active:
				_fog_root.visible = false
		)

func cell_to_local(x: int, y: int, height: float = 0.0) -> Vector3:
	return Vector3((float(x) - 4.5) * CELL_SIZE, height, (float(y) - 4.5) * CELL_SIZE)

func cell_to_world(x: int, y: int, height: float = 0.0) -> Vector3:
	return to_global(cell_to_local(x, y, height))

func world_to_cell(world_pos: Vector3) -> Vector2i:
	var local := to_local(world_pos)
	var gx := int(floor(local.x / CELL_SIZE + 5.0))
	var gy := int(floor(local.z / CELL_SIZE + 5.0))
	if gx < 0 or gx >= GameConstants.GRID_SIZE or gy < 0 or gy >= GameConstants.GRID_SIZE:
		return Vector2i(-1, -1)
	return Vector2i(gx, gy)

func get_unit_mesh(unit_id: String) -> NavalUnitMesh3D:
	if _units_container == null:
		return null
	for child in _units_container.get_children():
		if child is NavalUnitMesh3D and child.unit_id == unit_id:
			return child
	return null

func play_unit_hit_recoil(unit_id: String) -> void:
	var ship := get_unit_mesh(unit_id)
	if ship != null:
		ship.play_hit_recoil()

func play_unit_sink_animation(unit_id: String) -> void:
	var ship := get_unit_mesh(unit_id)
	if ship != null:
		ship.play_sink_sequence()

func sync_from_board(board: Dictionary, reveal_all_ships: bool = false, show_fog_cover: bool = false) -> void:
	if board.is_empty():
		return

	# Rebuild ships
	for child in _units_container.get_children():
		child.queue_free()

	var commander_id := String(board.get("commanderId", "SPLITTER"))
	var sunk_cell_keys: Dictionary = {}
	for unit in board.get("units", []):
		if not bool(unit.get("placed", false)):
			continue
		var is_sunk := bool(unit.get("isSunk", false))
		if is_sunk:
			# Hide sunken 3D ship model completely so it never occludes nearby cells
			if not bool(unit.get("isDecoy", false)):
				for pt in unit.get("cells", []):
					sunk_cell_keys["%d,%d" % [int(pt["x"]), int(pt["y"])]] = true
			continue
		var should_draw := show_hidden_ships or reveal_all_ships
		if not should_draw:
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

	# Rebuild cell markers (miss pegs, radar+ember hits, flat sunk-wreck tiles, sonar pings)
	for child in _markers_container.get_children():
		child.queue_free()
	_ember_nodes.clear()
	_radar_ring_nodes.clear()
	_sonar_nodes.clear()

	var cells_grid: Array = board.get("cells", [])
	for y in range(cells_grid.size()):
		for x in range(cells_grid[y].size()):
			var c: Dictionary = cells_grid[y][x]
			if bool(c.get("isShot", false)):
				if bool(c.get("isHit", false)):
					if sunk_cell_keys.has("%d,%d" % [x, y]):
						_spawn_sunk_cell_marker(x, y)
					else:
						_spawn_hit_marker(x, y)
				else:
					_spawn_miss_marker(x, y)
			elif bool(c.get("sonarDetected", false)):
				_spawn_sonar_marker(x, y)

	_markers_container.visible = not show_fog_cover
	_set_fog_visible(show_fog_cover)

func _spawn_miss_marker(x: int, y: int) -> void:
	var root := Node3D.new()
	root.position = cell_to_local(x, y, 0.04)
	_markers_container.add_child(root)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.22
	torus.outer_radius = 0.30
	ring.mesh = torus
	ring.material_override = _miss_mat
	root.add_child(ring)

	var peg := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.09
	cyl.bottom_radius = 0.13
	cyl.height = 0.22
	peg.mesh = cyl
	peg.position = Vector3(0, 0.10, 0)
	peg.material_override = _miss_mat
	root.add_child(peg)

func _spawn_hit_marker(x: int, y: int) -> void:
	# Style 1: Low-profile glowing crimson Radar Target Ring + pulsing Scorched Ember Core
	var y_off := 0.42 if show_hidden_ships else 0.06
	var root := Node3D.new()
	root.position = cell_to_local(x, y, y_off)
	_markers_container.add_child(root)

	# Rotating crimson radar target ring with 4 cardinal reticle ticks
	var ring_group := Node3D.new()
	root.add_child(ring_group)
	_radar_ring_nodes.append(ring_group)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.34
	torus.outer_radius = 0.39
	ring.mesh = torus
	ring.material_override = _hit_mat
	ring_group.add_child(ring)

	for tick in [
		[Vector3(0.14, 0.03, 0.045), Vector3(0.39, 0.01, 0)],
		[Vector3(0.14, 0.03, 0.045), Vector3(-0.39, 0.01, 0)],
		[Vector3(0.045, 0.03, 0.14), Vector3(0, 0.01, 0.39)],
		[Vector3(0.045, 0.03, 0.14), Vector3(0, 0.01, -0.39)]
	]:
		var t_mi := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = tick[0]
		t_mi.mesh = tb
		t_mi.position = tick[1]
		t_mi.material_override = _hit_mat
		ring_group.add_child(t_mi)

	# Dark charred scorch disc in center
	var char_disc := MeshInstance3D.new()
	var disc_cyl := CylinderMesh.new()
	disc_cyl.top_radius = 0.24
	disc_cyl.bottom_radius = 0.26
	disc_cyl.height = 0.03
	char_disc.mesh = disc_cyl
	char_disc.material_override = _char_mat
	root.add_child(char_disc)

	# Low pulsing glowing orange-red ember core
	var ember := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.16
	sph.height = 0.32
	ember.mesh = sph
	ember.position = Vector3(0, 0.04, 0)
	ember.scale = Vector3(1.0, 0.36, 1.0)
	ember.material_override = _ember_mat
	root.add_child(ember)
	_ember_nodes.append(ember)

func _spawn_sunk_cell_marker(x: int, y: int) -> void:
	# Low-profile scorched wreck tile at waterline (never occludes adjacent cells)
	var root := Node3D.new()
	root.position = cell_to_local(x, y, 0.04)
	_markers_container.add_child(root)

	var tile := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.84, 0.05, 0.84)
	tile.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#4A1822")
	mat.roughness = 0.82
	mat.emission_enabled = true
	mat.emission = Color("#8F1D2C")
	mat.emission_energy_multiplier = 0.35
	tile.material_override = mat
	root.add_child(tile)

	# Subtle X cross marking confirmed sunk cell
	for ang in [45.0, -45.0]:
		var bar := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.62, 0.03, 0.09)
		bar.mesh = b
		bar.position = Vector3(0, 0.04, 0)
		bar.rotation_degrees = Vector3(0, ang, 0)
		bar.material_override = _hit_mat
		root.add_child(bar)

func _spawn_sonar_marker(x: int, y: int) -> void:
	var mi := MeshInstance3D.new()
	var prism := BoxMesh.new()
	prism.size = Vector3(0.32, 0.32, 0.32)
	mi.mesh = prism
	mi.rotation_degrees = Vector3(45, 45, 0)
	mi.position = cell_to_local(x, y, 0.42)
	mi.material_override = _sonar_mat
	_markers_container.add_child(mi)
	_sonar_nodes.append(mi)

func clear_hover() -> void:
	for child in _hover_container.get_children():
		child.queue_free()
	_ghost_unit.visible = false

func show_hover_cells(cells: Array, color: Color) -> void:
	clear_hover()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.15
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var hover_y := 1.42 if _fog_active else 0.08
	for pt in cells:
		var x := int(pt["x"])
		var y := int(pt["y"])
		if not BoardEngine.is_in_bounds(x, y):
			continue
		var tile := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.92, 0.05, 0.92)
		tile.mesh = box
		tile.material_override = mat
		tile.position = cell_to_local(x, y, hover_y)
		_hover_container.add_child(tile)

func show_ghost_unit(unit: Dictionary, commander_id: String, anchor_x: int, anchor_y: int, orientation: String, is_valid: bool) -> void:
	clear_hover()
	var preview_cells := BoardEngine.get_unit_cells(unit, anchor_x, anchor_y, orientation)
	show_hover_cells(preview_cells, Color("#00F5D4") if is_valid else Color("#FF3B5C"))

	var preview_unit := unit.duplicate(true)
	preview_unit["orientation"] = orientation
	preview_unit["isSunk"] = false
	_ghost_unit.visible = true
	_ghost_unit.position = cell_to_local(anchor_x, anchor_y, 0.05)
	_ghost_unit.build_from_unit(preview_unit, commander_id, true, is_valid)
