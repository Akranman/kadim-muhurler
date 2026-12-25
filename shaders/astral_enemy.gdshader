shader_type spatial;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform vec4 accent_color : source_color = vec4(0.45, 0.55, 1.0, 1.0);
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float burn_amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_local_pos;

float hash31(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	vec3 tex = texture(albedo_tex, UV).rgb;
	float lum = dot(tex, vec3(0.299, 0.587, 0.114));

	// Glossy midnight-indigo obsidian enemy armor (inspired by ss.png shadow figure)
	vec3 obsidian = mix(vec3(0.04, 0.055, 0.12), vec3(0.145, 0.175, 0.32), lum);
	float gold_hint = smoothstep(0.65, 0.90, lum) * step(tex.b + 0.15, tex.r);
	obsidian = mix(obsidian, vec3(0.86, 0.68, 0.32), gold_hint * 0.65);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.3);
	vec3 rim = mix(vec3(0.48, 0.60, 1.0), accent_color.rgb, 0.55) * fresnel * 1.45;

	// Animated arcane rune veins
	float vein_wave = abs(sin(v_local_pos.y * 14.0 + TIME * 2.6 + sin(v_local_pos.x * 9.0) * 1.4));
	float vein = (1.0 - smoothstep(0.04, 0.14, vein_wave)) * smoothstep(0.35, 0.65, lum);
	vec3 rune_em = accent_color.rgb * vein * 1.85;

	vec3 burn_em = vec3(1.0, 0.42, 0.06) * burn_amount * (1.2 + 0.4 * sin(TIME * 14.0 + v_local_pos.y * 8.0));
	vec3 flash_em = vec3(1.0, 0.97, 0.92) * hit_flash * 2.4;

	ALBEDO = mix(obsidian, vec3(1.0), hit_flash * 0.65);
	METALLIC = 0.54;
	ROUGHNESS = 0.25;
	EMISSION = rim + rune_em + burn_em + flash_em;
}
