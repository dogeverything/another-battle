shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 fog_color : source_color = vec4(0.62, 0.72, 0.84, 0.88);
uniform float opacity : hint_range(0.0, 1.0) = 0.88;

void fragment() {
	float t = TIME * 0.35;
	vec2 uv = UV;
	float n1 = sin(uv.x * 12.0 + t * 1.4) * cos(uv.y * 10.0 - t * 1.1);
	float n2 = sin((uv.x + uv.y) * 18.0 - t * 1.8) * 0.5;
	float swirl = clamp((n1 + n2) * 0.25 + 0.72, 0.45, 1.0);
	float edge = smoothstep(0.0, 0.08, uv.x) * smoothstep(0.0, 0.08, 1.0 - uv.x)
		* smoothstep(0.0, 0.08, uv.y) * smoothstep(0.0, 0.08, 1.0 - uv.y);
	ALBEDO = mix(fog_color.rgb * 0.78, fog_color.rgb * 1.12, swirl);
	ALPHA = clamp(swirl * opacity * edge, 0.0, 0.94);
}
