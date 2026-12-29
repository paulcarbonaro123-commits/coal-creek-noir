shader_type spatial;
render_mode cull_disabled;
// A cotton flag, sewn at home: a field, a stripe or a badge, and a hem. The edge on the pole keeps still and the far one doesn't.
uniform vec3 dye : source_color = vec3(0.7, 0.2, 0.15);
uniform int pattern = 0;
uniform float phase = 0.0;

void vertex() {
	float loose = UV.y;
	float t = TIME * 1.6 + phase;
	float wave = sin(t + UV.x * 5.0 + UV.y * 2.0) * 0.5 + sin(t * 0.43 + UV.x * 2.3) * 0.5;
	VERTEX.z += wave * loose * 0.075;
	VERTEX.x += sin(t * 0.6 + UV.y * 2.0) * loose * 0.02;
	NORMAL = normalize(vec3(-cos(t + UV.x * 5.0) * loose * 0.35, 0.0, 1.0));
}

void fragment() {
	vec2 p = UV;
	vec3 pale = vec3(0.74, 0.69, 0.57);
	vec3 color = dye * 0.75;
	if (pattern == 0) {
		color = mix(color, pale, step(0.34, p.y) * step(p.y, 0.66));
	} else if (pattern == 1) {
		color = mix(color, pale, step(length((p - vec2(0.5)) * vec2(1.53, 1.0)), 0.24));
		color = mix(color, dye * 0.4, step(length((p - vec2(0.5)) * vec2(1.53, 1.0)), 0.12));
	} else {
		color = mix(color, pale, step(0.5, fract(p.x * 3.0)));
	}
	float hem = step(p.x, 0.02) + step(0.98, p.x) + step(0.97, p.y);
	color *= 1.0 - 0.25 * clamp(hem, 0.0, 1.0);
	color *= 0.86 + 0.14 * sin(p.x * 420.0) * sin(p.y * 280.0);
	ALBEDO = color;
	ROUGHNESS = 0.95;
	BACKLIGHT = color * 0.35;
}
