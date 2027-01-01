extends Node

class MapPreviewControl extends Control:
	var map_id: String = GameConstants.DEFAULT_MAP_ID
	var preview_seed: int = 101

	func _draw() -> void:
		var mcfg := GameConstants.get_map(map_id)
		var gw := int(mcfg.get("gridWidth", 10))
		var gh := int(mcfg.get("gridHeight", 10))
		var seamless := bool(mcfg.get("seamless", false))
		var is_arctic := String(mcfg.get("theme", "OCEAN")) == "ARCTIC"
		var ice_count := int(mcfg.get("icebergCells", 0))

		var rect := Rect2(Vector2.ZERO, size)
		var bg_col := Color("#071826") if is_arctic else Color("#071524")
		draw_rect(rect, bg_col, true)

		var pad := 16.0
		var gap := 0.0 if seamless else 18.0
		var total_cols := gw * 2
		var avail_w := size.x - pad * 2.0 - gap
		var avail_h := size.y - pad * 2.0
		var cell_sz := minf(avail_w / float(total_cols), avail_h / float(gh))
		var total_draw_w := cell_sz * float(total_cols) + gap
		var total_draw_h := cell_sz * float(gh)
		var ox := (size.x - total_draw_w) * 0.5
		var oy := (size.y - total_draw_h) * 0.5

		var water_col := Color(0.11, 0.30, 0.44, 0.95) if is_arctic else Color(0.06, 0.21, 0.35, 0.95)
		var grid_line := Color(0.55, 0.85, 0.98, 0.26) if is_arctic else Color(0.22, 0.65, 0.86, 0.22)
		var ice_col := Color("#DDF4FF")
		var ice_shade := Color("#7DD3FC")

		for side in range(2):
			var sx := ox + float(side) * (float(gw) * cell_sz + gap)
			var board_rect := Rect2(sx, oy, float(gw) * cell_sz, total_draw_h)
			draw_rect(board_rect, water_col, true)

			var ice_set: Dictionary = {}
			if ice_count > 0:
				var coords := BoardEngine.generate_iceberg_coords(gw, gh, ice_count, preview_seed, side)
				for pt in coords:
					ice_set["%d,%d" % [int(pt["x"]), int(pt["y"])]] = true

			for y in range(gh):
				for x in range(gw):
					var cx := sx + float(x) * cell_sz
					var cy := oy + float(y) * cell_sz
					var crect := Rect2(cx, cy, cell_sz, cell_sz)
					if ice_set.has("%d,%d" % [x, y]):
						var inset := maxf(1.2, cell_sz * 0.12)
						draw_rect(crect.grow(-inset), ice_shade, true)
						draw_rect(Rect2(cx + inset, cy + inset, cell_sz - inset * 2.0, (cell_sz - inset * 2.0) * 0.62), ice_col, true)
					draw_rect(crect, grid_line, false, 1.0)

			var border_col := Color("#7DD3FC") if is_arctic else Color("#38BDF8")
			if not seamless:
				draw_rect(board_rect, border_col, false, 2.0)

		if seamless:
			var full_rect := Rect2(ox, oy, total_draw_w, total_draw_h)
			draw_rect(full_rect, Color("#93C5FD"), false, 2.2)
			var mid_x := ox + float(gw) * cell_sz
			draw_line(Vector2(mid_x, oy), Vector2(mid_x, oy + total_draw_h), Color(0.95, 0.72, 0.25, 0.90), 2.5)

var _selected_idx: int = 0
var _target_quick_idx: int = 0
var _preview_seed: int = 0
var _is_online_guest: bool = false
var _is_quick_match_reveal: bool = false
var _reveal_done: bool = false
var _transitioned: bool = false
var _slide_tween: Tween = null
var _drag_start_x: float = -1.0

var _stage_area: Control
var _card_nodes: Array[PanelContainer] = []
var _card_borders: Array[StyleBoxFlat] = []
var _prev_btn: Button
var _next_btn: Button
var _dot_btns: Array[Button] = []
var _confirm_btn: Button
var _status_lbl: Label

