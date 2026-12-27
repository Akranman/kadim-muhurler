shader_type sky;

uniform vec4 zenith_color : source_color = vec4(0.031, 0.047, 0.090, 1.0);  // #080c17
uniform vec4 mid_sky_color : source_color = vec4(0.055, 0.078, 0.145, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.086, 0.122, 0.200, 1.0); // #161f33
uniform vec4 ground_color : source_color = vec4(0.020, 0.027, 0.048, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

// Cube-face projected circular pinpoint stars (0 equirectangular horizontal stretching!)
float cube_star_layer(vec3 dir, float scale, float density, float t_speed, float t) {
	vec3 ad = abs(dir);
	vec2 uv;
	float face_id;
	if (ad.x >= ad.y && ad.x >= ad.z) {
		uv = dir.yz / ad.x;
		face_id = dir.x > 0.0 ? 1.0 : 2.0;
	} else if (ad.y >= ad.x && ad.y >= ad.z) {
		uv = dir.xz / ad.y;
		face_id = dir.y > 0.0 ? 3.0 : 4.0;
	} else {
		uv = dir.xy / ad.z;
		face_id = dir.z > 0.0 ? 5.0 : 6.0;
	}
	vec2 cell_uv = (uv * 0.5 + 0.5) * scale + vec2(face_id * 17.3, face_id * 31.7);
	vec2 gv = fract(cell_uv) - 0.5;
	vec2 id = floor(cell_uv);
	float rnd = hash21(id);
	if (rnd < density) {
		return 0.0;
	}
	vec2 offset = (vec2(hash21(id + 7.1), hash21(id + 13.7)) - 0.5) * 0.55;
	float d = length(gv - offset);
	float twinkle = 0.68 + 0.32 * sin(t * t_speed + rnd * 62.83);
	return smoothstep(0.11, 0.012, d) * twinkle * (0.55 + 0.45 * fract(rnd * 17.3));
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = dir.y;

	vec3 col;
	if (h >= 0.0) {
		col = mix(horizon_color.rgb, mid_sky_color.rgb, smoothstep(0.0, 0.32, h));
		col = mix(col, zenith_color.rgb, smoothstep(0.28, 0.85, h));
	} else {
		col = mix(horizon_color.rgb * 0.62, ground_color.rgb, smoothstep(0.0, -0.35, h));
	}

	float haze = exp(-abs(h - 0.08) * 10.0);
	float swirl = 0.5 + 0.5 * sin(dir.x * 4.2 + dir.z * 3.0 + TIME * 0.04);
	col += vec3(0.032, 0.048, 0.095) * haze * (0.65 + 0.35 * swirl);

	if (h > 0.02) {
		float s1 = cube_star_layer(dir, 26.0, 0.90, 1.8, TIME);
		float s2 = cube_star_layer(dir, 46.0, 0.94, 2.7, TIME);
		float star_fade = smoothstep(0.02, 0.16, h);
		col += vec3(0.86, 0.92, 1.0) * (s1 * 1.05 + s2 * 0.65) * star_fade;

		// Soft subtle diagonal moonlight glow behind north arch
		float diag = dir.x * 0.86 + h * 0.50;
		float ray1 = exp(-pow((diag + 0.22) * 14.0, 2.0));
		float ray2 = exp(-pow((diag - 0.04) * 18.0, 2.0));
		float ray_mask = smoothstep(0.05, 0.55, h) * smoothstep(-0.1, -0.85, dir.z);
		col += vec3(0.11, 0.16, 0.28) * (ray1 * 0.55 + ray2 * 0.72) * ray_mask;
	}

	COLOR = col;
}
