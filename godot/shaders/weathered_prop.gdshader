shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.76, 0.58, 0.30, 1.0);
uniform vec4 patina_color : source_color = vec4(0.24, 0.22, 0.16, 1.0);
uniform vec4 dust_color : source_color = vec4(0.58, 0.54, 0.46, 1.0);
uniform float metallic_val : hint_range(0.0, 1.0) = 0.72;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.48;
uniform float wear_strength : hint_range(0.0, 1.0) = 0.38;
uniform float dust_strength : hint_range(0.0, 1.0) = 0.28;

varying vec3 v_world_pos;
varying vec3 v_world_norm;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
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
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(v_world_norm);
	vec2 uv = (an.y > 0.6) ? v_world_pos.xz : ((an.x > 0.5) ? v_world_pos.zy : v_world_pos.xy);

	// Tarnish / aged blotches + fine micro-scratches
	float blotch = vnoise(uv * 3.8) * 0.65 + vnoise(uv * 11.5) * 0.35;
	float scratch = smoothstep(0.76, 0.96, vnoise(vec2(uv.x * 26.0, uv.y * 4.5)));
	float grime = clamp(blotch * wear_strength, 0.0, 0.85);

	// Subtle settled dust on upward-facing surfaces
	float up_mask = smoothstep(0.45, 0.92, v_world_norm.y);
	float dust = up_mask * (0.45 + vnoise(uv * 9.0) * 0.55) * dust_strength;

	vec3 col = mix(base_color.rgb, patina_color.rgb, grime * 0.62);
	col = mix(col, base_color.rgb * 1.18, scratch * 0.25);
	col = mix(col, dust_color.rgb, dust * 0.45);

	ALBEDO = clamp(col, 0.0, 1.0);
	METALLIC = clamp(metallic_val * (1.0 - grime * 0.45 - dust * 0.65), 0.02, 0.88);
	ROUGHNESS = clamp(roughness_val + grime * 0.32 + dust * 0.35 - scratch * 0.14, 0.24, 0.96);
	SPECULAR = 0.42;
}
