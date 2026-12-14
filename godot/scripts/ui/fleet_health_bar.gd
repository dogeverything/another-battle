class_name FleetHealthBar
extends Control

const MAX_HP_DEFAULT := 22

var max_hp: int = MAX_HP_DEFAULT
var is_enemy: bool = false

var _target_hp: int = MAX_HP_DEFAULT
var _current_hp: float = float(MAX_HP_DEFAULT)
var _trail_hp: float = float(MAX_HP_DEFAULT)
var _initialized: bool = false

var _shake_time: float = 0.0
var _pulse_phase: float = 0.0
var _hp_tween: Tween = null
var _trail_tween: Tween = null

func _init() -> void:
	custom_minimum_size = Vector2(208, 20)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func configure(enemy_side: bool, max_value: int = MAX_HP_DEFAULT) -> void:
	is_enemy = enemy_side
	max_hp = maxi(1, max_value)
	if not _initialized:
		_target_hp = max_hp
		_current_hp = float(max_hp)
		_trail_hp = float(max_hp)
	queue_redraw()

func set_hp(new_hp: int, immediate: bool = false) -> void:
	var clamped := clampi(new_hp, 0, max_hp)
	if not _initialized or immediate:
		_initialized = true
		_kill_tweens()
		_target_hp = clamped
		_current_hp = float(clamped)
		_trail_hp = float(clamped)
		_shake_time = 0.0
		set_process(_is_critical())
		queue_redraw()
		return

	if clamped == _target_hp:
		return

	var took_damage := clamped < _target_hp
	_target_hp = clamped
	_kill_tweens()

	if took_damage:
		_shake_time = 0.24
		if _trail_hp < _current_hp:
			_trail_hp = _current_hp

		_hp_tween = create_tween()
		_hp_tween.tween_method(_set_current_hp, _current_hp, float(clamped), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		_trail_tween = create_tween()
		_trail_tween.tween_interval(0.16)
		_trail_tween.tween_method(_set_trail_hp, _trail_hp, float(clamped), 0.50).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_hp_tween = create_tween()
		_hp_tween.tween_method(_set_current_hp, _current_hp, float(clamped), 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_trail_hp = float(clamped)

	set_process(true)
	queue_redraw()

func _set_current_hp(v: float) -> void:
	_current_hp = v
	queue_redraw()

func _set_trail_hp(v: float) -> void:
	_trail_hp = v
	queue_redraw()

func _kill_tweens() -> void:
	if _hp_tween != null and _hp_tween.is_valid():
		_hp_tween.kill()
	if _trail_tween != null and _trail_tween.is_valid():
		_trail_tween.kill()

func _is_critical() -> bool:
	return _target_hp > 0 and float(_target_hp) / float(max_hp) <= 0.25

func _process(delta: float) -> void:
	var needs_redraw := false
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		needs_redraw = true
	if _is_critical():
		_pulse_phase += delta * 7.5
		needs_redraw = true
	else:
		_pulse_phase = 0.0

	if needs_redraw:
		queue_redraw()
	elif (_hp_tween == null or not _hp_tween.is_valid()) and (_trail_tween == null or not _trail_tween.is_valid()):
		set_process(false)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 12.0 or h < 8.0:
		return

	# Subtle mechanical recoil when hit
	var shake_off := Vector2.ZERO
	if _shake_time > 0.0:
		var amp := (_shake_time / 0.24) * 2.4
		shake_off = Vector2(sin(_shake_time * 95.0) * amp, cos(_shake_time * 75.0) * amp * 0.45)

	var outer := Rect2(shake_off, Vector2(w, h))
	# Outer dark armored housing
	draw_rect(outer, Color(0.05, 0.08, 0.11, 0.96), true)
	# Recessed gunmetal trough
	var pad := 2.0
	var inner := Rect2(outer.position + Vector2(pad, pad), Vector2(maxf(0.0, w - pad * 2.0), maxf(0.0, h - pad * 2.0)))
	draw_rect(inner, Color(0.08, 0.12, 0.16, 0.95), true)
	# Subtle recessed top shadow inside trough
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, 3.0)), Color(0.0, 0.0, 0.0, 0.38), true)

	var hp_ratio := clampf(_current_hp / float(max_hp), 0.0, 1.0)
	var trail_ratio := clampf(_trail_hp / float(max_hp), 0.0, 1.0)

	# 1. Delayed damage trail bar (glowing amber/white melt-down)
	if trail_ratio > hp_ratio + 0.002:
		var trail_w := inner.size.x * trail_ratio
		var trail_x := inner.position.x + (inner.size.x - trail_w if is_enemy else 0.0)
		var trail_rect := Rect2(Vector2(trail_x, inner.position.y), Vector2(trail_w, inner.size.y))
		draw_rect(trail_rect, Color(0.95, 0.72, 0.34, 0.92), true)

	# 2. Primary armored HP fill
	if hp_ratio > 0.001:
		var fill_col := _get_fill_color(hp_ratio)
		var fill_w := inner.size.x * hp_ratio
		var fill_x := inner.position.x + (inner.size.x - fill_w if is_enemy else 0.0)
		var fill_rect := Rect2(Vector2(fill_x, inner.position.y), Vector2(fill_w, inner.size.y))
		draw_rect(fill_rect, fill_col, true)

		# Brushed metallic upper sheen
		var sheen_rect := Rect2(fill_rect.position, Vector2(fill_rect.size.x, fill_rect.size.y * 0.42))
		draw_rect(sheen_rect, Color(1.0, 1.0, 1.0, 0.16), true)

		# Lower bevel shadow inside bar
		var shade_rect := Rect2(Vector2(fill_rect.position.x, fill_rect.end.y - 3.0), Vector2(fill_rect.size.x, 3.0))
		draw_rect(shade_rect, Color(0.0, 0.0, 0.0, 0.28), true)

		# Crisp bright leading edge cap
		var edge_x := fill_rect.position.x if is_enemy else maxf(fill_rect.position.x, fill_rect.end.x - 2.0)
		draw_rect(Rect2(Vector2(edge_x, fill_rect.position.y), Vector2(minf(2.0, fill_rect.size.x), fill_rect.size.y)), Color(1.0, 1.0, 1.0, 0.55), true)

	# 3. Armored compartment segment ticks (11 segments = 2 cells each)
	var segments := 11
	for i in range(1, segments):
		var tx := inner.position.x + inner.size.x * (float(i) / float(segments))
		draw_line(Vector2(tx, inner.position.y), Vector2(tx, inner.end.y), Color(0.04, 0.07, 0.10, 0.52), 1.0)

	# 4. Crisp steel bevel border (light top/left, dark bottom/right)
	var crit_pulse := 0.5 + 0.5 * sin(_pulse_phase) if _is_critical() else 0.0
	var border_top := Color(0.42, 0.52, 0.62, 0.85).lerp(Color(0.95, 0.36, 0.36, 0.95), crit_pulse * 0.65)
	var border_bot := Color(0.18, 0.24, 0.30, 0.95)
	draw_line(outer.position, Vector2(outer.end.x, outer.position.y), border_top, 1.5)
	draw_line(outer.position, Vector2(outer.position.x, outer.end.y), border_top, 1.5)
	draw_line(Vector2(outer.position.x, outer.end.y), outer.end, border_bot, 1.5)
	draw_line(Vector2(outer.end.x, outer.position.y), outer.end, border_bot, 1.5)

func _get_fill_color(ratio: float) -> Color:
	var pulse := 0.5 + 0.5 * sin(_pulse_phase) if _is_critical() else 0.0
	if is_enemy:
		var base := Color("#B83E44")
		if ratio <= 0.25:
			return base.lerp(Color("#EB5E4B"), 0.35 + pulse * 0.45)
		return base
	else:
		if ratio > 0.50:
			return Color("#4B94AA")
		elif ratio > 0.25:
			return Color("#D48F32")
		else:
			return Color("#C4454A").lerp(Color("#F06458"), pulse * 0.55)
