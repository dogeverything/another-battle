class_name VersusBannerWidget
extends Control

var _host_name: String = "Chỉ Huy 1"
var _challenger_name: String = ""
var _host_role: String = "CHỦ PHÒNG"
var _challenger_role: String = "NGƯỜI THÁCH ĐẤU"
var _matched: bool = false

var _left_progress: float = 1.0
var _right_progress: float = 0.0
var _clash_flash: float = 0.0
var _shockwave: float = 0.0
var _impact_shake: float = 0.0
var _pulse_time: float = 0.0

var _anim_tween: Tween = null

func _init() -> void:
	custom_minimum_size = Vector2(680, 148)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pulse_time += delta
	if _impact_shake > 0.001:
		_impact_shake = maxf(0.0, _impact_shake - delta * 3.8)
	queue_redraw()

func set_waiting(host_name: String, host_role: String = "CHỦ PHÒNG", challenger_role: String = "NGƯỜI THÁCH ĐẤU") -> void:
	_host_name = host_name if host_name.strip_edges() != "" else "Chỉ Huy 1"
	_challenger_name = ""
	_host_role = host_role
	_challenger_role = challenger_role
	_matched = false
	_clash_flash = 0.0
	_shockwave = 0.0
	_impact_shake = 0.0
	_right_progress = 0.0

	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()

	_left_progress = 0.0
	if is_inside_tree():
		_anim_tween = create_tween()
		_anim_tween.tween_method(func(v: float) -> void:
			_left_progress = v
		, 0.0, 1.0, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_left_progress = 1.0
	queue_redraw()

func set_matched(host_name: String, challenger_name: String, animate: bool = true, host_role: String = "", challenger_role: String = "") -> void:
	if host_name.strip_edges() != "":
		_host_name = host_name
	_challenger_name = challenger_name if challenger_name.strip_edges() != "" else "Chỉ Huy 2"
	if host_role != "":
		_host_role = host_role
	if challenger_role != "":
		_challenger_role = challenger_role

	var was_matched := _matched
	_matched = true

	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()

	if not animate or was_matched or not is_inside_tree():
		_left_progress = 1.0
		_right_progress = 1.0
		_clash_flash = 0.0
		_shockwave = 0.0
		queue_redraw()
		return

	_left_progress = 1.0
	_right_progress = 0.0
	_clash_flash = 0.0
	_shockwave = 0.0

	_anim_tween = create_tween()
	# Right arrow charges inward toward center to confront the host arrow
	_anim_tween.tween_method(func(v: float) -> void:
		_right_progress = v
	, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	# Impact clash burst!
	_anim_tween.tween_callback(func() -> void:
		_impact_shake = 1.0
		_clash_flash = 1.0
		_shockwave = 0.01
	)
	_anim_tween.set_parallel(true)
	_anim_tween.tween_method(func(v: float) -> void:
		_clash_flash = v
	, 1.0, 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_method(func(v: float) -> void:
		_shockwave = v
	, 0.01, 1.0, 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 120.0 or h < 60.0:
		return

	var cx := w * 0.5
	var cy := h * 0.5
	var shake := Vector2.ZERO
	if _impact_shake > 0.01:
		shake = Vector2(
			sin(_pulse_time * 95.0) * 6.0 * _impact_shake,
			cos(_pulse_time * 82.0) * 3.5 * _impact_shake
		)

	var arrow_h := minf(84.0, h * 0.64)
	var half_h := arrow_h * 0.5
	var tip_len := 36.0
	var center_gap := 24.0 if _matched else 38.0
	var pad_x := 16.0
	var arrow_len := maxf(140.0, cx - pad_x - center_gap)

	# --- LEFT ARROW (CHỦ PHÒNG / BẠN -> pointing RIGHT) ---
	var left_slide := lerpf(-w * 0.48, 0.0, _left_progress)
	var lx0 := pad_x + left_slide + shake.x * 0.5
	var lx_tip := lx0 + arrow_len
	var lx_shoulder := lx_tip - tip_len
	var left_poly := PackedVector2Array([
		Vector2(lx0, cy - half_h),
		Vector2(lx_shoulder, cy - half_h),
		Vector2(lx_tip, cy),
		Vector2(lx_shoulder, cy + half_h),
		Vector2(lx0, cy + half_h),
		Vector2(lx0 + 16.0, cy)
	])
	var left_fill := Color("#0F2A3F")
	var left_accent := ThemeHelper.COL_CYAN
	var left_glow := Color(left_accent.r, left_accent.g, left_accent.b, 0.22 + 0.35 * _clash_flash)
	draw_colored_polygon(left_poly, left_fill)
	# Subtle metallic top highlight strip inside left arrow
	var left_top_strip := PackedVector2Array([
		Vector2(lx0 + 6.0, cy - half_h + 3.0),
		Vector2(lx_shoulder - 2.0, cy - half_h + 3.0),
		Vector2(lx_tip - 16.0, cy - half_h * 0.35),
		Vector2(lx0 + 12.0, cy - half_h * 0.35)
	])
	draw_colored_polygon(left_top_strip, left_glow)
	_draw_closed_outline(left_poly, left_accent.lerp(Color.WHITE, _clash_flash * 0.55), 2.5)

	# --- RIGHT ARROW (NGƯỜI THÁCH ĐẤU -> pointing LEFT) ---
	var right_accent := ThemeHelper.COL_CRIMSON if _matched else ThemeHelper.COL_AMBER
	var right_alpha := 1.0 if _matched else (0.36 + 0.14 * sin(_pulse_time * 3.6))
	var right_slide := lerpf(w * 0.52, 0.0, _right_progress) if _matched else 44.0
	var rx_outer := w - pad_x + right_slide - shake.x * 0.5
	var rx_tip := rx_outer - arrow_len
	var rx_shoulder := rx_tip + tip_len
	var right_poly := PackedVector2Array([
		Vector2(rx_outer, cy - half_h),
		Vector2(rx_shoulder, cy - half_h),
		Vector2(rx_tip, cy),
		Vector2(rx_shoulder, cy + half_h),
		Vector2(rx_outer, cy + half_h),
		Vector2(rx_outer - 16.0, cy)
	])
	var right_fill := Color("#35141C") if _matched else Color(0.14, 0.16, 0.22, right_alpha)
	draw_colored_polygon(right_poly, right_fill)
	if _matched:
		var right_top_strip := PackedVector2Array([
			Vector2(rx_outer - 6.0, cy - half_h + 3.0),
			Vector2(rx_shoulder + 2.0, cy - half_h + 3.0),
			Vector2(rx_tip + 16.0, cy - half_h * 0.35),
			Vector2(rx_outer - 12.0, cy - half_h * 0.35)
		])
		draw_colored_polygon(right_top_strip, Color(right_accent.r, right_accent.g, right_accent.b, 0.24 + 0.35 * _clash_flash))
	var right_border := right_accent.lerp(Color.WHITE, _clash_flash * 0.55)
	right_border.a = right_alpha
	_draw_closed_outline(right_poly, right_border, 2.5 if _matched else 1.8)

	# --- TEXT INSIDE ARROWS ---
	var body_font := ThemeHelper.get_body_font()
	var title_font := ThemeHelper.get_display_font()

	# Left text (Host)
	var left_text_x := lx0 + 28.0
	var left_text_w := maxf(60.0, (lx_shoulder - 8.0) - left_text_x)
	draw_string(body_font, Vector2(left_text_x, cy - 11.0), _host_role, HORIZONTAL_ALIGNMENT_LEFT, left_text_w, 12, left_accent)
	draw_string(title_font, Vector2(left_text_x, cy + 16.0), _host_name, HORIZONTAL_ALIGNMENT_LEFT, left_text_w, 20, ThemeHelper.COL_TEXT)

	# Right text (Challenger or Waiting)
	var right_text_x := rx_shoulder + 8.0
	var right_text_w := maxf(60.0, (rx_outer - 28.0) - right_text_x)
	if _matched:
		draw_string(body_font, Vector2(right_text_x, cy - 11.0), _challenger_role, HORIZONTAL_ALIGNMENT_RIGHT, right_text_w, 12, ThemeHelper.COL_AMBER)
		draw_string(title_font, Vector2(right_text_x, cy + 16.0), _challenger_name, HORIZONTAL_ALIGNMENT_RIGHT, right_text_w, 20, ThemeHelper.COL_TEXT)
	else:
		var dots := ".".repeat(int(floor(_pulse_time * 2.4)) % 3 + 1)
		var dim_col := Color(ThemeHelper.COL_TEXT_DIM.r, ThemeHelper.COL_TEXT_DIM.g, ThemeHelper.COL_TEXT_DIM.b, 0.65 + 0.25 * sin(_pulse_time * 3.2))
		draw_string(body_font, Vector2(right_text_x, cy - 11.0), _challenger_role, HORIZONTAL_ALIGNMENT_RIGHT, right_text_w, 12, Color(ThemeHelper.COL_AMBER.r, ThemeHelper.COL_AMBER.g, ThemeHelper.COL_AMBER.b, 0.65))
		draw_string(body_font, Vector2(right_text_x, cy + 15.0), Loc.pick("Đang chờ", "Waiting") + dots, HORIZONTAL_ALIGNMENT_RIGHT, right_text_w, 17, dim_col)

	# --- CENTER VS MEDALLION & CLASH SHOCKWAVE ---
	var center := Vector2(cx, cy) + shake
	if _shockwave > 0.01 and _shockwave < 1.0:
		var sw_r := lerpf(18.0, 96.0, _shockwave)
		var sw_a := (1.0 - _shockwave) * 0.85
		draw_arc(center, sw_r, 0.0, TAU, 32, Color(1.0, 0.85, 0.35, sw_a), 3.0 * (1.0 - _shockwave) + 1.0, true)
		# Radial clash sparks
		for i in range(8):
			var ang := float(i) * (TAU / 8.0) + 0.25
			var p0 := center + Vector2(cos(ang), sin(ang)) * (sw_r * 0.55)
			var p1 := center + Vector2(cos(ang), sin(ang)) * (sw_r * 1.12)
			draw_line(p0, p1, Color(1.0, 0.92, 0.55, sw_a), 2.2, true)

	var badge_r := 26.0 + _clash_flash * 7.0
	var hex := PackedVector2Array()
	for i in range(6):
		var a := float(i) * (TAU / 6.0) - PI * 0.5
		hex.append(center + Vector2(cos(a), sin(a)) * badge_r)
	var badge_bg := Color("#2B1A0E") if _matched else Color("#101A26")
	var badge_rim := ThemeHelper.COL_AMBER.lerp(Color.WHITE, _clash_flash * 0.7) if _matched else ThemeHelper.COL_BRASS
	draw_colored_polygon(hex, badge_bg)
	_draw_closed_outline(hex, badge_rim, 2.8 if _matched else 2.0)

	var vs_col := Color("#FFF6D6") if _matched else ThemeHelper.COL_BRASS
	var vs_size := 20 if _matched else 17
	draw_string(title_font, Vector2(center.x - 24.0, center.y + 7.0), "VS", HORIZONTAL_ALIGNMENT_CENTER, 48.0, vs_size, vs_col)

func _draw_closed_outline(pts: PackedVector2Array, color: Color, width: float) -> void:
	if pts.size() < 2:
		return
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	draw_polyline(closed, color, width, true)
