shader_type spatial;
render_mode cull_back;

uniform sampler2D detail_mask : filter_linear_mipmap;
uniform vec4 element_color : source_color = vec4(1.0, 0.44, 0.06, 1.0);
uniform vec4 element_core : source_color = vec4(1.0, 0.88, 0.34, 1.0);
uniform float glow_strength : hint_range(0.0, 6.0) = 1.48;
uniform float pulse_speed : hint_range(0.5, 10.0) = 3.0;

void fragment() {
	// Single 512x512 opaque RGB mask fetch: R=fissure, G=gold cuff, B=plate AO/ink seam
	vec3 m = texture(detail_mask, UV).rgb;
	float fissure = m.r;
	float gold_mask = m.g;
	float plate_seam = m.b;
	float core_mask = smoothstep(0.48, 0.92, fissure);

	// Clean 3-band stylized cel-shaded obsidian armor plates (matching ss.png)
	float ndl = clamp(dot(normalize(NORMAL), normalize(vec3(0.42, 0.78, 0.46))) * 0.5 + 0.5, 0.0, 1.0);
	float cel_band = step(0.38, ndl) * 0.5 + step(0.72, ndl) * 0.5;
	vec3 obsidian_shadow = vec3(0.078, 0.094, 0.141);   // #141824
	vec3 obsidian_mid    = vec3(0.145, 0.172, 0.245);
	vec3 obsidian_hi     = vec3(0.245, 0.285, 0.390);
	vec3 obsidian = mix(obsidian_shadow, obsidian_mid, clamp(cel_band * 2.0, 0.0, 1.0));
	obsidian = mix(obsidian, obsidian_hi, clamp((cel_band - 0.5) * 2.0, 0.0, 1.0));
	// Crisp dark ink panel seams separating armor plates
	obsidian *= mix(1.0, 0.34, plate_seam);

	// Sculpted 3D brushed antique gold wrist cuff
	vec3 gold_dark = vec3(0.60, 0.44, 0.14);
	vec3 gold_mid  = vec3(0.85, 0.68, 0.28);
	vec3 gold_hi   = vec3(0.98, 0.86, 0.46);
	vec3 gold_col = mix(gold_dark, gold_mid, clamp(ndl * 1.15, 0.0, 1.0));
	gold_col = mix(gold_col, gold_hi, smoothstep(0.68, 0.90, ndl));
	gold_col *= mix(1.0, 0.28, plate_seam * 0.95);

	float cuff_blend = smoothstep(0.25, 0.65, gold_mask);
	float pulse = 0.90 + 0.10 * sin(TIME * pulse_speed + UV.y * 12.0);
	vec3 lava_col = mix(element_color.rgb, element_core.rgb, core_mask);

	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.0);
	vec3 rim_col = mix(vec3(0.45, 0.58, 0.85), element_color.rgb, 0.55) * fresnel * (0.28 * (1.0 - cuff_blend) + 0.16 * cuff_blend);

	ALBEDO = mix(obsidian, gold_col, cuff_blend);
	METALLIC = mix(0.28, 0.90, cuff_blend);
	ROUGHNESS = mix(0.40, 0.24, cuff_blend);
	EMISSION = lava_col * (fissure * glow_strength * pulse) * (1.0 - cuff_blend) + rim_col;
}
