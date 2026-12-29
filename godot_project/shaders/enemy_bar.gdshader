shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
// How much is left in a man who has started something: one thin bar over his hat, cut into rounds. It faces whoever is looking, and it's the same size on screen from two
// meters to eight, then shrinks.
uniform float full : hint_range(0.0, 1.0) = 1.0;
uniform float ghost : hint_range(0.0, 1.0) = 1.0;
uniform float cuts = 4.0;
uniform float shown : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tint : source_color = vec3(0.76, 0.2, 0.16);
// A second line along the top, for somebody a plain round doesn't get through to.
uniform float lead : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float grow = clamp(distance(at, CAMERA_POSITION_WORLD) / 5.0, 0.55, 1.6);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * grow, INV_VIEW_MATRIX[1] * grow, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV;
	float edge = step(0.012, p.x) * step(p.x, 0.988) * step(0.16, p.y) * step(p.y, 0.84);
	float x = (p.x - 0.012) / 0.976;
	vec3 color = vec3(0.012);
	color = mix(color, vec3(0.9, 0.72, 0.55), edge * step(x, ghost));
	color = mix(color, tint, edge * step(x, full));
	float cut = step(0.035 * cuts / 4.0, abs(fract(x * cuts + 0.5) - 0.5) * 2.0);
	color *= mix(1.0, mix(0.25, 1.0, cut), edge);
	color = mix(color, vec3(0.52, 0.62, 0.7), lead * edge * step(p.y, 0.36));
	ALBEDO = color;
	ALPHA = shown * mix(0.62, 0.95, edge * step(x, max(full, ghost)));
}
