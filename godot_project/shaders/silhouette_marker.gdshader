shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// The one stand-in for a person: a flat, clean silhouette in a long coat, cut from a single card. It marks a spot and a height,
// and nothing more, until a rigged model is dropped into the slot.
// The card always turns to be seen, but the figure on it doesn't: from the side it is narrow, with a brow and a nose, and only from the front is there a face to it.

uniform vec4 coat : source_color = vec4(0.05, 0.055, 0.065, 1.0);
uniform vec4 rim : source_color = vec4(0.55, 0.36, 0.2, 1.0);
uniform float breath_offset = 0.0;
// Tunn's men: a maroon dinner jacket, wider across, with a hat, a mustache and a mark on the neck. Read across a street, at night, before anybody says a word.
uniform float jacket : hint_range(0.0, 1.0) = 0.0;
uniform vec4 jacket_color : source_color = vec4(0.36, 0.045, 0.075, 1.0);
uniform float build : hint_range(0.8, 1.5) = 1.0;
uniform float fedora : hint_range(0.0, 1.0) = 0.0;
uniform float mustache : hint_range(0.0, 1.0) = 0.0;
uniform float lean : hint_range(-0.3, 0.3) = 0.0;

// Which way the head has turned from the shoulders, in radians.
uniform float head_turn = 0.0;

varying float front;
varying float aside;
varying float head_front;
varying float head_aside;

float blend(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}
float capsule(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - mix(ra, rb, h);
}