func _ready() -> void:
	var init_id := GameState.selected_map_id if GameConstants.MAPS.has(GameState.selected_map_id) else GameConstants.DEFAULT_MAP_ID
	_target_quick_idx = maxi(0, GameConstants.MAP_ORDER.find(init_id))
	_selected_idx = _target_quick_idx
	_preview_seed = GameState.map_seed if GameState.map_seed > 0 else (randi() & 0x7FFFFFFF)
	_is_quick_match_reveal = GameState.game_mode == GameConstants.MODE_ONLINE_PVP and GameState.online_is_quick_match
	_is_online_guest = _is_quick_match_reveal or (GameState.game_mode == GameConstants.MODE_ONLINE_PVP and not GameState.online_is_host)
	_build_ui()
	_layout_cards(true)
	call_deferred("_layout_cards", true)
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		NetworkManager.message_received.connect(_on_net_message)
		NetworkManager.disconnected.connect(_on_net_disconnected)
	if _is_quick_match_reveal:
		_run_quick_match_map_reveal()

func _exit_tree() -> void:
	if NetworkManager.message_received.is_connected(_on_net_message):
		NetworkManager.message_received.disconnect(_on_net_message)
	if NetworkManager.disconnected.is_connected(_on_net_disconnected):
		NetworkManager.disconnected.disconnect(_on_net_disconnected)

func _unhandled_input(event: InputEvent) -> void:
	if _is_online_guest:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_LEFT or event.keycode == KEY_A:
			_switch_map(-1)
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			_switch_map(1)
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_on_confirm_pressed()

func _on_net_message(msg_type: String, payload: Dictionary) -> void:
	if msg_type == "MAP_SELECTED":
		var mid := String(payload.get("mapId", GameConstants.DEFAULT_MAP_ID))
		var mseed := int(payload.get("mapSeed", randi() & 0x7FFFFFFF))
		GameState.set_selected_map(mid, mseed)
		GameState.go_to_scene(GameConstants.SCENE_COMMANDER)
	elif msg_type == "OPPONENT_LEFT" and _status_lbl != null:
		_status_lbl.text = "⚠ " + String(payload.get("message", Loc.pick("Đối phương đã rời khỏi phòng!", "Opponent left the room!")))
		_status_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)

