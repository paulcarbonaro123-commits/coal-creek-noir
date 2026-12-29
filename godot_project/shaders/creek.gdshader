shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Black water in a hurry. Two layers of ripple slide along the creek at different speeds, with foam where it is shallow or in the way of something.
uniform sampler2D ripple : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_shape : hint_default_black, repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 deep : source_color = vec4(0.012, 0.018, 0.02, 1.0);
uniform vec4 foam : source_color = vec4(0.5, 0.56, 0.6, 1.0);
uniform float speed = 1.0;
void fragment() {
	// UV.y runs downstream, in meters.
	vec2 at = UV;
	vec3 a = texture(ripple, at * vec2(0.42, 0.16) + vec2(0.0, -TIME * 0.21 * speed)).rgb;
	vec3 b = texture(ripple, at * vec2(0.9, 0.34) + vec2(0.13, -TIME * 0.36 * speed)).rgb;
	NORMAL_MAP = mix(a, b, 0.5);
	NORMAL_MAP_DEPTH = 1.5;
	float z = texture(depth_texture, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float thick = max(0.0, -behind.z / behind.w + VERTEX.z);
	float streak = texture(foam_shape, at * vec2(0.5, 0.09) + vec2(0.0, -TIME * 0.13 * speed)).r;
	float fleck = texture(foam_shape, at * vec2(1.3, 0.5) + vec2(0.2, -TIME * 0.3 * speed)).r;
	float white = smoothstep(0.62, 0.86, streak * 0.55 + fleck * 0.5) * 0.65 + (1.0 - smoothstep(0.0, 0.28, thick)) * smoothstep(0.35, 0.6, fleck) * 0.7;
	ALBEDO = mix(deep.rgb, foam.rgb, clamp(white, 0.0, 1.0));
	ROUGHNESS = mix(0.07, 0.75, clamp(white, 0.0, 1.0));
	SPECULAR = 0.7;
	ALPHA = clamp(smoothstep(0.0, 0.22, thick) * 0.94 + white * 0.4, 0.0, 1.0);
}
