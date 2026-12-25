shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform int mode : hint_range(0, 1) = 0; // 0 = 12-spoke rose window mandala, 1 = glowing white orbital ring
uniform vec4 primary_color : source_color = vec4(0.76, 0.85, 1.0, 1.0);
uniform vec4 accent_color : source_color = vec4(0.95, 0.78, 0.42, 1.0);
uniform float spin_speed = 0.22;
uniform float emission_boost = 1.9;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x) + TIME * spin_speed;
	vec3 col = vec3(0.0);
	float alpha = 0.0;

	if (mode == 0) {
		// 12-spoke astral rose window mandala (matching central arch in ss.png)
		float outer_r = 1.0 - smoothstep(0.018, 0.055, abs(r - 0.90));
		float rim_r = 1.0 - smoothstep(0.014, 0.042, abs(r - 0.78));
		float mid_r = 1.0 - smoothstep(0.014, 0.042, abs(r - 0.44));
		float hub_r = 1.0 - smoothstep(0.012, 0.036, abs(r - 0.16));
		float hub_fill = 1.0 - smoothstep(0.05, 0.16, r);

		float spokes = (1.0 - smoothstep(0.025, 0.075, abs(sin(ang * 6.0)))) * step(0.14, r) * step(r, 0.90);
		float inner_star = (1.0 - smoothstep(0.03, 0.08, abs(r - (0.34 + 0.10 * cos(ang * 6.0)))));
		float haze = (1.0 - smoothstep(0.10, 0.94, r)) * 0.16;

		float white_m = clamp(outer_r + rim_r * 0.8 + spokes * 0.92 + hub_r + hub_fill * 0.85, 0.0, 1.2);
		float gold_m = clamp(mid_r + inner_star * 0.85, 0.0, 1.0);
		col = primary_color.rgb * (white_m + haze) + accent_color.rgb * gold_m;
		alpha = clamp(max(white_m, gold_m) + haze, 0.0, 1.0);
	} else {
		// Crisp white-gold orbital energy ring around floating amber crystals
		float ring_m = 1.0 - smoothstep(0.018, 0.068, abs(r - 0.80));
		float soft_glow = exp(-abs(r - 0.80) * 14.0) * 0.45;
		float bead1 = 1.0 - smoothstep(0.03, 0.12, length(p - vec2(cos(TIME * 2.2), sin(TIME * 2.2)) * 0.80));
		float bead2 = 1.0 - smoothstep(0.03, 0.12, length(p - vec2(cos(TIME * 2.2 + 3.14159), sin(TIME * 2.2 + 3.14159)) * 0.80));
		float beads = clamp(bead1 + bead2, 0.0, 1.0);
		col = mix(primary_color.rgb, accent_color.rgb, beads * 0.55) * (ring_m + soft_glow + beads * 1.4);
		alpha = clamp(ring_m + soft_glow + beads, 0.0, 1.0);
	}

	ALBEDO = col * emission_boost;
	ALPHA = alpha;
}
