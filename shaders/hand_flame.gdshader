shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 core_color : source_color = vec4(1.0, 0.92, 0.36, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.40, 0.03, 1.0);
uniform vec4 edge_color : source_color = vec4(0.80, 0.12, 0.01, 1.0);
uniform float emission_boost : hint_range(0.5, 4.0) = 1.08;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 2; i++) {
		v += a * noise2(p);
		p *= 2.1;
		a *= 0.5;
	}
	return v;
}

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
	// UV.y = 0 at top, 1 at bottom -> flip so y = 0 base, 1 tip
	float x = (UV.x - 0.5) * 2.0;
	float y = 1.0 - UV.y;

	// Rounded roaring teardrop curl with heavy organic FBM flame displacement (no straight triangle edges)
	float n1 = fbm(vec2(x * 2.2 + TIME * 0.4, y * 2.8 - TIME * 4.4));
	float n2 = fbm(vec2(x * 4.5 - TIME * 0.8, y * 4.2 - TIME * 5.8));
	float curl = (n1 - 0.5) * (0.35 + 0.95 * y) + sin(y * 9.0 - TIME * 7.5) * 0.14 * y;
	float base_belly = sin(clamp(y, 0.0, 1.0) * 3.14159);
	float half_w = mix(0.62, 0.12, y * y) * (0.55 + 0.55 * base_belly);

	float dist = abs(x + curl) / max(0.06, half_w);
	float body = 1.0 - smoothstep(0.45, 1.05, dist + (n2 - 0.45) * 0.72 * (0.3 + y));
	// Keep base softly rounded & tip flickering into tongues
	float vert = smoothstep(0.0, 0.22, y) * (1.0 - smoothstep(0.55, 0.98, y + (n2 - 0.5) * 0.35));
	float flame = clamp(body * vert * (0.85 + 0.55 * n1), 0.0, 1.0);

	// Inverted color ramp matching real/comic fire: blazing bright yellow core at bottom-center, deep orange-red outer wisps
	float heat = clamp(flame * (1.15 - y * 0.52), 0.0, 1.0);
	vec3 col = edge_color.rgb;
	col = mix(col, mid_color.rgb, smoothstep(0.18, 0.40, heat));
	col = mix(col, core_color.rgb, smoothstep(0.56, 0.78, heat));

	float alpha = smoothstep(0.16, 0.34, flame) * COLOR.a;
	ALBEDO = col * emission_boost;
	ALPHA = alpha;
}
