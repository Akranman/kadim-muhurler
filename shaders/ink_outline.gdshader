shader_type spatial;
render_mode cull_front, unshaded;

uniform float outline_width : hint_range(0.0005, 0.08) = 0.0022;
uniform vec4 outline_color : source_color = vec4(0.025, 0.03, 0.06, 1.0);

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
