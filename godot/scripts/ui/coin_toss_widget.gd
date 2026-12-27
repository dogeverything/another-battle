class_name CoinTossWidget
extends Control

signal toss_finished()

var _front_tex: Texture2D = null
var _back_tex: Texture2D = null
var _front_cmd_name: String = ""
var _back_cmd_name: String = ""
var _front_label: String = "BẠN"
var _back_label: String = "ĐỐI PHƯƠNG"
var _result_text: String = "BẠN ĐI TRƯỚC!"
var _result_sub: String = ""
var _result_color: Color = ThemeHelper.COL_CYAN
var _front_wins: bool = true

# Animation state
var _stage: int = 0 # 0: flick/air, 1: bounce/rest on table, 2: zoom-in to screen
var _flip_angle: float = 0.0
var _pos_y_frac: float = 0.64 # Screen Y fraction of coin center
var _table_y_frac: float = 0.64
var _tilt_y: float = 0.44 # 0.44 = lying flat on table plane, 1.0 = upright facing screen
var _coin_scale: float = 0.88
var _table_alpha: float = 0.0
var _table_ripple: float = 0.0
var _shockwave: float = 0.0
var _result_alpha: float = 0.0
var _result_scale: float = 0.72
var _backdrop_alpha: float = 0.0
var _tween: Tween = null

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

