shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 primary_color : source_color = vec4(1.0, 0.36, 0.05, 1.0);
uniform vec4 secondary_color : source_color = vec4(1.0, 0.88, 0.34, 1.0);
uniform float mode : hint_range(0.0, 2.0) = 0.0; // 0 = lava pool, 1 = gravity/storm sigil, 2 = void accretion
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.2, 3.0) = 1.25;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}

	float ang = atan(p.y, p.x);
	float fade_in = smoothstep(0.0, 0.10, progress + 0.02);
	float fade_out = 1.0 - smoothstep(0.82, 1.0, progress);
	float life = fade_in * fade_out;

	vec3 col = vec3(0.0);
	float alpha = 0.0;

	if (mode < 0.5) {
		// Mode 0: Molten Lava Pool (0-loop cracked magma crust + bubbling fissures)
		float c1 = sin(p.x * 8.5 + TIME * 1.4) * cos(p.y * 8.5 - TIME * 1.1);
		float c2 = sin((p.x * 0.7 - p.y * 0.7) * 14.0 - TIME * 2.3) * sin((p.x * 0.7 + p.y * 0.7) * 11.0 + TIME * 1.8);
		float vein = 1.0 - smoothstep(0.05, 0.36, abs(c1 * 0.65 + c2 * 0.45));
		float pool_mask = 1.0 - smoothstep(0.76, 0.98, r + c1 * 0.08);
		float hot_core = 1.0 - smoothstep(0.10, 0.72, r);
		float rim = (1.0 - smoothstep(0.04, 0.16, abs(r - 0.84 + c2 * 0.05))) * 0.92;

		vec3 crust = primary_color.rgb * 0.24;
		vec3 magma = mix(primary_color.rgb, secondary_color.rgb, clamp(vein * 0.8 + hot_core * 0.45, 0.0, 1.0));
		col = mix(crust, magma, clamp(vein * 0.92 + rim * 0.8 + hot_core * 0.32, 0.0, 1.0));
		alpha = clamp(max(pool_mask * (0.58 + vein * 0.40), rim * 0.85), 0.0, 1.0) * life;
	} else if (mode < 1.5) {
		// Mode 1: Gravity Crush / Storm Target Sigil (6-fold polar fold, 0 loops)
		float spin = ang + TIME * 1.8;
		float sector = 3.14159265 / 3.0;
		float folded = abs(mod(spin + sector * 0.5, sector) - sector * 0.5);

		float outer_ring = 1.0 - smoothstep(0.020, 0.068, abs(r - 0.88));
		float pulse_r = 0.84 - mod(TIME * 0.72, 0.68);
		float pulse_ring = (1.0 - smoothstep(0.018, 0.070, abs(r - pulse_r))) * (1.0 - pulse_r * 0.45);
		float inner_ring = 1.0 - smoothstep(0.022, 0.062, abs(r - 0.34));
		float chevron = (1.0 - smoothstep(0.02, 0.085, abs(folded * r - 0.095))) * smoothstep(0.32, 0.44, r) * (1.0 - smoothstep(0.76, 0.88, r));
		float spoke = (1.0 - smoothstep(0.014, 0.042, folded * r)) * smoothstep(0.14, 0.24, r) * (1.0 - smoothstep(0.82, 0.90, r));
		float disc_glow = (1.0 - smoothstep(0.0, 0.92, r)) * 0.16;

		float shape = clamp(outer_ring + pulse_ring * 0.9 + inner_ring * 0.85 + chevron * 0.75 + spoke * 0.5 + disc_glow, 0.0, 1.25);
		col = mix(primary_color.rgb, secondary_color.rgb, clamp(outer_ring * 0.55 + inner_ring * 0.75 + pulse_ring * 0.65, 0.0, 1.0)) * shape;
		alpha = clamp(shape * 0.92, 0.0, 1.0) * life;
	} else {
		// Mode 2: Void Accretion Floor Distortion (spiraling dark core + inward arms)
		float spiral = sin(ang * 4.0 + r * 11.0 - TIME * 4.2) * 0.5 + 0.5;
		float spiral2 = sin(ang * 3.0 - r * 8.0 + TIME * 2.8) * 0.5 + 0.5;
		float dark_core = 1.0 - smoothstep(0.18, 0.34, r);
		float horizon = 1.0 - smoothstep(0.025, 0.12, abs(r - 0.36 + (spiral - 0.5) * 0.04));
		float arms = pow(spiral, 2.2) * smoothstep(0.26, 0.46, r) * (1.0 - smoothstep(0.72, 0.98, r)) * (0.65 + 0.35 * spiral2);
		float outer_fade = 1.0 - smoothstep(0.76, 1.0, r);

		vec3 void_ink = vec3(0.015, 0.01, 0.04);
		vec3 edge_col = mix(primary_color.rgb, secondary_color.rgb, clamp(horizon * 0.8 + spiral * 0.4, 0.0, 1.0));
		col = mix(edge_col * (horizon * 1.25 + arms * 0.95), void_ink, dark_core);
		alpha = clamp(max(dark_core * 0.92, max(horizon * 0.92, arms * 0.82)) * outer_fade, 0.0, 1.0) * life;
	}

	ALBEDO = min(col * intensity, vec3(1.65));
	ALPHA = alpha;
}