func _on_net_disconnected() -> void:
	if _status_lbl != null:
		_status_lbl.text = Loc.pick("⚠ Mất kết nối tới máy chủ! Hãy quay lại Menu.", "⚠ Disconnected from server! Please return to Menu.")
		_status_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CRIMSON)

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = ThemeHelper.COL_BG_DARK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var war_room_tex := ThemeHelper.load_texture_safe(ThemeHelper.WAR_ROOM_BG_PATH)
	if war_room_tex != null:
		var bg_tex := TextureRect.new()
		bg_tex.texture = war_room_tex
		bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg_tex)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 14)
	margin.add_child(root_v)

	# Header
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	root_v.add_child(top_bar)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 3)
	top_bar.add_child(title_v)

	var header_lbl := ThemeHelper.make_title_label(
		Loc.pick(
			"⚡ GHÉP NHANH — BẢN ĐỒ NGẪU NHIÊN" if _is_quick_match_reveal else "CHỌN BẢN ĐỒ CHIẾN TRƯỜNG",
			"⚡ QUICK MATCH — RANDOM BATTLEFIELD" if _is_quick_match_reveal else "SELECT BATTLEFIELD MAP"
		),
		28,
		ThemeHelper.COL_AMBER if _is_quick_match_reveal else ThemeHelper.COL_TEXT
	)
	header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_v.add_child(header_lbl)

	var init_status_vi := "🎲 Đang bốc thăm bản đồ chiến đấu ngẫu nhiên..." if _is_quick_match_reveal else (
		"Đang chờ Chủ phòng chọn bản đồ chiến đấu..." if _is_online_guest else "Chọn thẻ màn chơi ở giữa hoặc nhấn thẻ hai bên / phím [←] [→]"
	)
	var init_status_en := "🎲 Rolling random battlefield map..." if _is_quick_match_reveal else (
		"Waiting for Host to select the battlefield map..." if _is_online_guest else "Choose the center stage card or click side cards / [←] [→]"
	)
	_status_lbl = ThemeHelper.make_label(
		Loc.pick(init_status_vi, init_status_en),
		13,
		ThemeHelper.COL_AMBER if (_is_online_guest or _is_quick_match_reveal) else ThemeHelper.COL_TEXT_DIM
	)
	title_v.add_child(_status_lbl)

	var back_btn := Button.new()
	back_btn.text = "← Menu"
	back_btn.custom_minimum_size = Vector2(110, 42)
	ThemeHelper.style_button(back_btn, ThemeHelper.COL_TEXT_DIM, false)
	back_btn.pressed.connect(func() -> void:
		GameState.return_to_menu(true)
	)
	top_bar.add_child(back_btn)

	# Stage-Select Carousel Area (active center card + shadowed previous/next cards peeking on left & right)
	_stage_area = Control.new()
	_stage_area.clip_contents = true
	_stage_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_area.custom_minimum_size = Vector2(0, 410)
	_stage_area.gui_input.connect(_on_stage_gui_input)
	_stage_area.resized.connect(func() -> void: _layout_cards(true))
	root_v.add_child(_stage_area)

	_card_nodes.clear()
	_card_borders.clear()
	for i in range(GameConstants.MAP_ORDER.size()):
		var mid: String = GameConstants.MAP_ORDER[i]
		var card := _create_map_card(mid, i)
		_stage_area.add_child(card)
		_card_nodes.append(card)

	# Floating Left/Right navigation arrows above peeking edges
	_prev_btn = Button.new()
	_prev_btn.text = "◀"
	_prev_btn.custom_minimum_size = Vector2(54, 88)
	_prev_btn.add_theme_font_size_override("font_size", 24)
	_prev_btn.disabled = _is_online_guest
	_prev_btn.anchor_left = 0.0
	_prev_btn.anchor_right = 0.0
	_prev_btn.anchor_top = 0.5
	_prev_btn.anchor_bottom = 0.5
	_prev_btn.offset_left = 8
	_prev_btn.offset_right = 62
	_prev_btn.offset_top = -44
	_prev_btn.offset_bottom = 44
	ThemeHelper.style_button(_prev_btn, ThemeHelper.COL_CYAN, false)
	_prev_btn.pressed.connect(func() -> void: _switch_map(-1))
	_stage_area.add_child(_prev_btn)

	_next_btn = Button.new()
	_next_btn.text = "▶"
	_next_btn.custom_minimum_size = Vector2(54, 88)
	_next_btn.add_theme_font_size_override("font_size", 24)
	_next_btn.disabled = _is_online_guest
	_next_btn.anchor_left = 1.0
	_next_btn.anchor_right = 1.0
	_next_btn.anchor_top = 0.5
	_next_btn.anchor_bottom = 0.5
	_next_btn.offset_left = -62
	_next_btn.offset_right = -8
	_next_btn.offset_top = -44
	_next_btn.offset_bottom = 44
	ThemeHelper.style_button(_next_btn, ThemeHelper.COL_CYAN, false)
	_next_btn.pressed.connect(func() -> void: _switch_map(1))
	_stage_area.add_child(_next_btn)

	# Pagination indicator dots
	var dots_row := HBoxContainer.new()
	dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dots_row.add_theme_constant_override("separation", 10)
	root_v.add_child(dots_row)

	_dot_btns.clear()
	for i in range(GameConstants.MAP_ORDER.size()):
		var dot := Button.new()
		dot.text = ""
		dot.custom_minimum_size = Vector2(34, 10)
		dot.disabled = _is_online_guest
		var target_idx := i
		dot.pressed.connect(func() -> void:
			if target_idx == _selected_idx:
				return
			_selected_idx = target_idx
			AudioManager.play_sfx("click", 1.05, -6.0)
			_layout_cards(false)
		)
		dots_row.add_child(dot)
		_dot_btns.append(dot)

	# Footer Confirm Button
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	root_v.add_child(footer)

	_confirm_btn = Button.new()
	_confirm_btn.custom_minimum_size = Vector2(340, 52)
	_confirm_btn.add_theme_font_size_override("font_size", 17)
	var confirm_vi := "🎲 ĐANG CHỌN BẢN ĐỒ NGẪU NHIÊN..." if _is_quick_match_reveal else (
		"⏳ ĐANG CHỜ CHỦ PHÒNG..." if _is_online_guest else "▶  CHỌN CHỈ HUY"
	)
	var confirm_en := "🎲 ROLLING RANDOM MAP..." if _is_quick_match_reveal else (
		"⏳ WAITING FOR HOST..." if _is_online_guest else "▶  SELECT COMMANDER"
	)
	_confirm_btn.text = Loc.pick(confirm_vi, confirm_en)
	_confirm_btn.disabled = _is_online_guest
	ThemeHelper.style_button(_confirm_btn, ThemeHelper.COL_AMBER if _is_quick_match_reveal else ThemeHelper.COL_CYAN, true)
	_confirm_btn.pressed.connect(_on_confirm_pressed)
	footer.add_child(_confirm_btn)

