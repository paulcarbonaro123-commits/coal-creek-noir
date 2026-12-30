shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Paint, chalk or coal dust on a wall that was there first. The wall's own mortar shows through it, and it has come away in flakes.
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wall : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grime : source_color, filter_linear_mipmap, repeat_enable;
uniform float repeat_size = 1.0;
uniform float peel : hint_range(0.0, 1.0) = 0.3;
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
	// The same mapping the wall uses, so a mortar line here is a mortar line there.
	vec2 at = (abs(facing.x) > abs(facing.z) ? vec2(-spot.z, -spot.y) : vec2(spot.x, -spot.y)) / repeat_size;
	vec4 paint = texture(art, UV);
	vec3 under = texture(wall, at).rgb;
	float light = dot(under, vec3(0.3, 0.59, 0.11));
	float usual = dot(textureLod(wall, at, 8.0).rgb, vec3(0.3, 0.59, 0.11));
	float broad = texture(grime, at * repeat_size * 0.23).g;
	float fine = texture(grime, at * repeat_size * 1.3 + 0.37).g;
	float middle = dot(textureLod(grime, vec2(0.5), 9.0).rgb, vec3(0.3, 0.59, 0.11));
	float flake = 0.5 + (broad - middle) * 4.6 + (fine - middle) * 3.4 + (light - usual) * 1.5;
	float stays = smoothstep(peel - 0.07, peel + 0.1, flake);
	ALBEDO = paint.rgb * clamp(0.72 + 0.4 * light / max(usual, 0.02), 0.6, 1.25);
	ALPHA = paint.a * stays * 0.93;
	NORMAL_MAP = texture(bumps, at).rgb;
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
}
