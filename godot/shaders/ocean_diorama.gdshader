shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.014, 0.082, 0.195, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.036, 0.190, 0.330, 1.0);
uniform vec4 fresnel_color : source_color = vec4(0.16, 0.42, 0.58, 1.0);
uniform vec4 grid_color : source_color = vec4(0.28, 0.80, 0.90, 1.0);
uniform float wave_speed = 0.95;
uniform float wave_height = 0.030;
uniform float grid_opacity = 0.20;
uniform float is_enemy_tint = 0.0;

varying vec3 v_world_pos;
varying float v_wave;

void vertex() {
	float t = TIME * wave_speed;
	float w1 = sin(VERTEX.x * 1.25 + t * 1.05) * cos(VERTEX.z * 1.05 - t * 0.85);
	float w2 = sin((VERTEX.x - VERTEX.z) * 1.85 + t * 1.35) * 0.35;
	float h = (w1 + w2) * wave_height;
	float edge_x = smoothstep(0.0, 0.08, UV.x) * smoothstep(0.0, 0.08, 1.0 - UV.x);
	float edge_y = smoothstep(0.0, 0.08, UV.y) * smoothstep(0.0, 0.08, 1.0 - UV.y);
	VERTEX.y += h * edge_x * edge_y;
	v_wave = h;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed;
	vec2 wp = v_world_pos.xz;

	// Analytical multi-directional micro-wave slope for realistic glinting water reflections
	float d1 = cos(wp.x * 2.4 + wp.y * 1.1 + t * 1.45);
	float d2 = cos(wp.x * -1.7 + wp.y * 2.8 - t * 1.20);
	float d3 = cos(wp.x * 4.2 - wp.y * 3.5 + t * 1.95) * 0.45;
	float d4 = cos(wp.x * 3.1 + wp.y * 4.6 - t * 1.65) * 0.35;

	float slope_x = (d1 * 2.4 - d2 * 1.7 + d3 * 4.2 + d4 * 3.1) * 0.022;
	float slope_z = (d1 * 1.1 + d2 * 2.8 - d3 * 3.5 + d4 * 4.6) * 0.022;
	vec3 world_n = normalize(vec3(-slope_x, 1.0, -slope_z));
	vec3 view_n = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
	NORMAL = view_n;

	// Subtle checkerboard tone for effortless 10x10 tactical cell reading
	vec2 cell_idx = floor(UV * 10.0);
	float checker = mod(cell_idx.x + cell_idx.y, 2.0);
	float checker_tint = mix(0.94, 1.04, checker);

	// Basin depth vignette: vibrant deep sapphire in the center, clear teal near walls
	float edge_d = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float depth_mix = clamp(v_wave * 8.5 + 0.44 + (1.0 - smoothstep(0.0, 0.22, edge_d)) * 0.24, 0.0, 1.0);
	vec3 deep = mix(deep_color.rgb, vec3(0.042, 0.072, 0.195), is_enemy_tint * 0.35);
	vec3 shallow = mix(shallow_color.rgb, vec3(0.088, 0.165, 0.310), is_enemy_tint * 0.35);
	vec3 base_col = mix(deep, shallow, depth_mix) * checker_tint;

	// Subtle Fresnel sky/lamp reflection at grazing angles
	float fresnel = pow(1.0 - clamp(dot(view_n, VIEW), 0.0, 1.0), 3.2);
	base_col = mix(base_col, fresnel_color.rgb, fresnel * 0.24);

	// Crisp screen-space anti-aliased 10x10 coordinate grid lines (zero shimmering even at 2x MSAA)
	vec2 grid_uv = UV * 10.0;
	vec2 g = fract(grid_uv);
	vec2 g_edge = min(g, 1.0 - g);
	vec2 fw = max(fwidth(grid_uv) * 1.15, vec2(0.016));
	float line_x = 1.0 - smoothstep(0.0, fw.x, g_edge.x);
	float line_y = 1.0 - smoothstep(0.0, fw.y, g_edge.y);
	float grid_mask = max(line_x, line_y);
	vec3 eff_grid = mix(grid_color.rgb, vec3(0.96, 0.54, 0.46), is_enemy_tint * 0.32);

	vec3 final_col = mix(base_col, eff_grid, grid_mask * grid_opacity);

	ALBEDO = final_col;
	METALLIC = 0.03;
	ROUGHNESS = 0.32;
	SPECULAR = 0.38;
	EMISSION = eff_grid * (grid_mask * grid_opacity * 0.20);
}
