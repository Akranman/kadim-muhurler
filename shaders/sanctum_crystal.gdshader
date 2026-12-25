shader_type spatial;

uniform vec4 crystal_color : source_color = vec4(1.0, 0.48, 0.08, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.94, 0.66, 1.0);
uniform float emission_boost : hint_range(0.5, 6.0) = 1.55;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.1);
	float pulse = 0.88 + 0.12 * sin(TIME * 3.1);
	vec3 em = mix(crystal_color.rgb, core_color.rgb, clamp(0.18 + fresnel * 0.55, 0.0, 1.0));
	ALBEDO = crystal_color.rgb;
	METALLIC = 0.25;
	ROUGHNESS = 0.14;
	EMISSION = em * emission_boost * pulse;
}
