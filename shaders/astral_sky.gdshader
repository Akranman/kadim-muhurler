shader_type sky;

uniform vec4 zenith_color : source_color = vec4(0.018, 0.028, 0.075, 1.0);
uniform vec4 mid_sky_color : source_color = vec4(0.055, 0.082, 0.165, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.11, 0.15, 0.27, 1.0);
uniform vec4 ground_color : source_color = vec4(0.022, 0.032, 0.062, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float star_layer(vec2 uv, float scale, float density, float t_speed) {
	vec2 gv = fract(uv * scale) - 0.5;
	vec2 id = floor(uv * scale);
	float rnd = hash21(id);
	if (rnd < density) {
		return 0.0;
	}
	vec2 offset = vec2(hash21(id + 7.1), hash21(id + 13.7)) - 0.5;
	float d = length(gv - offset * 0.55);
	float twinkle = 0.65 + 0.35 * sin(TIME * t_speed + rnd * 62.83);
	return smoothstep(0.14, 0.015, d) * twinkle * (0.6 + 0.4 * fract(rnd * 17.3));
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = dir.y;

	vec3 col;
	if (h >= 0.0) {
		col = mix(horizon_color.rgb, mid_sky_color.rgb, smoothstep(0.0, 0.28, h));
		col = mix(col, zenith_color.rgb, smoothstep(0.24, 0.85, h));
	} else {
		col = mix(horizon_color.rgb * 0.65, ground_color.rgb, smoothstep(0.0, -0.35, h));
	}

	// Drifting cosmic twilight haze near horizon
	float haze = exp(-abs(h - 0.09) * 9.0);
	float swirl = 0.5 + 0.5 * sin(dir.x * 4.5 + dir.z * 3.2 + TIME * 0.05);
	col += vec3(0.045, 0.068, 0.145) * haze * (0.6 + 0.4 * swirl);

	// 2-layer twinkling starfield in upper hemisphere
	if (h > 0.03) {
		vec2 sky_uv = vec2(atan(dir.x, dir.z) * 0.159155 + 0.5, asin(clamp(h, -1.0, 1.0)) * 0.63662);
		float s1 = star_layer(sky_uv, 62.0, 0.94, 1.9);
		float s2 = star_layer(sky_uv + vec2(0.37, 0.19), 118.0, 0.965, 2.8);
		float star_fade = smoothstep(0.03, 0.18, h);
		col += vec3(0.84, 0.91, 1.0) * (s1 * 1.15 + s2 * 0.72) * star_fade;

		// 3 subtle diagonal heavenly moonlight shafts (matching ss.png)
		float diag = dir.x * 0.86 + h * 0.50;
		float ray1 = exp(-pow((diag + 0.22) * 14.0, 2.0));
		float ray2 = exp(-pow((diag - 0.04) * 18.0, 2.0));
		float ray3 = exp(-pow((diag - 0.31) * 12.0, 2.0));
		float ray_mask = smoothstep(0.05, 0.55, h) * smoothstep(-0.1, -0.85, dir.z);
		col += vec3(0.18, 0.26, 0.48) * (ray1 * 0.65 + ray2 * 0.90 + ray3 * 0.50) * ray_mask;
	}

	COLOR = col;
}
