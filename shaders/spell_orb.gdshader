shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 core_color : source_color = vec4(1.0, 0.90, 0.36, 1.0);
uniform vec4 outer_color : source_color = vec4(1.0, 0.40, 0.04, 1.0);
uniform float mode : hint_range(0.0, 2.0) = 0.0; // 0 = plasma/fire orb, 1 = void singularity, 2 = electric/kinetic core
uniform float intensity : hint_range(0.3, 3.0) = 1.18;

void vertex() {
	// Camera-facing billboard preserving scale cleanly under GL Compatibility
	mat4 mat_world = mat4(
		normalize(INV_VIEW_MATRIX[0]) * length(MODEL_MATRIX[0]),
		normalize(INV_VIEW_MATRIX[1]) * length(MODEL_MATRIX[1]),
		normalize(INV_VIEW_MATRIX[2]) * length(MODEL_MATRIX[2]),
		MODEL_MATRIX[3]
	);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat_world;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}

	float ang = atan(p.y, p.x);
	float sphere_z = sqrt(max(0.0, 1.0 - min(1.0, r * r / 0.64)));
	float fresnel = pow(1.0 - sphere_z, 2.1);

	vec3 col = vec3(0.0);
	float alpha = 0.0;

	if (mode < 0.5) {
		// Mode 0: Swirling plasma/fire volumetric energy sphere
		float swirl = sin(ang * 5.0 + TIME * 4.5 - r * 7.0) * 0.5 + 0.5;
		float swirl2 = sin(ang * 3.0 - TIME * 3.2 + r * 5.5) * 0.5 + 0.5;
		float energy = clamp(0.55 * swirl + 0.45 * swirl2, 0.0, 1.0);

		float body = 1.0 - smoothstep(0.56, 0.72, r + (energy - 0.5) * 0.14);
		float hot = 1.0 - smoothstep(0.08, 0.48, r);
		float rim = (1.0 - smoothstep(0.06, 0.22, abs(r - 0.64))) * 0.85;
		float corona = exp(-max(0.0, r - 0.52) * 5.8) * 0.62;

		col = mix(outer_color.rgb * 0.42, outer_color.rgb, clamp(energy * 0.85 + fresnel * 0.5, 0.0, 1.0));
		col = mix(col, core_color.rgb, clamp(hot * 1.1 + rim * 0.45, 0.0, 1.0));
		col += outer_color.rgb * corona * 0.55;
		alpha = clamp(max(body * 0.96, corona), 0.0, 1.0);
	} else if (mode < 1.5) {
		// Mode 1: Void singularity (pitch-black core + glowing swirling event horizon)
		float swirl = sin(ang * 6.0 - TIME * 5.2 + r * 11.0) * 0.5 + 0.5;
		float dark_core = 1.0 - smoothstep(0.28, 0.40, r);
		float horizon = 1.0 - smoothstep(0.03, 0.14, abs(r - 0.41 + (swirl - 0.5) * 0.06));
		float halo = exp(-abs(r - 0.45) * 7.2) * (0.65 + 0.35 * swirl);
		float disc = (1.0 - smoothstep(0.55, 0.92, r)) * smoothstep(0.32, 0.48, r) * 0.36;

		vec3 void_ink = vec3(0.02, 0.01, 0.05);
		vec3 edge_col = mix(outer_color.rgb, core_color.rgb, clamp(horizon * 0.8 + swirl * 0.35, 0.0, 1.0));
		col = mix(edge_col * (horizon * 1.25 + halo * 0.85 + disc), void_ink, dark_core);
		alpha = clamp(max(dark_core * 0.98, max(horizon * 0.95, max(halo * 0.78, disc))), 0.0, 1.0);
	} else {
		// Mode 2: Electric / kinetic gyroscope core
		float arcs = abs(sin(ang * 4.0 + TIME * 7.8 + r * 6.0));
		float ring_a = 1.0 - smoothstep(0.025, 0.095, abs(r - 0.56 - 0.06 * sin(ang * 3.0 - TIME * 6.0)));
		float ring_b = 1.0 - smoothstep(0.022, 0.085, abs(r - 0.34 + 0.04 * cos(ang * 4.0 + TIME * 8.5)));
		float core = 1.0 - smoothstep(0.06, 0.28, r);
		float crackle = (1.0 - smoothstep(0.02, 0.14, arcs)) * (1.0 - smoothstep(0.58, 0.86, r)) * smoothstep(0.12, 0.26, r);
		float corona = exp(-max(0.0, r - 0.45) * 6.2) * 0.45;

		float shape = clamp(ring_a + ring_b * 0.85 + core + crackle * 0.9, 0.0, 1.2);
		col = mix(outer_color.rgb, core_color.rgb, clamp(core * 1.15 + ring_b * 0.55 + crackle * 0.4, 0.0, 1.0)) * (shape + corona * 0.6);
		alpha = clamp(max(shape * 0.95, corona), 0.0, 1.0);
	}

	ALBEDO = min(col * intensity, vec3(1.65));
	ALPHA = alpha;
}
