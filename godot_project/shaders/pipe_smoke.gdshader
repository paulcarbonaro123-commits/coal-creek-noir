shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;
// Smoke off a pipe, a foot from his eyes: three threads that start together at the bowl, lean on each other, and come apart. Drawn with the same lens as the pipe, or it would leave from
// somewhere beside it.

uniform float amount : hint_range(0.0, 1.0) = 0.0;
// 1 over the tangent of half of FirstPersonArm.LENS.
uniform float lens = 1.804;
uniform vec4 tint : source_color = vec4(0.62, 0.68, 0.78, 1.0);

void vertex() {
	vec3 root = MODELVIEW_MATRIX[3].xyz;
	VERTEX = root + VERTEX;
	VERTEX.xy *= lens / abs(PROJECTION_MATRIX[1][1]);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

float thread(vec2 p, float seed) {
	float up = p.y;
	float rise = TIME * 0.34;
	// Straight off the bowl, and then less and less so.
	float loose = smoothstep(0.05, 0.9, up);
	float bend = sin(up * 7.0 - rise * 4.1 + seed) * 0.13 + sin(up * 15.0 - rise * 7.3 + seed * 2.7) * 0.055 + sin(up * 3.1 - rise * 1.7 + seed * 1.3) * 0.12;
	float off = abs(p.x - bend * loose - 0.03 * up);
	float wide = mix(0.012, 0.085, up * up) * (0.7 + 0.5 * sin(up * 9.0 - rise * 5.0 + seed * 4.0));
	float line = exp(-off * off / (wide * wide));
	// Thin where it's stretched, and folded over itself where it isn't.
	return line * (0.55 + 0.45 * sin(up * 12.0 - rise * 6.0 + seed * 3.0)) * mix(1.0, 0.4, up);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float smoke = thread(p, 0.0) * 0.6 + thread(p, 2.1) * 0.45 + thread(p, 4.4) * 0.35;
	smoke *= smoothstep(0.0, 0.05, p.y) * (1.0 - smoothstep(0.55, 1.0, p.y)) * (1.0 - smoothstep(0.36, 0.5, abs(p.x)));
	ALBEDO = tint.rgb;
	ALPHA = clamp(smoke * amount * 0.5, 0.0, 1.0);
}
