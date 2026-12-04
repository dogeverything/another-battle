shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.018, 0.095, 0.210, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.038, 0.185, 0.320, 1.0);
uniform vec4 grid_color : source_color = vec4(0.28, 0.78, 0.88, 1.0);
uniform float wave_speed = 0.95;
uniform float wave_height = 0.032;
uniform float grid_opacity = 0.20;
uniform float is_enemy_tint = 0.0;

varying vec2 v_uv;
varying float v_wave;

void vertex() {
	v_uv = UV;
	float t = TIME * wave_speed;
	float w1 = sin(VERTEX.x * 1.25 + t * 1.05) * cos(VERTEX.z * 1.05 - t * 0.85);
	float w2 = sin((VERTEX.x - VERTEX.z) * 1.8 + t * 1.35) * 0.35;
	float h = (w1 + w2) * wave_height;
	float edge_x = smoothstep(0.0, 0.08, UV.x) * smoothstep(0.0, 0.08, 1.0 - UV.x);
	float edge_y = smoothstep(0.0, 0.08, UV.y) * smoothstep(0.0, 0.08, 1.0 - UV.y);
	VERTEX.y += h * edge_x * edge_y;
	v_wave = h;
}

void fragment() {
	// Subtle checkerboard tone for crisp 10x10 tactical readability
	vec2 cell_idx = floor(v_uv * 10.0);
	float checker = mod(cell_idx.x + cell_idx.y, 2.0);
	float checker_tint = mix(0.94, 1.04, checker);

	// Clean deep ocean gradient driven gently by wave height (unified color for both boards)
	vec3 base_col = mix(deep_color.rgb, shallow_color.rgb, clamp(v_wave * 9.0 + 0.45, 0.0, 1.0)) * checker_tint;

	// Crisp, understated 10x10 coordinate grid lines
	vec2 g = fract(v_uv * 10.0);
	float line_x = 1.0 - smoothstep(0.0, 0.022, min(g.x, 1.0 - g.x));
	float line_y = 1.0 - smoothstep(0.0, 0.022, min(g.y, 1.0 - g.y));
	float grid_mask = max(line_x, line_y);

	vec3 final_col = mix(base_col, grid_color.rgb, grid_mask * grid_opacity);

	ALBEDO = final_col;
	METALLIC = 0.06;
	ROUGHNESS = 0.24;
	SPECULAR = 0.48;
	EMISSION = grid_color.rgb * (grid_mask * grid_opacity * 0.18);
}