void vertex() {
	// Turn to the camera about the body's own upright, so it never lies down by accident.
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 to_camera = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 side = cross(up, to_camera);
	side = length(side) > 0.001 ? normalize(side) : normalize(MODEL_MATRIX[0].xyz);
	vec3 face = normalize(cross(side, up));
	vec3 ahead = normalize(MODEL_MATRIX[2].xyz);
	front = dot(ahead, normalize(face));
	aside = dot(ahead, side);
	vec3 looks = ahead * cos(head_turn) + cross(up, ahead) * sin(head_turn);
	head_front = dot(looks, face);
	head_aside = dot(looks, side);
	mat4 turned = mat4(vec4(side * length(MODEL_MATRIX[0].xyz), 0.0), vec4(MODEL_MATRIX[1].xyz, 0.0), vec4(face, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * turned;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	// x: -0.5 to 0.5 across a card one body-height square. y: 0 at the feet, 1 at the crown.
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float breath = sin(TIME * 1.3 + breath_offset) * 0.003;
	p.x -= lean * p.y * p.y;
	float turn = abs(aside);
	vec2 brow = vec2(p.x - head_aside * 0.016, p.y);
	p.x /= mix(1.0, 0.7, turn) * mix(1.0, build, smoothstep(0.3, 0.6, p.y) * (1.0 - smoothstep(0.8, 0.86, p.y)) + 0.35 * step(p.y, 0.3));
	float x = abs(p.x);

	float head = length((brow - vec2(0.0, 0.925)) / vec2(0.052, 0.07)) - 1.0;
	head *= 0.052;
	// A nose, on the side he is looking.
	head = blend(head, capsule(brow, vec2(head_aside * 0.03, 0.922), vec2(head_aside * 0.066, 0.908), 0.016, 0.007), 0.012);
	if (fedora > 0.5) {
		vec2 hat = brow - vec2(head_aside * 0.006, 0.0);
		float brim = capsule(hat, vec2(-0.088, 0.957), vec2(0.088, 0.957), 0.0075, 0.0075);
		float crown = max(max(abs(hat.x) - mix(0.05, 0.043, clamp((hat.y - 0.955) / 0.05, 0.0, 1.0)), hat.y - 1.0 + 0.25 * abs(hat.x)), 0.955 - hat.y);
		head = min(head, min(brim, crown));
	}
	float neck = capsule(p, vec2(0.0, 0.8), vec2(0.0, 0.89), 0.034, 0.028);
	float shoulders = capsule(vec2(x, p.y), vec2(0.0, 0.8 + breath), vec2(0.105, 0.775 + breath), 0.042, 0.034);
	float body = capsule(p, vec2(0.0, 0.76), vec2(0.0, 0.42), 0.098 + breath, 0.09);
	float hem = capsule(p, vec2(0.0, 0.45), vec2(0.0, 0.27), 0.085, 0.112);
	hem = max(hem, 0.2 - p.y);
	float arm = capsule(vec2(x, p.y), vec2(0.13, 0.76), vec2(0.152, 0.47), 0.036, 0.024);
	float leg = capsule(vec2(x, p.y), vec2(0.048, 0.3), vec2(0.05, 0.035), 0.042, 0.03);
	float shoe = capsule(vec2(x, p.y), vec2(0.045, 0.018), vec2(0.075, 0.016), 0.022, 0.017);

	float shape = blend(blend(head, neck, 0.02), shoulders, 0.045);
	shape = blend(shape, body, 0.05);
	shape = blend(shape, hem, 0.05);
	shape = blend(shape, arm, 0.012);
	shape = min(shape, blend(leg, shoe, 0.02));
	if (shape > 0.0) {
		discard;
	}
	float edge = smoothstep(-0.016, 0.0, shape);
	// Round it off a little, so lamps on one side light one side.
	NORMAL = normalize(vec3(p.x * 4.0, 0.15, 1.0));
	ALBEDO = mix(coat.rgb, rim.rgb * 0.5, edge * 0.55);
	// A little light on his face, and a collar. From behind there is neither.
	float facing = smoothstep(0.25, 0.8, front);
	float looking = smoothstep(0.25, 0.8, head_front);
	float face = 1.0 - smoothstep(0.6, 1.0, length((brow - vec2(head_aside * 0.012, 0.918)) / vec2(0.036, 0.046)));
	float collar = step(abs(p.x), (p.y - 0.72) * 0.34) * step(p.y, 0.832) * step(0.72, p.y);
	ALBEDO = mix(ALBEDO, vec3(0.36, 0.25, 0.19), face * looking * 0.8);
	ALBEDO = mix(ALBEDO, vec3(0.34, 0.32, 0.29), collar * facing * 0.7);
	if (jacket > 0.0) {
		float cloth = step(0.4, p.y) * step(p.y, 0.835) * jacket;
		vec3 wool = jacket_color.rgb * (0.75 + 0.5 * edge);
		ALBEDO = mix(ALBEDO, wool, cloth);
		// Black lapels, a white front, and a tie. Only from the front.
		float lapel = step(abs(p.x), (p.y - 0.56) * 0.3) * step(p.y, 0.832) * step(0.56, p.y);
		float shirt = step(abs(p.x), (p.y - 0.62) * 0.17) * step(p.y, 0.832) * step(0.62, p.y);
		ALBEDO = mix(ALBEDO, vec3(0.02, 0.015, 0.018), lapel * facing * jacket);
		ALBEDO = mix(ALBEDO, vec3(0.5, 0.47, 0.42), shirt * facing * jacket);
		float bow = step(abs(p.x), 0.026) * step(abs(p.y - 0.818), 0.004 + abs(p.x) * 0.32);
		ALBEDO = mix(ALBEDO, vec3(0.01), bow * facing * jacket);
		// The goat: two horns and a beard, on the side of the neck.
		vec2 g = p - vec2(0.022, 0.85);
		float horns = step(abs(abs(g.x) - 0.004 - max(g.y, 0.0) * 0.5), 0.0018) * step(abs(g.y), 0.011);
		ALBEDO = mix(ALBEDO, vec3(0.75, 0.6, 0.35), horns * jacket * step(-0.3, front));
		float band = step(0.957, brow.y) * step(brow.y, 0.97) * step(abs(brow.x), 0.052) * fedora;
		ALBEDO = mix(ALBEDO, jacket_color.rgb * 1.3, band);
	}
	float lip = step(abs(p.x), 0.024) * step(abs(p.y - 0.902 + p.x * p.x * 9.0), 0.0045);
	ALBEDO = mix(ALBEDO, vec3(0.01), lip * looking * mustache);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
