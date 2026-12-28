shader_type spatial;
render_mode wireframe, unshaded, cull_disabled;
uniform vec4 line_color : source_color = vec4(0.95, 0.62, 0.25, 1.0);
uniform float energy = 1.6;
void fragment() {
	ALBEDO = line_color.rgb * energy;
}
