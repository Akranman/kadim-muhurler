shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.82, 1.0);
uniform vec4 outer_color : source_color = vec4(0.98, 0.80, 0.10, 1.0);
uniform float mode : hint_range(0.0, 1.0) = 0.0; // 0 = thunder sky-pillar, 1 = erupting fire geyser
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float x = (UV.x - 0.5) * 2.0; // -1..1 horizontal
	float y = UV.y;               // 0 top, 1 bottom

	float life = (1.0 - smoothstep(0.55, 1.0, progress)) * smoothstep(0.0, 0.06, progress + 0.06);
	vec3 col = vec3(0.0);
	float alpha = 0.0;

	if (mode < 0.5) {
		// Mode 0: Blinding jagged sky-drop thunder pillar
		float kink = sin(y * 19.0 + TIME * 24.0) * 0.14 + sin(y * 37.0 - TIME * 31.0) * 0.06;
		float d = abs(x - kink);
		float core = 1.0 - smoothstep(0.02, 0.18, d);
		float sheath = 1.0 - smoothstep(0.08, 0.56, d);
		float base_flare = (1.0 - smoothstep(0.0, 0.85, abs(x))) * smoothstep(0.76, 1.0, y) * 0.85;
		float v_fade = smoothstep(0.0, 0.12, y);

		col = mix(outer_color.rgb, core_color.rgb, clamp(core * 1.1 + base_flare * 0.4, 0.0, 1.0));
		alpha = clamp((core * 1.0 + sheath * 0.62 + base_flare), 0.0, 1.0) * v_fade * life;
		ALBEDO = col * (1.45 + core * 0.75);
	} else {
		// Mode 1: Roaring upward-scrolling magma/fire geyser column
		float scroll = y * 5.0 + TIME * 4.5;
		float turb = sin(scroll * 3.1 + x * 4.2) * 0.16 + cos(scroll * 5.4 - x * 6.5) * 0.10;
		float width_taper = mix(0.32, 0.90, smoothstep(0.05, 0.96, y));
		float d = abs(x + turb) / max(0.22, width_taper);
		float body = 1.0 - smoothstep(0.38, 0.96, d);
		float core = 1.0 - smoothstep(0.08, 0.48, d);
		float v_fade = smoothstep(0.0, 0.25, y) * (1.0 - smoothstep(0.95, 1.0, y));

		col = mix(outer_color.rgb, core_color.rgb, clamp(core * 0.95 + (1.0 - d) * 0.25, 0.0, 1.0));
		alpha = clamp(body * 0.88 + core * 0.45, 0.0, 1.0) * v_fade * life;
		ALBEDO = col * (1.35 + core * 0.55);
	}

	ALPHA = alpha;
}
