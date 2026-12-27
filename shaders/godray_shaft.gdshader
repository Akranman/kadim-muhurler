shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform vec4 beam_color : source_color = vec4(0.68, 0.80, 0.98, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 0.11;

void fragment() {
	float horiz = pow(sin(clamp(UV.x, 0.0, 1.0) * 3.14159265), 2.5);
	float vert = smoothstep(0.0, 0.20, UV.y) * smoothstep(1.0, 0.14, UV.y);
	float shimmer = 0.90 + 0.10 * sin(TIME * 0.6 + UV.x * 5.0);
	float grazing = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.75);
	float alpha = horiz * vert * shimmer * grazing;
	ALBEDO = beam_color.rgb * intensity;
	ALPHA = alpha;
}
