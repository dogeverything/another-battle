shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 hull_color : source_color = vec4(0.11, 0.12, 0.16, 1.0);
uniform vec4 crack_outer : source_color = vec4(0.68, 0.22, 1.0, 1.0);
uniform vec4 crack_core : source_color = vec4(0.96, 0.72, 1.0, 1.0);
uniform float crack_scale = 3.2;
uniform float crack_width = 0.085;

varying vec3 v_local_pos;
varying vec3 v_local_norm;

vec2 hash22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// Voronoi edge distance (F2 - F1) produces sharp branching crystal/armor cracks
float voronoi_crack(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	float f1 = 8.0;
	float f2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(n + g);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < f1) {
				f2 = f1;
				f1 = d;
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return sqrt(f2) - sqrt(f1);
}

void vertex() {
	v_local_pos = VERTEX;
	v_local_norm = abs(NORMAL);
}

void fragment() {
	// Triplanar mapping so cracks wrap cleanly over hull sides, bow, deck and bridge
	vec2 uv = (v_local_norm.y > 0.65) ? v_local_pos.xz : ((v_local_norm.x > 0.5) ? v_local_pos.zy : v_local_pos.xy);
	// Slight coordinate warp makes cracks look jagged & organic instead of straight polygons
	vec2 warp = (hash22(floor(uv * 9.0)) - 0.5) * 0.06;
	float edge_d = voronoi_crack(uv * crack_scale + warp);

	// Pulsing inner phantom energy breathing through the fissures
	float pulse = 0.80 + sin(TIME * 2.6 + v_local_pos.x * 2.2) * 0.20;

	// Sharp glowing core inside crack + soft violet halo bleeding along scorched crack edges
	float core_mask = 1.0 - smoothstep(0.0, crack_width * 0.45, edge_d);
	float halo_mask = 1.0 - smoothstep(0.0, crack_width * 1.85, edge_d);
	float scorch_mask = 1.0 - smoothstep(crack_width, crack_width * 3.2, edge_d);

	// Subtle ghostly violet Fresnel edge rim
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);

	// Dark weathered obsidian armor outside the cracks
	float grain = (fract(sin(dot(floor(uv * 18.0), vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.06;
	vec3 armor = hull_color.rgb * (1.0 + grain) * mix(1.0, 0.55, scorch_mask * 0.65);

	vec3 glow_col = mix(crack_outer.rgb, crack_core.rgb, core_mask);
	ALBEDO = mix(armor, glow_col, halo_mask * 0.85);
	METALLIC = mix(0.45, 0.08, halo_mask);
	ROUGHNESS = mix(0.74, 0.20, halo_mask);
	EMISSION = (crack_outer.rgb * halo_mask * 1.45 + crack_core.rgb * core_mask * 2.8 + crack_outer.rgb * fresnel * 0.55) * pulse;
}