func play_toss(
	front_cmd_id: String,
	back_cmd_id: String,
	front_label: String,
	back_label: String,
	front_wins: bool,
	result_text: String,
	result_color: Color
) -> void:
	var front_cmd := GameConstants.get_commander(front_cmd_id)
	var back_cmd := GameConstants.get_commander(back_cmd_id)
	_front_tex = ThemeHelper.load_texture_safe(String(front_cmd.get("portraitPath", "")))
	_back_tex = ThemeHelper.load_texture_safe(String(back_cmd.get("portraitPath", "")))
	_front_cmd_name = Loc.commander_field(front_cmd_id, "name")
	_back_cmd_name = Loc.commander_field(back_cmd_id, "name")
	_front_label = front_label
	_back_label = back_label
	_front_wins = front_wins
	_result_text = result_text
	_result_sub = Loc.pick("Chỉ huy: %s", "Commander: %s") % (_front_cmd_name if front_wins else _back_cmd_name)
	_result_color = result_color

	_stage = 0
	_flip_angle = 0.0
	_pos_y_frac = _table_y_frac
	_tilt_y = 0.44
	_coin_scale = 0.88
	_table_alpha = 0.0
	_table_ripple = 0.0
	_shockwave = 0.0
	_result_alpha = 0.0
	_result_scale = 0.72
	_backdrop_alpha = 0.0

	if _tween != null and _tween.is_valid():
		_tween.kill()

	# Even PI half-turns lands on Front (cos > 0); odd lands on Back (cos < 0)
	var target_angle := (10.0 if front_wins else 11.0) * PI

	# Keep sequential as default; use .parallel() only on sibling tweens within a stage
	_tween = create_tween()

	# 1. Fade in backdrop + tabletop plane
	_tween.tween_method(func(a: float) -> void:
		_backdrop_alpha = a
		queue_redraw()
	, 0.0, 0.76, 0.28)
	_tween.parallel().tween_method(func(a: float) -> void:
		_table_alpha = a
		queue_redraw()
	, 0.0, 1.0, 0.28)

	# Anticipation squash before flicking upward
	_tween.tween_method(func(v: float) -> void:
		_coin_scale = lerpf(0.88, 0.76, v)
		_pos_y_frac = _table_y_frac + v * 0.014
		queue_redraw()
	, 0.0, 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	# 2. Flick high up into the sky & spin end-over-end before falling onto the flat table surface
	_tween.tween_callback(func() -> void:
		_stage = 0
		AudioManager.play_sfx("splash", 1.95, -9.0)
	)
	_tween.tween_method(func(t: float) -> void:
		# Gravity parabola: rises high to y = 0.16, falls smoothly back to table y = 0.64
		var arc := 4.0 * t * (1.0 - t)
		_pos_y_frac = _table_y_frac - arc * 0.48
		# Coin shrinks slightly at peak altitude (distance perspective)
		_coin_scale = 0.88 - arc * 0.14
		# End-over-end vertical flip decelerating naturally toward landing
		var spin_t := 1.0 - pow(1.0 - t, 2.0)
		_flip_angle = target_angle * spin_t
		queue_redraw()
	, 0.0, 1.0, 1.85)

	# 3. Impact on flat surface + 2 physical bounces lying flat in perspective
	_tween.tween_callback(func() -> void:
		_stage = 1
		_flip_angle = target_angle
		_pos_y_frac = _table_y_frac
		_tilt_y = 0.44
		_coin_scale = 0.90
		AudioManager.play_sfx("cannon", 2.05, -8.0)
		queue_redraw()
	)
	_tween.tween_method(func(t: float) -> void:
		if t < 0.62:
			var b1 := sin((t / 0.62) * PI)
			_pos_y_frac = _table_y_frac - b1 * 0.060
			_tilt_y = 0.44 + b1 * 0.18
		else:
			var b2 := sin(((t - 0.62) / 0.38) * PI)
			_pos_y_frac = _table_y_frac - b2 * 0.020
			_tilt_y = 0.44 + b2 * 0.07
		queue_redraw()
	, 0.0, 1.0, 0.56)
	_tween.parallel().tween_method(func(r: float) -> void:
		_table_ripple = r
		queue_redraw()
	, 0.01, 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Rest briefly flat on the table so player clearly sees it landed on the surface
	_tween.tween_interval(0.36)

	# 4. Lift off the table, move to center & ZOOM IN toward the screen!
	_tween.tween_callback(func() -> void:
		_stage = 2
		AudioManager.play_sfx("cannon", 1.65, -6.0)
	)
	_tween.tween_method(func(v: float) -> void:
		_pos_y_frac = v
		queue_redraw()
	, _table_y_frac, 0.41, 0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(func(v: float) -> void:
		_tilt_y = v
		queue_redraw()
	, 0.44, 1.0, 0.54).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(func(v: float) -> void:
		_coin_scale = v
		queue_redraw()
	, 0.90, 1.54, 0.66).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(func(a: float) -> void:
		_table_alpha = a
		queue_redraw()
	, 1.0, 0.0, 0.38)
	_tween.parallel().tween_method(func(v: float) -> void:
		_shockwave = v
		queue_redraw()
	, 0.01, 1.0, 0.82).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(func(a: float) -> void:
		_result_alpha = a
		queue_redraw()
	, 0.0, 1.0, 0.42).set_delay(0.20)
	_tween.parallel().tween_method(func(s: float) -> void:
		_result_scale = s
		queue_redraw()
	, 0.72, 1.0, 0.48).set_delay(0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Gentle settle after zoom overshoot
	_tween.tween_method(func(v: float) -> void:
		_coin_scale = v
		queue_redraw()
	, 1.54, 1.42, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# 5. Hold result for ~2.0s, then fade out cleanly
	_tween.tween_interval(2.0)
	_tween.tween_property(self, "modulate:a", 0.0, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void:
		toss_finished.emit()
		queue_free()
	)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 100.0 or h < 100.0:
		return

	# Tactical dimmed backdrop
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.05, 0.09, _backdrop_alpha), true)

	var cx := w * 0.5
	var table_y := h * _table_y_frac
	var coin_y := h * _pos_y_frac
	var title_font := ThemeHelper.get_display_font()
	var body_font := ThemeHelper.get_body_font()

	# Header label
	var header := Loc.pick("TUNG ĐỒNG XU CHỌN BÊN ĐI TRƯỚC", "COIN TOSS — FIRST TURN") if _stage < 2 else Loc.pick("KẾT QUẢ TUNG ĐỒNG XU", "COIN TOSS RESULT")
	draw_string(body_font, Vector2(cx - 260.0, h * 0.09), header, HORIZONTAL_ALIGNMENT_CENTER, 520.0, 15, ThemeHelper.COL_BRASS)

	# Flat tabletop landing pad (visible during flick & landing on the plane)
	if _table_alpha > 0.01:
		var pad_center := Vector2(cx, table_y + 10.0)
		_draw_ellipse(pad_center, 155.0, 48.0, Color(0.06, 0.11, 0.17, 0.65 * _table_alpha))
		_draw_ellipse_outline(pad_center, 155.0, 48.0, Color(ThemeHelper.COL_BRASS.r, ThemeHelper.COL_BRASS.g, ThemeHelper.COL_BRASS.b, 0.45 * _table_alpha), 2.0)
		_draw_ellipse_outline(pad_center, 108.0, 33.0, Color(ThemeHelper.COL_CYAN.r, ThemeHelper.COL_CYAN.g, ThemeHelper.COL_CYAN.b, 0.25 * _table_alpha), 1.4)

		# Impact ripple expanding across the flat surface when coin hits
		if _table_ripple > 0.01 and _table_ripple < 1.0:
			var rr_x := lerpf(56.0, 178.0, _table_ripple)
			var rr_y := rr_x * 0.34
			var rr_a := (1.0 - _table_ripple) * 0.78 * _table_alpha
			_draw_ellipse_outline(pad_center, rr_x, rr_y, Color(1.0, 0.88, 0.48, rr_a), 2.8 * (1.0 - _table_ripple) + 0.8)

		# Dynamic contact shadow on the tabletop based on coin altitude above table
		var height_above := maxf(0.0, (table_y - coin_y) / maxf(1.0, h * 0.48))
		var sh_scale := clampf(1.0 - height_above * 0.58, 0.36, 1.0)
		var sh_alpha := clampf(0.54 - height_above * 0.34, 0.14, 0.54) * _table_alpha
		_draw_ellipse(Vector2(cx, table_y + 12.0), 66.0 * sh_scale, 24.0 * sh_scale, Color(0.0, 0.0, 0.0, sh_alpha))

	var coin_center := Vector2(cx, coin_y)

	# Zoom-in landing shockwave & radial rays behind coin
	if _stage == 2 and _shockwave > 0.01 and _shockwave < 1.0:
		var sw_r := lerpf(64.0, 225.0, _shockwave)
		var sw_a := (1.0 - _shockwave) * 0.85
		draw_arc(coin_center, sw_r, 0.0, TAU, 44, Color(_result_color.r, _result_color.g, _result_color.b, sw_a), 4.0 * (1.0 - _shockwave) + 1.2, true)
		for i in range(12):
			var ang := float(i) * (TAU / 12.0) + _shockwave * 0.25
			var p0 := coin_center + Vector2(cos(ang), sin(ang)) * (sw_r * 0.52)
			var p1 := coin_center + Vector2(cos(ang), sin(ang)) * (sw_r * 1.10)
			draw_line(p0, p1, Color(1.0, 0.90, 0.52, sw_a * 0.78), 2.4, true)

	# Halo glow behind zoomed-in winning coin
	if _stage == 2 and _result_alpha > 0.01:
		draw_circle(coin_center, 88.0 * _coin_scale, Color(_result_color.r, _result_color.g, _result_color.b, 0.15 * _result_alpha))

	# Compute 3D vertical-flip / tabletop-perspective projection
	var base_r := 66.0 * _coin_scale
	var rx := base_r
	var ry := base_r
	var showing_front := _front_wins
	var edge_y_offset := 0.0
	var glint_alpha := 0.0

	if _stage == 0:
		# End-over-end vertical flip (pitching around horizontal X-axis)
		var cos_a := cos(_flip_angle)
		showing_front = cos_a >= 0.0
		var v_factor := maxf(0.06, absf(cos_a))
		ry = base_r * v_factor
		var edge_thick := (1.0 - v_factor) * 14.0 * _coin_scale
		edge_y_offset = edge_thick * (1.0 if sin(_flip_angle) >= 0.0 else -1.0)
		glint_alpha = clampf(absf(sin(_flip_angle)) * 0.36, 0.0, 0.36)
	else:
		# Flat on table (_tilt_y = 0.44) transitioning upright (_tilt_y = 1.0) as it zooms in
		showing_front = _front_wins
		ry = base_r * _tilt_y
		edge_y_offset = (1.0 - _tilt_y) * 18.0 * _coin_scale
		glint_alpha = clampf((1.0 - _tilt_y) * 0.25, 0.0, 0.25)

	# Authentic aged naval bronze / brass challenge-coin palette
	var bronze_rim_outer := Color("#B87938")
	var bronze_rim_mid := Color("#D89D56")
	var bronze_highlight := Color("#F4CC8C")
	var bronze_edge_dark := Color("#5B3516")
	var bronze_edge_ridge := Color("#8C5727")
	var bronze_recess := Color("#2B190C")

	# Metallic bronze coin thickness edge (extruded vertically with milled ridges)
	if absf(edge_y_offset) > 0.5:
		_draw_ellipse(coin_center + Vector2(0.0, edge_y_offset), rx, ry, bronze_edge_dark)
		draw_rect(
			Rect2(
				coin_center.x - rx,
				coin_center.y + (0.0 if edge_y_offset > 0.0 else edge_y_offset),
				rx * 2.0,
				absf(edge_y_offset)
			),
			bronze_edge_dark,
			true
		)
		# Milled coin reeding notches along the visible bronze edge
		var y_top := coin_center.y + (0.0 if edge_y_offset > 0.0 else edge_y_offset)
		var y_bot := y_top + absf(edge_y_offset)
		for i in range(-6, 7):
			var nx := float(i) / 7.0
			var ridge_x := coin_center.x + nx * rx * 0.92
			var ridge_a := (1.0 - absf(nx) * 0.65) * 0.58
			draw_line(
				Vector2(ridge_x, y_top + 1.0),
				Vector2(ridge_x, y_bot - 1.0),
				Color(bronze_edge_ridge.r, bronze_edge_ridge.g, bronze_edge_ridge.b, ridge_a),
				1.6,
				true
			)

	# Outer cast-bronze rim + machined inner bevel + deep antique bronze recess
	_draw_ellipse(coin_center, rx, ry, bronze_rim_outer)
	_draw_ellipse(coin_center, rx * 0.94, ry * 0.94, bronze_rim_mid)
	_draw_ellipse(coin_center, rx * 0.87, ry * 0.87, bronze_recess)

	# 24 engraved radial medallion ticks around the bronze rim
	var height_ratio := ry / maxf(1.0, base_r)
	if height_ratio > 0.14:
		var notch_col := Color(bronze_edge_dark.r, bronze_edge_dark.g, bronze_edge_dark.b, 0.55)
		for i in range(24):
			var a := (float(i) / 24.0) * TAU
			var ca := cos(a)
			var sa := sin(a)
			var p_in := coin_center + Vector2(ca * rx * 0.88, sa * ry * 0.88)
			var p_out := coin_center + Vector2(ca * rx * 0.96, sa * ry * 0.96)
			draw_line(p_in, p_out, notch_col, 1.5, true)

	# Commander Face Portrait clipped to the 3D-projected bronze medallion with warm metallic harmony
	var face_tex := _front_tex if showing_front else _back_tex
	if face_tex != null and height_ratio > 0.08:
		_draw_textured_ellipse(coin_center, rx * 0.81, ry * 0.81, face_tex, Color(1.0, 0.93, 0.82, 1.0))
	elif height_ratio > 0.28:
		var face_txt := _front_label if showing_front else _back_label
		draw_string(title_font, Vector2(coin_center.x - 56.0, coin_center.y + 8.0), face_txt, HORIZONTAL_ALIGNMENT_CENTER, 112.0, 20, bronze_highlight)

	# Pure burnished bronze inner/outer metallic bevels (no colored faction ring around avatar)
	_draw_ellipse_outline(coin_center, rx * 0.87, ry * 0.87, Color(bronze_edge_dark.r, bronze_edge_dark.g, bronze_edge_dark.b, 0.78), 1.6)
	_draw_ellipse_outline(coin_center, rx * 0.97, ry * 0.97, Color(bronze_highlight.r, bronze_highlight.g, bronze_highlight.b, 0.72), 1.8)
	_draw_ellipse_outline(coin_center, rx * 1.0, ry * 1.0, Color(bronze_edge_dark.r, bronze_edge_dark.g, bronze_edge_dark.b, 0.85), 1.6)

	# Warm bronze specular glint
	if glint_alpha > 0.02:
		_draw_ellipse(coin_center + Vector2(-rx * 0.20, -ry * 0.20), rx * 0.38, ry * 0.38, Color(1.0, 0.89, 0.70, glint_alpha))

	# Result banner below zoomed-in coin ("BẠN ĐI TRƯỚC!" / "ĐỐI PHƯƠNG ĐI TRƯỚC!")
	if _result_alpha > 0.01:
		var box_w := 470.0 * _result_scale
		var box_h := 78.0 * _result_scale
		var box_y := h * 0.41 + 132.0
		var box_rect := Rect2(cx - box_w * 0.5, box_y, box_w, box_h)
		draw_rect(box_rect, Color(0.05, 0.09, 0.15, 0.94 * _result_alpha), true)
		draw_rect(box_rect, Color(_result_color.r, _result_color.g, _result_color.b, _result_alpha), false, 2.8)

		var main_fs := maxi(14, int(round(27.0 * _result_scale)))
		var sub_fs := maxi(10, int(round(14.0 * _result_scale)))
		var txt_col := Color(_result_color.r, _result_color.g, _result_color.b, _result_alpha)
		var sub_col := Color(ThemeHelper.COL_TEXT.r, ThemeHelper.COL_TEXT.g, ThemeHelper.COL_TEXT.b, 0.88 * _result_alpha)
		draw_string(title_font, Vector2(box_rect.position.x, box_rect.position.y + box_h * 0.50), _result_text, HORIZONTAL_ALIGNMENT_CENTER, box_w, main_fs, txt_col)
		if _result_sub != "":
			draw_string(body_font, Vector2(box_rect.position.x, box_rect.position.y + box_h * 0.82), _result_sub, HORIZONTAL_ALIGNMENT_CENTER, box_w, sub_fs, sub_col)

func _draw_textured_ellipse(center: Vector2, rx: float, ry: float, tex: Texture2D, tint: Color = Color.WHITE, segments: int = 36) -> void:
	var real_tex := tex
	var uv_origin := Vector2.ZERO
	var uv_span := Vector2.ONE
	if tex is AtlasTexture:
		var atlas: AtlasTexture = tex
		if atlas.atlas != null:
			real_tex = atlas.atlas
			var full_sz := real_tex.get_size()
			if full_sz.x > 0.0 and full_sz.y > 0.0:
				uv_origin = atlas.region.position / full_sz
				uv_span = atlas.region.size / full_sz

	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	for i in range(segments):
		var a := (float(i) / float(segments)) * TAU
		var ca := cos(a)
		var sa := sin(a)
		pts.append(center + Vector2(ca * rx, sa * ry))
		uvs.append(uv_origin + Vector2(0.5 + ca * 0.5, 0.5 + sa * 0.5) * uv_span)
		cols.append(tint)
	draw_polygon(pts, cols, uvs, real_tex)

func _draw_ellipse(center: Vector2, rx: float, ry: float, color: Color, segments: int = 36) -> void:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a := (float(i) / float(segments)) * TAU
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)

func _draw_ellipse_outline(center: Vector2, rx: float, ry: float, color: Color, width: float, segments: int = 36) -> void:
	var pts := PackedVector2Array()
	for i in range(segments + 1):
		var a := (float(i % segments) / float(segments)) * TAU
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, color, width, true)
