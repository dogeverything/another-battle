shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 core_color : source_color = vec4(0.86, 0.92, 0.97, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.42, 0.56, 0.70, 1.0);
uniform vec4 frost_glow : source_color = vec4(0.55, 0.84, 0.98, 1.0);
uniform float density : hint_range(0.0, 1.0) = 1.0;
uniform float base_opacity : hint_range(0.0, 1.0) = 1.0;
uniform float max_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float noise_scale = 3.6;
uniform float layer_seed = 0.0;
uniform vec2 scroll_dir = vec2(0.06, -0.04);

varying vec2 v_uv;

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

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.52;
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p = p * 2.04 + vec2(13.7, 9.2);
		amp *= 0.5;
	}
	return v;
}

void vertex() {
	v_uv = UV;
	float t = TIME * 0.65 + layer_seed * 3.1;
	float billow = sin(VERTEX.x * 0.65 + t) * cos(VERTEX.z * 0.6 - t * 0.85);
	// Dome profile: thicker in center, gently tapering down as mist spills over the rim
	vec2 d = abs(UV - vec2(0.5)) * 2.0;
	float rim_drop = smoothstep(0.75, 1.0, max(d.x, d.y));
	VERTEX.y += billow * 0.16 * (1.0 - rim_drop) - rim_drop * 0.35;
}

void fragment() {
	vec2 uv = v_uv;
	vec2 from_center = uv - vec2(0.5);
	float dist_c = length(from_center);
	// Subtle outward radial spill motion from center toward the edges
	vec2 radial_spill = (dist_c > 0.001) ? (from_center / dist_c) * (-TIME * 0.085) : vec2(0.0);

	vec2 p = uv * noise_scale + vec2(layer_seed * 7.3, layer_seed * 4.1) + scroll_dir * TIME + radial_spill;

	// Domain-warped FBM for organic billowing Arctic mist wisps
	vec2 warp = vec2(
		fbm(p + vec2(1.7, 9.2) - scroll_dir * TIME * 0.4),
		fbm(p + vec2(8.3, 2.8) + scroll_dir * TIME * 0.3)
	);
	float cloud = fbm(p + (warp - 0.5) * 1.5);

	// Plane is ~12.4 wide vs 10.0 basin -> inner 0.10..0.90 covers 100% of A1-J10;
	// outer 0.00..0.10 & 0.90..1.00 thins out organically with wispy cloud tongues!
	float dist_edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float wispy_edge = smoothstep(0.01, 0.115, dist_edge + (cloud - 0.48) * 0.09);
	// Guarantee the inner 10x10 basin (dist_edge >= 0.095) is 100% solid on base layer
	float core_solid = smoothstep(0.085, 0.105, dist_edge);

	float center_glow = clamp(1.0 - dist_c * 1.4, 0.0, 1.0) * 0.22;
	float puff = smoothstep(0.18, 0.80, cloud);
	vec3 col = mix(shadow_color.rgb, core_color.rgb, puff);
	col = mix(col, frost_glow.rgb, center_glow * (1.0 - puff * 0.45));

	// Dense opaque core inside 10x10, soft wispy thinning mist spilling outside
	float base_alpha = mix(wispy_edge * (0.55 + puff * 0.45), 1.0, core_solid);
	float upper_alpha = smoothstep(0.16, 0.65, cloud + 0.12) * wispy_edge;
	float final_alpha = mix(upper_alpha, base_alpha, base_opacity) * max_alpha * density;

	ALBEDO = col;
	ALPHA = clamp(final_alpha, 0.0, 1.0);
}
