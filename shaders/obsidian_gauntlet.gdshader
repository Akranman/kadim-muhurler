shader_type spatial;
render_mode cull_back;

uniform sampler2D crack_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 element_color : source_color = vec4(1.0, 0.42, 0.06, 1.0);
uniform vec4 element_core : source_color = vec4(1.0, 0.86, 0.30, 1.0);
uniform float glow_strength : hint_range(0.0, 6.0) = 1.55;
uniform float pulse_speed : hint_range(0.5, 10.0) = 3.2;

varying vec3 v_local_pos;
varying vec3 v_local_nrm;

void vertex() {
	v_local_pos = VERTEX;
	v_local_nrm = NORMAL;
	// Extrude chunky 3D gold wrist cuff band around y = 0.043..0.063
	float cuff_mask = smoothstep(0.041, 0.045, VERTEX.y) * (1.0 - smoothstep(0.061, 0.065, VERTEX.y));
	VERTEX += NORMAL * (cuff_mask * 0.0038);
}

void fragment() {
	float y = v_local_pos.y;
	float ang = atan(v_local_pos.z, v_local_pos.x);
	float cuff_mask = smoothstep(0.042, 0.045, y) * (1.0 - smoothstep(0.061, 0.064, y));

	// Brushed metallic gold wrist cuff
	float cuff_bevel = smoothstep(0.0425, 0.0465, y) * (1.0 - smoothstep(0.0595, 0.0635, y));
	float cuff_grain = 0.90 + 0.14 * sin(ang * 18.0 + y * 140.0);
	vec3 gold_base = mix(vec3(0.58, 0.42, 0.14), vec3(0.96, 0.80, 0.40), cuff_bevel) * cuff_grain;
	float gold_edge_dark = 1.0 - smoothstep(0.0, 0.0022, abs(y - 0.0435)) * 0.65 - smoothstep(0.0, 0.0022, abs(y - 0.0625)) * 0.65;
	gold_base *= max(0.35, gold_edge_dark);

	// 0-loop pre-baked seamless Voronoi edge distance lookup
	float v_edge = texture(crack_tex, vec2(ang * 0.15915494 + 0.5, y * 4.5)).r;
	float plate_seam = 1.0 - smoothstep(0.03, 0.12, v_edge);
	float facet_shade = floor(clamp(0.45 + 0.55 * abs(dot(normalize(v_local_nrm), vec3(0.4, 0.8, 0.35))), 0.0, 1.0) * 4.0) / 4.0;
	vec3 obsidian_col = mix(vec3(0.065, 0.075, 0.115), vec3(0.165, 0.19, 0.265), facet_shade);
	obsidian_col *= (1.0 - plate_seam * 0.35);

	float pulse = 0.88 + 0.12 * sin(TIME * pulse_speed + y * 32.0);
	float hand_zone = 1.0 - smoothstep(0.036, 0.044, y);
	float knuckle_boost = smoothstep(0.032, -0.055, y);
	float crack_mask = (1.0 - smoothstep(0.025, 0.11, v_edge)) * (0.48 + 0.52 * knuckle_boost);
	crack_mask = clamp(crack_mask, 0.0, 1.0) * hand_zone;

	// Crisp longitudinal molten channels on forearm (y > 0.064)
	float forearm_zone = smoothstep(0.062, 0.067, y);
	float channel_wave = abs(sin(ang * 3.0 + sin(y * 36.0) * 0.18));
	float forearm_vein = (1.0 - smoothstep(0.035, 0.12, channel_wave)) * forearm_zone;

	float total_fissure = clamp(max(crack_mask, forearm_vein * 1.1), 0.0, 1.0);
	float hot_core = smoothstep(0.50, 0.94, total_fissure);
	vec3 lava_col = mix(element_color.rgb, element_core.rgb, hot_core);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.8);
	vec3 rim_glow = element_color.rgb * fresnel * (0.34 * (1.0 - cuff_mask) + 0.18 * cuff_mask);

	ALBEDO = mix(obsidian_col, gold_base, cuff_mask);
	METALLIC = mix(0.32, 0.92, cuff_mask);
	ROUGHNESS = mix(0.42, 0.22, cuff_mask);
	EMISSION = lava_col * (total_fissure * glow_strength * pulse) * (1.0 - cuff_mask) + rim_glow * (0.55 + 0.45 * pulse);
}
