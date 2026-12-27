shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform vec4 primary_color : source_color = vec4(0.22, 0.74, 0.97, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.92, 0.97, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// Horizontal curved crescent shockwave rushing toward UV.y = 0.0 (forward)
	float x = (UV.x - 0.5) * 2.0; // -1..1 width
	float y = UV.y;               // 0 front edge, 1 trailing tail

	// Forward bow parabola: front apex at (0, 0.14), swept back at edges
	float bow_y = 0.14 + x * x * 0.48;
	float dist = y - bow_y;

	// Crisp bright leading slash crest + trailing kinetic wind streaks
	float crest = 1.0 - smoothstep(0.0, 0.14, abs(dist));
	float core_line = 1.0 - smoothstep(0.0, 0.055, abs(dist));
	float trail_mask = smoothstep(-0.02, 0.06, dist) * (1.0 - smoothstep(0.06, 0.48, dist));
	float streaks = 0.55 + 0.45 * sin(x * 18.0 + TIME * 8.0) * sin(y * 16.0 - TIME * 12.0);
	float side_fade = 1.0 - smoothstep(0.58, 1.0, abs(x));
	float life_fade = (1.0 - smoothstep(0.68, 1.0, progress)) * smoothstep(0.0, 0.08, progress + 0.08);

	float alpha = clamp((crest * 0.92 + trail_mask * streaks * 0.58), 0.0, 1.0) * side_fade * life_fade;
	vec3 col = mix(primary_color.rgb, secondary_color.rgb, clamp(core_line * 0.95 + crest * 0.25, 0.0, 1.0));
	ALBEDO = col * (1.35 + core_line * 0.65);
	ALPHA = alpha;
}
