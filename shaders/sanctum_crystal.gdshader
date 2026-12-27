shader_type spatial;

uniform vec4 deep_color : source_color = vec4(0.79, 0.28, 0.02, 1.0);   // #c94806
uniform vec4 amber_color : source_color = vec4(1.0, 0.56, 0.10, 1.0);   // #ff8e1a
uniform vec4 highlight_color : source_color = vec4(1.0, 0.945, 0.66, 1.0); // #fff1a8
uniform float emission_boost : hint_range(0.4, 3.0) = 1.12;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	// Crisp flat-shaded diamond facet contrast from upper-right key light
	float ndl = clamp(dot(n, normalize(vec3(0.35, 0.85, 0.40))) * 0.5 + 0.5, 0.0, 1.0);
	float facet = mix(0.0, 1.0, smoothstep(0.18, 0.88, ndl));
	float fresnel = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.4);
	float pulse = 0.91 + 0.09 * sin(TIME * 2.8);

	vec3 base = mix(deep_color.rgb, amber_color.rgb, facet);
	base = mix(base, highlight_color.rgb, smoothstep(0.72, 0.96, ndl) * 0.72 + fresnel * 0.45);

	ALBEDO = base;
	METALLIC = 0.22;
	ROUGHNESS = 0.14;
	EMISSION = base * emission_boost * pulse * mix(0.72, 1.12, fresnel * 0.5 + facet * 0.5);
}