func _run_quick_match_map_reveal() -> void:
	# Spin briefly across map cards before landing on the server-chosen random map
	var total := GameConstants.MAP_ORDER.size()
	var spin_steps := total * 2
	_selected_idx = (_target_quick_idx - (spin_steps % total) + total) % total
	_layout_cards(true)

	for s in range(spin_steps):
		await get_tree().create_timer(0.13 + float(s) * 0.025).timeout
		if not is_inside_tree() or _transitioned:
			return
		_selected_idx = (_selected_idx + 1) % total
		AudioManager.play_sfx("click", 1.0 + float(s) * 0.04, -7.0)
		_layout_cards(false)

	_selected_idx = _target_quick_idx
	_layout_cards(false)
	_reveal_done = true
	AudioManager.play_sfx("match_found", 1.05, -3.0)

	var mid: String = GameConstants.MAP_ORDER[_target_quick_idx]
	var mcfg := GameConstants.get_map(mid)
	var map_name := Loc.pick(String(mcfg["name"]), String(mcfg.get("nameEn", mcfg["name"])))
	if _status_lbl != null:
		_status_lbl.text = Loc.pick(
			"🗺 BẢN ĐỒ TRẬN ĐẤU: %s — Đang chuyển sang Chọn Chỉ Huy...",
			"🗺 BATTLEFIELD SELECTED: %s — Proceeding to Commander Select..."
		) % map_name
		_status_lbl.add_theme_color_override("font_color", ThemeHelper.COL_CYAN)
	if _confirm_btn != null:
		_confirm_btn.disabled = false
		_confirm_btn.text = Loc.pick("▶  CHỌN CHỈ HUY NGAY", "▶  SELECT COMMANDER NOW")
		ThemeHelper.style_button(_confirm_btn, ThemeHelper.COL_CYAN, true)

	await get_tree().create_timer(2.4).timeout
	if is_inside_tree() and not _transitioned:
		_transitioned = true
		GameState.go_to_scene(GameConstants.SCENE_COMMANDER)

