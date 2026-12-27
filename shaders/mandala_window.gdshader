shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform int mode : hint_range(0, 2) = 0; // 0 = 12-spoke rose window, 1 = orbital crystal ring, 2 = ground halo ring
uniform vec4 primary_color : source_color = vec4(0.74, 0.82, 0.94, 1.0);
uniform vec4 accent_color : source_color = vec4(0.90, 0.77, 0.47, 1.0);
uniform float spin_speed = 0.18;
uniform float emission_boost = 1.15;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x) + TIME * spin_speed;
	vec3 col = vec3(0.0);
	float alpha = 0.0;

	if (mode == 0) {
		// Refined thin 12-spoke astral rose window mandala (matching ss.png)
		float outer_r = 1.0 - smoothstep(0.012, 0.038, abs(r - 0.90));
		float rim_r = 1.0 - smoothstep(0.010, 0.030, abs(r - 0.79));
		float mid_r = 1.0 - smoothstep(0.010, 0.030, abs(r - 0.44));
		float hub_r = 1.0 - smoothstep(0.008, 0.026, abs(r - 0.15));
		float hub_fill = 1.0 - smoothstep(0.04, 0.14, r);

		float spokes = (1.0 - smoothstep(0.016, 0.048, abs(sin(ang * 6.0)))) * step(0.14, r) * step(r, 0.90);
		float inner_star = 1.0 - smoothstep(0.020, 0.056, abs(r - (0.34 + 0.09 * cos(ang * 6.0))));
		float haze = (1.0 - smoothstep(0.08, 0.94, r)) * 0.11;

		float white_m = clamp(outer_r + rim_r * 0.78 + spokes * 0.88 + hub_r + hub_fill * 0.72, 0.0, 1.05);
		float gold_m = clamp(mid_r + inner_star * 0.80, 0.0, 1.0);
		col = primary_color.rgb * (white_m + haze) + accent_color.rgb * gold_m;
		alpha = clamp(max(white_m, gold_m) + haze, 0.0, 1.0);
	} else if (mode == 1) {
		// Crisp thin white orbital energy ring around floating amber crystals
		float ring_m = 1.0 - smoothstep(0.014, 0.044, abs(r - 0.82));
		float soft_glow = exp(-abs(r - 0.82) * 18.0) * 0.34;
		float bead1 = 1.0 - smoothstep(0.022, 0.095, length(p - vec2(cos(TIME * 2.0), sin(TIME * 2.0)) * 0.82));
		float bead2 = 1.0 - smoothstep(0.022, 0.095, length(p - vec2(cos(TIME * 2.0 + 3.14159), sin(TIME * 2.0 + 3.14159)) * 0.82));
		float beads = clamp(bead1 + bead2, 0.0, 1.0);
		col = mix(primary_color.rgb, accent_color.rgb, beads * 0.45) * (ring_m + soft_glow + beads * 1.1);
		alpha = clamp(ring_m + soft_glow + beads * 0.85, 0.0, 1.0);
	} else {
		// Mode 2: crisp thin white glowing ground halo ring beneath crystal pedestal (ss.png)
		float ring_m = 1.0 - smoothstep(0.014, 0.046, abs(r - 0.80));
		float inner_ring = (1.0 - smoothstep(0.010, 0.032, abs(r - 0.62))) * 0.45;
		float glow = exp(-abs(r - 0.80) * 14.0) * 0.28;
		float pulse = 0.88 + 0.12 * sin(TIME * 2.6);
		col = primary_color.rgb * (ring_m + inner_ring + glow) * pulse;
		alpha = clamp(ring_m + inner_ring + glow, 0.0, 1.0);
	}

	ALBEDO = col * emission_boost;
	ALPHA = alpha;
}
