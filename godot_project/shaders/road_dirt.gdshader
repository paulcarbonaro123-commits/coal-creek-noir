shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Salt and road spray over a finished vehicle: thick at the sills, streaked above, gone at the roof.
uniform sampler2D grime : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 dirt : source_color = vec4(0.23, 0.2, 0.17, 1.0);
uniform float top = 2.6;
varying vec3 spot;
varying vec3 facing;
#ifdef VISION
#include "res://shaders/vision_warp.gdshaderinc"
#endif
void vertex() {
#ifdef VISION
	VERTEX = (inverse(MODEL_MATRIX) * vec4(vision_warp((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz), 1.0)).xyz;
#endif
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 side = abs(facing.x) > abs(facing.z) ? spot.zy : spot.xy;
	float blot = texture(grime, side * 0.55).r;
	float streak = texture(grime, side * vec2(2.3, 0.16)).r;
	float low = 1.0 - smoothstep(0.25, top, spot.y);
	float wear = smoothstep(0.35, 1.0, low * 0.9 + (0.8 - blot) * 0.5 + (0.75 - streak) * 0.55);
	ALBEDO = mix(dirt.rgb, vec3(0.5, 0.52, 0.54), smoothstep(0.75, 1.0, blot) * low * 0.6);
	NORMAL_MAP = texture(bumps, side * 0.9).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	ROUGHNESS = 0.92;
	ALPHA = wear * 0.72;
}
