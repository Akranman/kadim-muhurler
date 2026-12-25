shader_type spatial;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform float is_floor : hint_range(0.0, 1.0) = 0.0;
uniform float has_gold_trim : hint_range(0.0, 1.0) = 0.0;
uniform float gold_band_min_y = 3.25;
uniform float gold_band_max_y = 3.78;
uniform vec4 stone_tint : source_color = vec4(0.34, 0.40, 0.56, 1.0);
uniform vec4 gold_color : source_color = vec4(0.88, 0.72, 0.36, 1.0);
uniform vec4 circle_gold : source_color = vec4(0.95, 0.78, 0.38, 1.0);
uniform vec4 circle_cyan : source_color = vec4(0.32, 0.82, 1.0, 1.0);

varying vec3 v_world_pos;
varying float v_local_y;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

// Signed distance to a regular triangle outline (radius r)
float eq_triangle_edge(vec2 p, float r) {
	const float k = sqrt(3.0);
	p.x = abs(p.x) - r;
	p.y = p.y + r / k;
	if (p.x + k * p.y > 0.0) {
		p = vec2(p.x - k * p.y, -k * p.x - p.y) / 2.0;
	}
	p.x -= clamp(p.x, -2.0 * r, 0.0);
	return abs(-length(p) * sign(p.y));
}

float ring_line(float r, float radius, float width) {
	return 1.0 - smoothstep(width * 0.45, width, abs(r - radius));
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_local_y = VERTEX.y;
}

void fragment() {
	vec3 tex_col = texture(albedo_tex, UV).rgb;
	float lum = dot(tex_col, vec3(0.299, 0.587, 0.114));
	float micro = 0.94 + 0.12 * hash21(floor(v_world_pos.xz * 22.0));

	// Regrade KayKit sandstone into cool midnight slate-indigo sanctuary stone
	vec3 base_stone = stone_tint.rgb * mix(0.48, 1.32, lum) * micro;
	// Subtle dark blue-slate hue preservation where original texture is colored (banners/shields)
	float sat = max(max(tex_col.r, tex_col.g), tex_col.b) - min(min(tex_col.r, tex_col.g), tex_col.b);
	if (sat > 0.25 && is_floor < 0.5) {
		base_stone = mix(base_stone, tex_col * vec3(0.48, 0.60, 0.95), 0.45);
	}

	float metallic_val = 0.08;
	float rough_val = mix(0.64, 0.34, is_floor);
	vec3 emission_val = vec3(0.0);

	// Architectural brushed gold trim bands on walls, arches, and pillars
	if (has_gold_trim > 0.5) {
		float top_band = smoothstep(gold_band_min_y - 0.04, gold_band_min_y + 0.04, v_local_y)
			* (1.0 - smoothstep(gold_band_max_y - 0.04, gold_band_max_y + 0.04, v_local_y));
		float plinth_band = 1.0 - smoothstep(0.18, 0.26, v_local_y);
		float trim_mask = clamp(max(top_band, plinth_band * 0.85), 0.0, 1.0);
		base_stone = mix(base_stone, gold_color.rgb * mix(0.75, 1.15, lum), trim_mask);
		metallic_val = mix(metallic_val, 0.88, trim_mask);
		rough_val = mix(rough_val, 0.24, trim_mask);
	}

	// Giant glowing arcane floor transmutation circle (early-out outside 15.6m skips ~85% of floor pixels)
	if (is_floor > 0.5) {
		vec2 p = v_world_pos.xz;
		float r = length(p);
		if (r < 15.6) {
			float ang = atan(p.y, p.x);
			float pulse = 0.88 + 0.12 * sin(TIME * 2.1);

			float gold_m = 0.0;
			gold_m = max(gold_m, ring_line(r, 14.5, 0.16));
			gold_m = max(gold_m, ring_line(r, 13.8, 0.12));
			gold_m = max(gold_m, ring_line(r, 8.2, 0.12));
			gold_m = max(gold_m, ring_line(r, 4.4, 0.09));

			// Rotating dashed rune tick band between r=13.8 and r=14.5
			float tick_band = smoothstep(13.92, 14.0, r) * (1.0 - smoothstep(14.32, 14.40, r));
			float tick_pat = smoothstep(0.45, 0.65, sin(ang * 36.0 + TIME * 0.18));
			gold_m = max(gold_m, tick_band * tick_pat * 0.85);

			// Inscribed hexagram star (two opposing equilateral triangles)
			float tri_a = 1.0 - smoothstep(0.055, 0.135, eq_triangle_edge(p, 11.95));
			float tri_b = 1.0 - smoothstep(0.055, 0.135, eq_triangle_edge(vec2(p.x, -p.y), 11.95));
			gold_m = max(gold_m, max(tri_a, tri_b) * 0.92);

			// Faint geometric outer guide crossbars
			float diag_cross = (1.0 - smoothstep(0.04, 0.10, min(abs(p.x), abs(p.y)))) * smoothstep(8.2, 8.35, r) * (1.0 - smoothstep(13.7, 13.85, r));
			gold_m = max(gold_m, diag_cross * 0.45);

			// Glowing cyan arcane nexus & cardinal vertex medallions
			float cyan_m = 0.0;
			cyan_m = max(cyan_m, (1.0 - smoothstep(0.35, 1.05, r)) * 0.95);
			cyan_m = max(cyan_m, ring_line(r, 1.25, 0.08) * 0.9);
			for (int i = 0; i < 6; i++) {
				float a = float(i) * 1.04719755 + 1.5707963;
				vec2 node_pt = vec2(cos(a), sin(a)) * 13.8;
				cyan_m = max(cyan_m, 1.0 - smoothstep(0.28, 0.62, length(p - node_pt)));
			}
			for (int i = 0; i < 4; i++) {
				float a = float(i) * 1.5707963;
				vec2 node_pt = vec2(cos(a), sin(a)) * 8.2;
				cyan_m = max(cyan_m, 1.0 - smoothstep(0.22, 0.50, length(p - node_pt)));
			}

			base_stone = mix(base_stone, circle_gold.rgb, clamp(gold_m * 0.78, 0.0, 1.0));
			base_stone = mix(base_stone, circle_cyan.rgb, clamp(cyan_m * 0.80, 0.0, 1.0));
			emission_val = (circle_gold.rgb * gold_m * 0.72 + circle_cyan.rgb * cyan_m * 0.90) * pulse;
			rough_val = mix(rough_val, 0.22, clamp(max(gold_m, cyan_m), 0.0, 1.0));
		}
	}

	ALBEDO = base_stone;
	METALLIC = metallic_val;
	ROUGHNESS = rough_val;
	EMISSION = emission_val;
}
