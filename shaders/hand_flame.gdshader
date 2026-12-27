shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform sampler2D flame_tex : filter_linear_mipmap;
uniform vec4 core_color : source_color = vec4(1.0, 0.86, 0.25, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.38, 0.02, 1.0);
uniform vec4 edge_color : source_color = vec4(0.72, 0.09, 0.0, 1.0);
uniform float emission_boost : hint_range(0.5, 2.5) = 1.04;

void vertex() {
	mat4 mat_world = mat4(
		normalize(INV_VIEW_MATRIX[0]) * length(MODEL_MATRIX[0]),
		normalize(INV_VIEW_MATRIX[1]) * length(MODEL_MATRIX[1]),
		normalize(INV_VIEW_MATRIX[2]) * length(MODEL_MATRIX[2]),
		MODEL_MATRIX[3]
	);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat_world;
}

void fragment() {
	float tip_weight = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.35);
	float sway = sin((1.0 - UV.y) * 8.0 - TIME * 7.5 + COLOR.r * 6.28) * 0.055 * tip_weight;
	vec2 f_uv = clamp(vec2(UV.x + sway, UV.y), vec2(0.01), vec2(0.99));

	vec4 f = texture(flame_tex, f_uv);
	// Crisp stepped cel cutout from SDF alpha channel
	float outer_a = smoothstep(0.42, 0.50, f.a);
	float rim_m = smoothstep(0.32, 0.48, f.b);
	float mid_m = smoothstep(0.26, 0.56, f.g);
	float core_m = smoothstep(0.64, 0.88, f.r);

	vec3 dark_rim = vec3(0.51, 0.06, 0.0) * (1.0 - smoothstep(0.0, 0.5, mid_m)) + edge_color.rgb * 0.30;
	vec3 col = mix(dark_rim, edge_color.rgb, rim_m);
	col = mix(col, mid_color.rgb, mid_m);
	col = mix(col, core_color.rgb, core_m);

	ALBEDO = min(col * emission_boost, vec3(1.15));
	ALPHA = outer_a * COLOR.a;
}
