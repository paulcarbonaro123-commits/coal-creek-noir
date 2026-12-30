shader_type spatial;
render_mode unshaded;
// A shop window with somebody still inside: light pooled under a ceiling lamp, shelves of shadow, and glass that has sweated at the edges.
uniform vec3 lamp : source_color = vec3(1.0, 0.66, 0.31);
uniform float energy = 1.0;
uniform float bottom = 0.82;
uniform float top = 2.78;
uniform float curtain : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D grime : repeat_enable, filter_linear_mipmap;
varying vec3 at;
#ifdef VISION
#include "res://shaders/vision_warp.gdshaderinc"
#endif
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef VISION
	VERTEX = (inverse(MODEL_MATRIX) * vec4(vision_warp((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz), 1.0)).xyz;
#endif
}
void fragment() {
	float up = clamp((at.y - bottom) / (top - bottom), 0.0, 1.0);
	float along = at.x + at.z;
	float pool = 0.35 + 0.65 * pow(0.5 + 0.5 * cos(along * 1.75), 2.0);
	float light = pool * smoothstep(-0.25, 0.75, up) * (1.0 - 0.55 * smoothstep(0.75, 1.0, up));
	light *= 0.62 + 0.38 * texture(grime, vec2(along, at.y) * 0.21).r * 1.6;
	// Fog on the inside of the glass, from the sill up.
	light = mix(light, 0.3, 0.45 * (1.0 - smoothstep(0.0, 0.35, up)));
	// A half curtain on a rail, in folds.
	float cloth = curtain * step(up, 0.56);
	light *= mix(1.0, 0.2 + 0.1 * sin(along * 42.0), cloth);
	light *= 1.0 - curtain * smoothstep(0.02, 0.0, abs(up - 0.565)) * 0.9;
	ALBEDO = lamp * light * energy;
}