func _create_map_card(mid: String, idx: int) -> PanelContainer:
	var mcfg := GameConstants.get_map(mid)
	var accent: Color = mcfg.get("accentColor", ThemeHelper.COL_CYAN)
	var is_seamless := bool(mcfg.get("seamless", false))
	var gw := int(mcfg.get("gridWidth", 10))
	var gh := int(mcfg.get("gridHeight", 10))
	var ice_n := int(mcfg.get("icebergCells", 0))

	var card := PanelContainer.new()
	card.anchor_left = 0.0
	card.anchor_top = 0.0
	card.anchor_right = 0.0
	card.anchor_bottom = 0.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.11, 0.19, 0.96)
	sb.border_color = accent
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 8)
	card.add_theme_stylebox_override("panel", sb)
	_card_borders.append(sb)
	card.mouse_default_cursor_shape = Control.CURSOR_ARROW if _is_online_guest else Control.CURSOR_POINTING_HAND
	card.gui_input.connect(func(ev: InputEvent) -> void:
		if _is_online_guest:
			return
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if idx != _selected_idx:
				_selected_idx = idx
				AudioManager.play_sfx("click", 1.05, -6.0)
				_layout_cards(false)
	)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 22)
	pad.add_theme_constant_override("margin_right", 22)
	pad.add_theme_constant_override("margin_top", 18)
	pad.add_theme_constant_override("margin_bottom", 18)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pad)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(vbox)

	# 1. Map Name
	var name_lbl := ThemeHelper.make_title_label(
		Loc.pick(String(mcfg["name"]), String(mcfg.get("nameEn", mcfg["name"]))),
		24,
		accent
	)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(name_lbl)

	# 2. Map Shape (Visual Preview + Shape Info)
	var preview_frame := PanelContainer.new()
	preview_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_frame.custom_minimum_size = Vector2(0, 210)
	preview_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_frame.add_theme_stylebox_override("panel", ThemeHelper.make_panel_style(Color(0.02, 0.06, 0.11, 0.96), Color(accent.r, accent.g, accent.b, 0.48), 10, 1))
	vbox.add_child(preview_frame)

	var preview := MapPreviewControl.new()
	preview.map_id = mid
	preview.preview_seed = _preview_seed
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_frame.add_child(preview)

	# Info rows: Shape + Environment
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 6)
	info_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(info_box)

	var shape_val := (
		Loc.pick("%d × %d liền mạch (%d×%d mỗi bên)", "Seamless %d × %d (%d×%d per side)") % [gh, gw * 2, gw, gh]
	) if is_seamless else (
		Loc.pick("2 bàn %d × %d tách biệt", "Dual %d × %d boards") % [gw, gh]
	)
	info_box.add_child(_make_info_row(
		Loc.pick("🗺 Hình dạng:", "🗺 Map Shape:"),
		shape_val,
		ThemeHelper.COL_TEXT
	))

	var env_val := (
		Loc.pick("🧊 2–5 khối băng ngẫu nhiên (tổng %d ô / bên) — tạo khi xếp đội hình", "🧊 2–5 random icebergs (%d cells / side) — generated on deploy") % ice_n
	) if ice_n > 0 else (
		Loc.pick("🌊 Biển mở — không vật cản địa hình", "🌊 Open sea — no terrain obstacles")
	)
	info_box.add_child(_make_info_row(
		Loc.pick("❄ Môi trường:", "❄ Environment:"),
		env_val,
		Color("#BAE6FD") if ice_n > 0 else ThemeHelper.COL_TEXT_DIM
	))

	return card

func _make_info_row(lbl_key: String, lbl_val: String, val_col: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var k := ThemeHelper.make_label(lbl_key, 13, ThemeHelper.COL_BRASS)
	k.custom_minimum_size = Vector2(118, 0)
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(k)

	var v := ThemeHelper.make_label(lbl_val, 13, val_col)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)
	return row

func _circular_offset(idx: int, center: int, total: int) -> int:
	var diff := (idx - center) % total
	var half_total: int = total >> 1
	if diff > half_total:
		diff -= total
	elif diff < -half_total:
		diff += total
	return diff

