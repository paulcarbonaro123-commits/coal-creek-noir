shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
// Goes over anything that can be climbed: cold moonlight along its edges, and chalk and road salt where gloves have scuffed it.
// It is up within about twelve meters, or a little further off along the line he is looking, and gone otherwise.
uniform sampler2D grime : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 moon : source_color = vec4(0.62, 0.74, 0.92, 1.0);
uniform vec4 chalk : source_color = vec4(0.74, 0.74, 0.71, 1.0);
uniform float near = 5.0;
uniform float far = 12.0;
uniform float gaze_far = 30.0;
varying vec3 spot;
#ifdef VISION
#include "res://shaders/vision_warp.gdshaderinc"
#endif
void vertex() {
#ifdef VISION
	VERTEX = (inverse(MODEL_MATRIX) * vec4(vision_warp((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz), 1.0)).xyz;
#endif
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 to = spot - CAMERA_POSITION_WORLD;
	float off = length(to);
	float close = 1.0 - smoothstep(near, far, off);
	float gaze = smoothstep(0.965, 0.996, dot(to / max(off, 0.001), CAMERA_DIRECTION_WORLD)) * (1.0 - smoothstep(gaze_far * 0.6, gaze_far, off));
	float up = max(close, gaze * 0.75);
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.4);
	// Scuffs at about the spacing of a man's hands, broken up by what a winter does.
	float blot = texture(grime, vec2(spot.x + spot.z, spot.y) * vec2(1.9, 0.75)).r;
	float reach = 0.5 + 0.5 * sin((spot.y + (spot.x + spot.z) * 0.35) * 8.6);
	float scuff = smoothstep(0.3, 1.15, reach * 0.4 + (1.0 - blot) * 0.95);
	ALBEDO = mix(chalk.rgb, moon.rgb, edge);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	EMISSION = moon.rgb * (edge * 0.07 + scuff * 0.006) * up;
	ALPHA = clamp(scuff * 0.2 + edge * 0.24, 0.0, 0.36) * up;
}
