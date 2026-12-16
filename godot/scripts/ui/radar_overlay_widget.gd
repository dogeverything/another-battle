class_name RadarOverlayWidget
extends Control

var _angle: float = 0.0
var _blips: Array[Vector2] = [
	Vector2(0.42, -0.35),
	Vector2(-0.52, 0.24),
	Vector2(0.18, 0.56),
	Vector2(-0.28, -0.48),
	Vector2(0.62, 0.14)
]

func _init() -> void:
	custom_minimum_size = Vector2(96, 96)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_angle = fmod(_angle + delta * 1.35, TAU)
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 6.0
	if r <= 2.0:
		return

	# Translucent dark radar disc
	draw_circle(c, r + 4.0, Color(0.03, 0.07, 0.13, 0.72))
	draw_arc(c, r + 4.0, 0.0, TAU, 48, Color(0.83, 0.64, 0.35, 0.65), 2.0, true)

	# Concentric range rings
	for frac in [0.33, 0.66, 1.0]:
		draw_arc(c, r * frac, 0.0, TAU, 40, Color(0.0, 0.92, 0.85, 0.22), 1.2, true)

	# Crosshairs
	draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), Color(0.0, 0.92, 0.85, 0.2), 1.0, true)
	draw_line(c + Vector2(0, -r), c + Vector2(0, r), Color(0.0, 0.92, 0.85, 0.2), 1.0, true)

	# Sweep trail wedges
	for i in range(14):
		var a0 := _angle - float(i) * 0.055
		var a1 := a0 - 0.055
		var alpha := (1.0 - float(i) / 14.0) * 0.26
		var pts := PackedVector2Array([
			c,
			c + Vector2(cos(a0), sin(a0)) * r,
			c + Vector2(cos(a1), sin(a1)) * r
		])
		draw_colored_polygon(pts, Color(0.0, 0.96, 0.84, alpha))

	# Bright leading sweep beam
	draw_line(c, c + Vector2(cos(_angle), sin(_angle)) * r, Color(0.3, 1.0, 0.92, 0.92), 2.0, true)

	# Pulsing target blips that brighten when swept
	for b in _blips:
		var pos := c + b * r
		var b_ang := fmod(atan2(b.y, b.x) + TAU, TAU)
		var diff := fmod(_angle - b_ang + TAU, TAU)
		var glow := clampf(1.0 - diff / 1.9, 0.18, 1.0)
		var col := Color(1.0, 0.42, 0.36, glow) if b.x > 0.0 else Color(0.0, 0.96, 0.84, glow)
		draw_circle(pos, 3.0 + glow * 2.2, col)
		if glow > 0.65:
			draw_arc(pos, 6.0 + (1.0 - glow) * 14.0, 0.0, TAU, 16, Color(col.r, col.g, col.b, glow * 0.6), 1.2, true)
