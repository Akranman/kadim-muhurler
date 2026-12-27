shader_type spatial;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform float is_floor : hint_range(0.0, 1.0) = 0.0;
uniform float has_gold_trim : hint_range(0.0, 1.0) = 0.0;
uniform float gold_band_min_y = 3.25;
uniform float gold_band_max_y = 3.78;
uniform vec4 stone_tint : source_color = vec4(0.42, 0.46, 0.54, 1.0);
uniform vec4 gold_color : source_color = vec4(0.86, 0.70, 0.36, 1.0);
uniform vec4 circle_gold : source_color = vec4(0.92, 0.76, 0.42, 1.0);
uniform vec4 circle_cyan : source_color = vec4(0.40, 0.80, 0.98, 1.0);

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

// Screen-space derivative anti-aliased thin line (eliminates stair-stepping without MSAA!)
float aa_line(float dist_val, float half_w) {
	float fw = max(fwidth(dist_val), 0.008);
	return 1.0 - smoothstep(half_w - fw, half_w + fw, dist_val);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_local_y = VERTEX.y;
}

void fragment() {
	vec3 tex_col = texture(albedo_tex, UV).rgb;
	float lum = dot(tex_col, vec3(0.299, 0.587, 0.114));
	float micro = 0.95 + 0.08 * hash21(floor(v_world_pos.xz * 12.0));

	// Authentic ss.png cool twilight slate-steel sanctuary stone (no neon royal blue!)
	vec3 base_stone = tex_col * stone_tint.rgb * 1.95 * micro;
	// Blend slight desaturated luminance normalization so gold atlas cells stay metallic gold
	float warmth = max(0.0, tex_col.r - tex_col.b);
	if (warmth > 0.18 && is_floor < 0.5) {
		base_stone = mix(base_stone, gold_color.rgb * mix(0.75, 1.12, lum), clamp(warmth * 2.2, 0.0, 0.9));
	} else {
		base_stone = mix(vec3(lum) * stone_tint.rgb * 1.68 * micro, base_stone, 0.55);
	}

	float metallic_val = 0.10;
	float rough_val = mix(0.68, 0.42, is_floor);
	vec3 emission_val = vec3(0.0);

	// Architectural brushed antique gold trim bands with dark recessed bevel seams
	if (has_gold_trim > 0.5) {
		float top_band = smoothstep(gold_band_min_y - 0.04, gold_band_min_y + 0.04, v_local_y)
			* (1.0 - smoothstep(gold_band_max_y - 0.04, gold_band_max_y + 0.04, v_local_y));
		float plinth_band = 1.0 - smoothstep(0.18, 0.25, v_local_y);
		float trim_mask = clamp(max(top_band, plinth_band * 0.85), 0.0, 1.0);
		float bevel_edge =
			(1.0 - smoothstep(0.0, 0.045, abs(v_local_y - gold_band_min_y)))
			+ (1.0 - smoothstep(0.0, 0.045, abs(v_local_y - gold_band_max_y)));
		base_stone = mix(base_stone, gold_color.rgb * mix(0.76, 1.14, lum), trim_mask);
		base_stone *= (1.0 - clamp(bevel_edge, 0.0, 1.0) * 0.42);
		metallic_val = mix(metallic_val, 0.88, trim_mask);
		rough_val = mix(rough_val, 0.24, trim_mask);
	}

	if (is_floor > 0.5) {
		// Subtle carved 4m slate flagstone mortar grid with fwidth AA
		vec2 cell_uv = abs(fract(v_world_pos.xz / 4.0) - 0.5);
		float mortar_d = 0.5 - max(cell_uv.x, cell_uv.y);
		float mortar_line = aa_line(mortar_d, 0.014);
		float tile_var = 0.94 + 0.09 * hash21(floor(v_world_pos.xz / 4.0));
		base_stone *= tile_var * (1.0 - mortar_line * 0.30);

		// Giant subtle anti-aliased arcane floor transmutation circle (0 loops, early-out outside 15.6m)
		vec2 p = v_world_pos.xz;
		float r = length(p);
		if (r < 15.6) {
			float ang = atan(p.y, p.x);
			float pulse = 0.92 + 0.08 * sin(TIME * 2.0);

			float gold_m = 0.0;
			gold_m = max(gold_m, aa_line(abs(r - 14.5), 0.085));
			gold_m = max(gold_m, aa_line(abs(r - 13.85), 0.055));
			gold_m = max(gold_m, aa_line(abs(r - 8.2), 0.062));
			gold_m = max(gold_m, aa_line(abs(r - 4.4), 0.048));

			// Subtle dashed rune ring between r=13.95 and r=14.40
			float tick_band = smoothstep(13.95, 14.04, r) * (1.0 - smoothstep(14.32, 14.40, r));
			float tick_pat = smoothstep(0.50, 0.72, sin(ang * 36.0 + TIME * 0.14));
			gold_m = max(gold_m, tick_band * tick_pat * 0.70);

			// Crisp AA inscribed hexagram star (two opposing equilateral triangles)
			float tri_a = aa_line(eq_triangle_edge(p, 11.95), 0.058);
			float tri_b = aa_line(eq_triangle_edge(vec2(p.x, -p.y), 11.95), 0.058);
			gold_m = max(gold_m, max(tri_a, tri_b) * 0.88);

			// Faint outer cardinal crosshairs
			float cross_m = aa_line(min(abs(p.x), abs(p.y)), 0.042) * smoothstep(8.2, 8.35, r) * (1.0 - smoothstep(13.7, 13.85, r));
			gold_m = max(gold_m, cross_m * 0.42);

			// Soft glowing cyan nexus & cardinal orbs (0-loop polar folding)
			float cyan_m = 0.0;
			cyan_m = max(cyan_m, (1.0 - smoothstep(0.28, 0.92, r)) * 0.85);
			cyan_m = max(cyan_m, aa_line(abs(r - 1.25), 0.045) * 0.85);
			float a6 = mod(ang - 1.5707963 + 0.5235988, 1.04719755) - 0.5235988;
			vec2 p6 = vec2(cos(a6), sin(a6)) * r;
			cyan_m = max(cyan_m, 1.0 - smoothstep(0.22, 0.54, length(p6 - vec2(13.85, 0.0))));
			float a4 = mod(ang + 0.7853982, 1.5707963) - 0.7853982;
			vec2 p4 = vec2(cos(a4), sin(a4)) * r;
			cyan_m = max(cyan_m, 1.0 - smoothstep(0.18, 0.44, length(p4 - vec2(8.2, 0.0))));

			base_stone = mix(base_stone, circle_gold.rgb, clamp(gold_m * 0.76, 0.0, 1.0));
			base_stone = mix(base_stone, circle_cyan.rgb, clamp(cyan_m * 0.78, 0.0, 1.0));
			emission_val = (circle_gold.rgb * gold_m * 0.42 + circle_cyan.rgb * cyan_m * 0.68) * pulse;
			rough_val = mix(rough_val, 0.24, clamp(max(gold_m, cyan_m), 0.0, 1.0));
		}
	}

	ALBEDO = base_stone;
	METALLIC = metallic_val;
	ROUGHNESS = rough_val;
	EMISSION = emission_val;
}
