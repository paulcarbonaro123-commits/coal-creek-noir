shader_type spatial;
render_mode unshaded, shadows_disabled;
// Somebody else's evening, through a curtain. A figure walks from one side to the other, stops for a while, and walks back, a little out of focus.
instance uniform float seed = 0.0;
instance uniform vec3 lamp : source_color = vec3(1.0, 0.7, 0.37);
instance uniform float home = 1.0;
instance uniform float curtain = 0.0;

#ifdef VISION
#include "res://shaders/vision_warp.gdshaderinc"
#endif

float hash(float n) {
	return fract(sin(n * 91.17) * 4373.5);
}
float blob(vec2 p, vec2 at, vec2 size) {
	return length((p - at) / size) - 1.0;
}

#ifdef VISION
void vertex() {
	VERTEX = (inverse(MODEL_MATRIX) * vec4(vision_warp((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz), 1.0)).xyz;
}
#endif

void fragment() {
	// Meters, from the bottom middle of the pane.
	vec2 p = vec2((UV.x - 0.5) * 1.0, (1.0 - UV.y) * 1.4);
	float glow = 0.5 + 0.5 * exp(-2.2 * length(p - vec2(0.18 * sin(seed), 1.0)));
	vec3 color = lamp * glow * 0.62;
	// To and fro: each turn takes its own time, and there's a wait at the end of it.
	float pace = TIME * 0.11 + seed;
	float turn = floor(pace);
	float t = fract(pace);
	float gone = smoothstep(0.0, 0.42, t);
	float from = mix(-0.95, 0.75, hash(turn + seed));
	float to = mix(-0.95, 0.75, hash(turn + 1.0 + seed));
	float x = mix(from, to, gone);
	float walking = smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.38, 0.44, t)) * step(0.15, abs(to - from));
	float bob = abs(sin(TIME * 4.2)) * 0.018 * walking;
	vec2 q = p - vec2(x, bob - 0.18);
	q.x -= q.y * 0.05 * sign(to - from) * walking;
	float head = blob(q, vec2(0.0, 1.22), vec2(0.095, 0.125));
	float body = blob(q, vec2(0.0, 0.7), vec2(0.2 + 0.03 * hash(seed), 0.46));
	float arm = blob(q, vec2(0.16 + 0.07 * sin(TIME * 4.2) * walking, 0.72), vec2(0.06, 0.3));
	float shape = min(head, min(body, arm));
	float there = home * (1.0 - smoothstep(-0.12, 0.22, shape));
	color *= 1.0 - 0.8 * there;
	// Cloth over all of it: full nets, a pair pulled back, or a blind.
	float folds = 0.9 + 0.1 * sin(p.x * 60.0 + sin(p.x * 13.0 + seed) * 2.0);
	if (curtain < 0.5) {
		color *= folds * 0.82;
	} else if (curtain < 1.5) {
		float open = 0.2 + 0.12 * (1.4 - p.y);
		float drawn = smoothstep(open, open + 0.03, abs(p.x));
		color *= mix(1.0, folds * 0.42, drawn);
	} else {
		float down = step(0.75 + 0.3 * hash(seed + 3.0), p.y);
		color *= mix(1.0, 0.5 + 0.06 * sin(p.y * 130.0), down);
	}
	// The sashes, and a winter on the glass.
	float bars = step(abs(p.x), 0.02) + step(abs(p.y - 0.7), 0.025);
	color *= 1.0 - 0.9 * clamp(bars, 0.0, 1.0);
	color *= 0.75 + 0.25 * smoothstep(0.0, 0.5, p.y);
	ALBEDO = color;
}
