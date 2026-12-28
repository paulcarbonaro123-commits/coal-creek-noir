shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
// Violet ink. `reveal` follows the V2 lamp, and at zero there is nothing there to find.
uniform sampler2D ink : filter_linear_mipmap;
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	ALBEDO = vec3(0.5, 0.3, 1.0) * 2.2;
	ALPHA = texture(ink, UV).a * reveal;
}
