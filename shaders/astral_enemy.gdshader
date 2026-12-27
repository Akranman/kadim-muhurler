shader_type spatial;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform vec4 accent_color : source_color = vec4(0.32, 0.74, 1.0, 1.0);
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float burn_amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	vec3 tex = texture(albedo_tex, UV).rgb;
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndl = clamp(dot(n, normalize(vec3(0.45, 0.80, 0.42))) * 0.5 + 0.5, 0.0, 1.0);
	float cel = 0.68 + 0.22 * step(0.36, ndl) + 0.22 * step(0.72, ndl);
	vec3 armor_col = tex * cel;

	// Detect brushed antique gold swatches so trims gleam cleanly
	float warmth = max(0.0, tex.r - tex.b);
	float is_gold = smoothstep(0.18, 0.36, warmth) * smoothstep(0.30, 0.56, tex.r);

	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float ink_edge = smoothstep(0.14, 0.30, ndv);
	float fresnel = pow(1.0 - ndv, 2.2);
	vec3 rim = mix(vec3(0.55, 0.70, 1.0), accent_color.rgb, 0.65) * fresnel * 1.10;

	// Localized torso/ribcage astral core glow (no zebra stripes across helmets/weapons!)
	float core_d = length(v_local_pos - vec3(0.0, 1.02, 0.0));
	float core_glow = (1.0 - smoothstep(0.10, 0.34, core_d)) * (1.0 - is_gold);
	float core_pulse = 0.85 + 0.15 * sin(TIME * 3.4);
	vec3 core_em = accent_color.rgb * core_glow * 0.85 * core_pulse;

	vec3 burn_em = vec3(1.0, 0.42, 0.06) * burn_amount * (1.1 + 0.35 * sin(TIME * 14.0 + v_local_pos.y * 8.0));
	vec3 flash_em = vec3(0.95, 0.92, 0.85) * hit_flash * 0.58;

	vec3 base_col = mix(armor_col, vec3(0.96, 0.94, 0.88), hit_flash * 0.42);
	// Single-pass dark comic ink silhouette contour
	ALBEDO = mix(vec3(0.02, 0.025, 0.05), base_col, ink_edge);
	METALLIC = mix(0.38, 0.90, is_gold);
	ROUGHNESS = mix(0.34, 0.22, is_gold);
	EMISSION = (rim + core_em) * ink_edge + burn_em + flash_em;
}
