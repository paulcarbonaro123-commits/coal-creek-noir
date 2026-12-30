// What a vision does to the shape of things. Everything is worked out in the world, so a wall, the pipe on it, the paint on that and the lit window next door all move together.
// Nothing under head height moves, because what he can walk into doesn't. VisionDirector sets the numbers, and lets go of them as he climbs.

// x: how much steeper than life it goes up over EAVES, less one. y: how far it leans. z: how far roofs and beams sag. w: not used.
global uniform vec4 vision_arch;
// x: how wide and low a car sits, and how a coat hangs. y: planes. z: detail lost in shadow. w: how tightly a lamp keeps its light.
global uniform vec4 vision_shape;
// x: how hard light stops. y: the bright cut along an edge. z: hatching. w: how far off detail goes as well.
global uniform vec4 vision_light;
global uniform vec4 vision_edge : source_color;

// What it is, and where: xyz is the ground under it. w is 0 for the street, 1 a car, 2 a person, 3 something upright, and 9 for what's been put there by the vision itself.
instance uniform vec4 vision_root = vec4(0.0);
// xyz: which way is across it. w: how tall it is.
instance uniform vec4 vision_side = vec4(1.0, 0.0, 0.0, 1.0);

const float EAVES = 5.6;
const float HEAD_HIGH = 2.6;
// The most of a building that's stretched. Anything over that only goes up with it.
const float STOREYS = 6.0;

vec3 vision_street(vec3 spot_at) {
	float over = clamp(spot_at.y - EAVES, 0.0, STOREYS);
	spot_at.y += over * vision_arch.x;
	float high = max(spot_at.y - HEAD_HIGH, 0.0);
	if (high > 0.0 && vision_arch.y + vision_arch.z > 0.0) {
		// In over the road, whichever of the two roads it's on, and a little sideways, never the same way for long.
		float road = spot_at.z > 30.0 ? 53.5 : 0.0;
		float in_over = -clamp((spot_at.z - road) / 6.0, -1.0, 1.0);
		float crooked = sin(spot_at.x * 0.27 + 1.1) * 0.85 + sin(spot_at.x * 0.11 - 0.6) * 0.4;
		spot_at.z += in_over * high * vision_arch.y * 0.75;
		spot_at.x += crooked * high * vision_arch.y;
		spot_at.y -= (0.5 + 0.5 * sin(spot_at.x * 0.62 + 0.4)) * high * vision_arch.z * 0.22;
	}
	return spot_at;
}

vec3 vision_warp(vec3 spot_at) {
	float kind = vision_root.w;
	if (kind > 8.5) {
		return spot_at;
	}
	float much = vision_shape.x;
	if (kind < 0.5 || much == 0.0) {
		return vision_street(spot_at);
	}
	vec3 p = spot_at - vision_root.xyz;
	vec3 side = vision_side.xyz;
	float up = p.y / max(vision_side.w, 0.01);
	if (kind < 1.5) {
		// Wider, most of all at the wheels, and the roof comes down over the doors.
		p += side * dot(p, side) * much * mix(0.24, 0.12, clamp(up, 0.0, 1.0));
		float belt = 0.56 * vision_side.w;
		p.y = min(p.y, belt) * (1.0 - 0.07 * much) + max(p.y - belt, 0.0) * (1.0 - 0.42 * much);
	} else if (kind < 2.5) {
		// Shoulders, and then nothing much till the hem.
		float shoulders = smoothstep(0.42, 0.8, up) * (1.0 - smoothstep(0.83, 0.89, up));
		float hem = 1.0 - smoothstep(0.1, 0.5, up);
		p.xz *= 1.0 + much * (0.22 * shoulders - 0.13 * hem - 0.07 * smoothstep(0.87, 0.92, up));
	} else {
		p.xz *= 1.0 + much * 0.2 * (clamp(up, 0.0, 1.0) - 0.5);
	}
	return vision_street(p + vision_root.xyz);
}