func _layout_cards(immediate: bool) -> void:
	if _stage_area == null or _card_nodes.is_empty():
		return
	var area_size := _stage_area.size
	if area_size.x < 100.0 or area_size.y < 100.0:
		area_size = Vector2(1200.0, 420.0)

	var card_w := clampf(area_size.x * 0.48, 480.0, 620.0)
	var card_h := clampf(area_size.y - 24.0, 340.0, 440.0)
	var center_pos := Vector2((area_size.x - card_w) * 0.5, (area_size.y - card_h) * 0.5)
	var side_shift := card_w * 0.72
	var total := _card_nodes.size()

	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	if not immediate:
		_slide_tween = create_tween()
		_slide_tween.set_parallel(true)

	for i in range(total):
		var card := _card_nodes[i]
		card.custom_minimum_size = Vector2(card_w, card_h)
		card.size = Vector2(card_w, card_h)
		card.pivot_offset = Vector2(card_w * 0.5, card_h * 0.5)

		var rel := _circular_offset(i, _selected_idx, total)
		var is_center := (rel == 0)
		var is_neighbor := (absi(rel) == 1)

		var target_pos := center_pos + Vector2(float(rel) * side_shift, 0.0 if is_center else 10.0)
		var target_scale := Vector2.ONE if is_center else Vector2(0.84, 0.84)
		var target_mod := Color(1.0, 1.0, 1.0, 1.0) if is_center else (Color(0.52, 0.60, 0.72, 0.55) if is_neighbor else Color(0.4, 0.45, 0.55, 0.0))

		card.visible = is_center or is_neighbor

		var mid: String = GameConstants.MAP_ORDER[i]
		var accent: Color = GameConstants.get_map(mid).get("accentColor", ThemeHelper.COL_CYAN)
		var sb := _card_borders[i]
		sb.border_width_left = 3 if is_center else 1
		sb.border_width_right = 3 if is_center else 1
		sb.border_width_top = 3 if is_center else 1
		sb.border_width_bottom = 3 if is_center else 1
		sb.border_color = accent if is_center else Color(0.32, 0.44, 0.58, 0.45)

		if immediate:
			card.position = target_pos
			card.scale = target_scale
			card.modulate = target_mod
		else:
			_slide_tween.tween_property(card, "position", target_pos, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_slide_tween.tween_property(card, "scale", target_scale, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_slide_tween.tween_property(card, "modulate", target_mod, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Order draw hierarchy without z_index (compatible with clip_contents):
	# side cards underneath -> selected center card on top -> arrow buttons on very top
	if _selected_idx >= 0 and _selected_idx < _card_nodes.size():
		_stage_area.move_child(_card_nodes[_selected_idx], -1)
	if _prev_btn != null:
		_stage_area.move_child(_prev_btn, -1)
	if _next_btn != null:
		_stage_area.move_child(_next_btn, -1)

	_refresh_dots()

func _on_stage_gui_input(ev: InputEvent) -> void:
	if _is_online_guest:
		return
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_drag_start_x = ev.position.x
			elif _drag_start_x >= 0.0:
				var dx: float = ev.position.x - _drag_start_x
				_drag_start_x = -1.0
				if absf(dx) >= 48.0:
					_switch_map(-1 if dx > 0.0 else 1)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_switch_map(-1)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_switch_map(1)

func _switch_map(step: int) -> void:
	var n := GameConstants.MAP_ORDER.size()
	if n <= 1:
		return
	_selected_idx = (_selected_idx + step + n) % n
	AudioManager.play_sfx("click", 1.05, -6.0)
	_layout_cards(false)

func _refresh_dots() -> void:
	for i in range(_dot_btns.size()):
		var mid: String = GameConstants.MAP_ORDER[i]
		var accent: Color = GameConstants.get_map(mid).get("accentColor", ThemeHelper.COL_CYAN)
		var is_sel := (i == _selected_idx)
		_dot_btns[i].custom_minimum_size = Vector2(46 if is_sel else 20, 10)
		ThemeHelper.style_button(_dot_btns[i], accent if is_sel else ThemeHelper.COL_TEXT_DIM, is_sel)

func _on_confirm_pressed() -> void:
	if _is_quick_match_reveal:
		if _reveal_done and not _transitioned:
			_transitioned = true
			AudioManager.play_sfx("click", 1.1, -4.0)
			GameState.go_to_scene(GameConstants.SCENE_COMMANDER)
		return
	if _is_online_guest:
		return
	var selected_map_id: String = GameConstants.MAP_ORDER[_selected_idx]
	AudioManager.play_sfx("click", 1.1, -4.0)
	if GameState.game_mode == GameConstants.MODE_ONLINE_PVP:
		_confirm_btn.disabled = true
		NetworkManager.send_message("SELECT_MAP", {"mapId": selected_map_id})
	else:
		GameState.set_selected_map(selected_map_id, randi() & 0x7FFFFFFF)
		GameState.go_to_scene(GameConstants.SCENE_COMMANDER)
