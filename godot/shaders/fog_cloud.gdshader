shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 core_color : source_color = vec4(0.87, 0.92, 0.96, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.45, 0.56, 0.68, 1.0);
uniform vec4 rim_shadow_color : source_color = vec4(0.24, 0.33, 0.44, 1.0);
uniform float density : hint_range(0.0, 1.0) = 1.0;
uniform float is_spill_layer : hint_range(0.0, 1.0) = 0.0;
uniform float base_opacity : hint_range(0.0, 1.0) = 1.0;
uniform float max_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float noise_scale = 3.4;
uniform float layer_seed = 0.0;
uniform vec2 scroll_dir = vec2(0.035, -0.025);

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
		p = p * 2.02 + vec2(11.3, 7.9);
		amp *= 0.5;
	}
	return v;
}

void vertex() {
	v_uv = UV;
	float t = TIME * 0.55 + layer_seed * 2.7;
	float swirl = sin(VERTEX.x * 0.8 + t) * cos(VERTEX.z * 0.75 - t * 0.8);
	vec2 d = abs(UV - vec2(0.5)) * 2.0;
	float edge_norm = max(d.x, d.y);

	if (is_spill_layer > 0.5) {
		// Spill layer gently curls up slightly at the rim then cascades DOWN over the lip of the basin like heavy dry-ice smoke!
		float lip = smoothstep(0.76, 0.88, edge_norm) * (1.0 - smoothstep(0.88, 1.0, edge_norm));
		float cascade_down = smoothstep(0.86, 1.0, edge_norm);
		VERTEX.y += swirl * 0.055 * (1.0 - cascade_down) + lip * 0.045 - cascade_down * 0.16;
	} else {
		// Inside-cup layers stay snugly nestled inside the wooden walls with soft rolling surface waves
		float wall_clamp = 1.0 - smoothstep(0.86, 1.0, edge_norm);
		VERTEX.y += swirl * 0.045 * wall_clamp;
	}
}

void fragment() {
	vec2 uv = v_uv;
	vec2 from_c = uv - vec2(0.5);
	float dist_c = length(from_c);

	// Slow heavy liquid-smoke swirl; spill layer drifts gently outward over the rim
	vec2 outward = (dist_c > 0.001 && is_spill_layer > 0.5) ? (from_c / dist_c) * (-TIME * 0.065) : vec2(0.0);
	vec2 p = uv * noise_scale + vec2(layer_seed * 6.7, layer_seed * 3.9) + scroll_dir * TIME + outward;

	vec2 warp = vec2(
		fbm(p + vec2(1.7, 9.2) - scroll_dir * TIME * 0.35),
		fbm(p + vec2(8.3, 2.8) + scroll_dir * TIME * 0.25)
	);
	float cloud = fbm(p + (warp - 0.5) * 1.65);
	float puff = smoothstep(0.18, 0.82, cloud);

	float dist_edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	vec3 col = mix(shadow_color.rgb, core_color.rgb, puff);

	float alpha = 1.0;
	if (is_spill_layer > 0.5) {
		// Delicate wispy smoke tongues spilling gently over the rim (11.4 wide vs 10.0 basin -> rim sits around dist_edge = 0.06)
		float spill_wisps = smoothstep(0.005, 0.095, dist_edge + (cloud - 0.50) * 0.075);
		float crest = smoothstep(0.24, 0.76, cloud);
		alpha = crest * spill_wisps * max_alpha;
	} else {
		// Contained inside the 10x10 cup walls: subtle wall-contact shadow right along the inner frame!
		float wall_ao = 1.0 - smoothstep(0.0, 0.085, dist_edge);
		col = mix(col, rim_shadow_color.rgb, wall_ao * 0.58);
		float tight_fit = smoothstep(0.0, 0.012, dist_edge);
		float layer_a = mix(smoothstep(0.20, 0.72, cloud + 0.12), 1.0, base_opacity);
		alpha = layer_a * tight_fit * max_alpha;
	}

	ALBEDO = col;
	ALPHA = clamp(alpha * density, 0.0, 1.0);
}
