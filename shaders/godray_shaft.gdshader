shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform vec4 beam_color : source_color = vec4(0.45, 0.64, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 2.0) = 0.24;

void fragment() {
	float horiz = pow(sin(clamp(UV.x, 0.0, 1.0) * 3.14159265), 2.2);
	float vert = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.12, UV.y);
	float shimmer = 0.88 + 0.12 * sin(TIME * 0.7 + UV.x * 6.0);
	float grazing = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.65);
	float alpha = horiz * vert * shimmer * grazing;
	ALBEDO = beam_color.rgb * intensity;
	ALPHA = alpha;
}
