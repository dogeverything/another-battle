shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.62, 0.69, 0.76, 1.0);
uniform float metallic_val : hint_range(0.0, 1.0) = 0.42;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.72;
uniform float panel_scale = 3.2;
uniform float weather_strength = 0.22;
uniform float is_deck = 0.0;

varying vec3 v_local_pos;
varying vec3 v_local_norm;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_local_pos = VERTEX;
	v_local_norm = abs(NORMAL);
}

void fragment() {
	// Triplanar coordinates for crisp welded naval steel panels without UV stretching
	vec2 uv = (v_local_norm.y > 0.65) ? v_local_pos.xz : ((v_local_norm.x > 0.5) ? v_local_pos.zy : v_local_pos.xy);
	vec2 p = uv * panel_scale;

	// Welded steel plate seams
	vec2 cell = fract(p);
	float seam_x = 1.0 - smoothstep(0.0, 0.045, min(cell.x, 1.0 - cell.x));
	float seam_y = 1.0 - smoothstep(0.0, 0.045, min(cell.y, 1.0 - cell.y));
	float seam = max(seam_x, seam_y);

	// Subtle per-plate tonal variation, fine brushed steel grain & battle-worn grime/streaks
	float plate_var = (hash21(floor(p)) - 0.5) * 0.11;
	float micro_grit = (value_noise(uv * 30.0) - 0.5) * 0.12;
	float grime = (value_noise(uv * 7.5) * 0.65 + value_noise(uv * 18.0) * 0.35) * (weather_strength * 1.45);
	float salt_streak = smoothstep(0.68, 0.95, value_noise(vec2(uv.x * 16.0, uv.y * 3.2))) * 0.16;

	// Waterline salt & rust darkening near bottom of hull
	float waterline = 1.0 - smoothstep(0.0, 0.25, v_local_pos.y);
	vec3 rust_tint = vec3(0.24, 0.13, 0.09);

	vec3 col = base_color.rgb * (1.0 + plate_var + micro_grit - grime * 0.52);
	col *= mix(1.0, 0.70, seam * 0.75);
	col = mix(col, rust_tint, clamp(waterline * 0.34 + salt_streak * 0.45, 0.0, 0.55) * (1.0 - is_deck));

	// Anti-skid deck wear streaks & soot dust
	if (is_deck > 0.5) {
		float grit = value_noise(uv * 52.0);
		col *= mix(0.84, 1.06, grit);
	}

	ALBEDO = clamp(col, 0.0, 1.0);
	METALLIC = clamp(metallic_val - grime * 0.24 - is_deck * 0.22, 0.04, 0.88);
	ROUGHNESS = clamp(roughness_val + grime * 0.26 + seam * 0.18 + is_deck * 0.14, 0.40, 0.97);
	SPECULAR = 0.38;
}
