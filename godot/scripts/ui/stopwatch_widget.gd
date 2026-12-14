class_name StopwatchWidget
extends Control

var time_left: float = 15.0
var max_time: float = 15.0
var is_active: bool = false
var _blink_t: float = 0.0

func _init() -> void:
	custom_minimum_size = Vector2(92, 36)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_timer_state(remaining: float, limit: float, active: bool) -> void:
	time_left = clampf(remaining, 0.0, maxf(0.01, limit))
	max_time = maxf(0.01, limit)
	is_active = active
	queue_redraw()

func _process(delta: float) -> void:
	if is_active and time_left <= 5.0 and time_left > 0.0:
		_blink_t += delta * 9.0
		queue_redraw()
	elif _blink_t != 0.0:
		_blink_t = 0.0
		queue_redraw()

func _draw() -> void:
	var h := size.y
	var cx := 19.0
	var cy := h * 0.5 + 2.0
	var r := 13.0

	var urgent := is_active and time_left <= 5.0 and time_left > 0.0
	var pulse := (0.5 + 0.5 * sin(_blink_t)) if urgent else 0.0

	var accent: Color
	if not is_active:
		accent = ThemeHelper.COL_TEXT_DIM
	elif urgent:
		accent = Color("#FF2A54").lerp(Color("#FF99AA"), pulse * 0.45)
	elif time_left <= 9.0:
		accent = ThemeHelper.COL_AMBER
	else:
		accent = ThemeHelper.COL_CYAN

	# Urgent red pulsing pill background behind stopwatch + readout
	if urgent:
		var bg_rect := Rect2(Vector2(1, 2), Vector2(size.x - 2, h - 4))
		var flash_col := Color(0.95, 0.14, 0.28, 0.16 + pulse * 0.34)
		draw_rect(bg_rect, flash_col, true)
		draw_rect(bg_rect, Color(1.0, 0.22, 0.36, 0.45 + pulse * 0.55), false, 1.8)

	# Stopwatch top crown + side reset plunger
	var crown_col := accent if urgent else ThemeHelper.COL_BRASS
	draw_rect(Rect2(cx - 3.5, cy - r - 4.5, 7.0, 3.0), crown_col, true)
	draw_line(Vector2(cx, cy - r - 2.0), Vector2(cx, cy - r), crown_col, 2.0, true)
	# Side plunger at ~45 deg top-right
	var p_dir := Vector2(cos(-PI * 0.25), sin(-PI * 0.25))
	draw_line(Vector2(cx, cy) + p_dir * (r - 0.5), Vector2(cx, cy) + p_dir * (r + 3.5), crown_col, 2.2, true)

	# Dial background
	var dial_bg := Color(0.24, 0.04, 0.08, 0.96) if (urgent and pulse > 0.45) else Color(0.04, 0.08, 0.14, 0.96)
	draw_circle(Vector2(cx, cy), r, dial_bg)

	# Remaining-time progress arc around outer dial
	var frac := clampf(time_left / max_time, 0.0, 1.0) if is_active else 0.0
	if frac > 0.005:
		var start_ang := -PI * 0.5
		var end_ang := start_ang + TAU * frac
		draw_arc(Vector2(cx, cy), r - 2.2, start_ang, end_ang, 28, accent, 2.6, true)

	# Outer bezel ring
	draw_arc(Vector2(cx, cy), r, 0.0, TAU, 32, accent if urgent else Color(0.83, 0.64, 0.35, 0.85), 1.8, true)

	# 12 dial tick marks
	for i in range(12):
		var ang := (float(i) / 12.0) * TAU - PI * 0.5
		var inner_len := r - 4.2 if (i % 3 == 0) else r - 2.8
		var p1 := Vector2(cx + cos(ang) * inner_len, cy + sin(ang) * inner_len)
		var p2 := Vector2(cx + cos(ang) * (r - 1.2), cy + sin(ang) * (r - 1.2))
		draw_line(p1, p2, Color(0.85, 0.92, 0.96, 0.65 if i % 3 == 0 else 0.32), 1.2, true)

	# Animated rotating stopwatch hand (sweeps clockwise from 12 o'clock as time elapses!)
	var elapsed_frac := (1.0 - frac) if is_active else 0.0
	var hand_ang := -PI * 0.5 + TAU * elapsed_frac
	var hand_tip := Vector2(cx + cos(hand_ang) * (r - 3.6), cy + sin(hand_ang) * (r - 3.6))
	var hand_tail := Vector2(cx - cos(hand_ang) * 2.5, cy - sin(hand_ang) * 2.5)
	draw_line(hand_tail, hand_tip, accent, 2.0, true)
	draw_circle(Vector2(cx, cy), 2.0, accent)

	# Crisp digital seconds text next to stopwatch
	var font := ThemeHelper.get_button_font()
	if font == null:
		font = ThemeDB.fallback_font
	var txt := "%02ds" % int(ceil(time_left)) if is_active else "--s"
	var text_pos := Vector2(cx + r + 8.0, h * 0.5 + 6.5)
	draw_string(font, text_pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, accent)
