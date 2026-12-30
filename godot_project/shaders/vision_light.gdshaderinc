// How light lands on a surface under a vision. A shader that includes this fills the four varyings in at the end of its fragment(), through vision_finish().
#include "res://shaders/vision_warp.gdshaderinc"

// The surface with its bumps, and without them. In view space.
varying vec3 v_plane;
varying vec3 v_bumps;
// The picture on it, over the same picture with only its broad tones left.
varying vec3 v_grain;
varying float v_shine;
// How tightly it's curved here, one over the radius in meters: 0 for a tabletop, 3 for a drum, 50 for the corner of a crate.
varying float v_curve;

float vision_step(float edge, float x, float soft) {
	return smoothstep(edge - soft, edge + soft, x);
}

// Three flat tones and the dark, with an edge between them as sharp as it's asked to be.
float vision_bands(float x, float hard) {
	float soft = mix(0.1, 0.006, hard);
	// Right under a lamp there are two more, or everything near one would be the same.
	return 0.1 * vision_step(0.05, x, soft * 0.4) + 0.26 * vision_step(0.2, x, soft) + 0.5 * vision_step(0.52, x, soft) + 0.7 * vision_step(1.6, x, soft * 2.0) + 1.1 * vision_step(4.0, x, soft * 4.0);
}

// The nearest of a few directions. What's rounded turns into what a knife leaves.
vec3 vision_carve(vec3 n) {
	return normalize(floor(n * 1.8 + 0.5) + n * 0.22);
}

void light() {
	float lost = vision_shape.z;
	float hard = vision_light.x;
	float reach = ATTENUATION;
	if (!LIGHT_IS_DIRECTIONAL) {
		// A lamp keeps its light closer, and what's in it is brighter.
		reach *= mix(1.0, smoothstep(0.015, 0.34, ATTENUATION) * 1.25, vision_shape.w);
	}
	// Whether this light finds the plane at all decides how much there is to see on it.
	float found = smoothstep(0.015, 0.3, dot(v_plane, LIGHT) * min(reach, 1.0));
	float keeps = mix(1.0, found, lost);
	vec3 n = normalize(mix(v_plane, v_bumps, keeps));
	float facing = clamp(dot(n, LIGHT), 0.0, 1.0);
	float soft = facing * reach;
	float flat_tone = vision_bands(facing * reach, hard);
	float tone = mix(soft, flat_tone, hard);
	if (vision_light.z > 0.0) {
		// Hatching, where the light gives out: one way, and then across it.
		vec2 px = FRAGCOORD.xy * (1080.0 / VIEWPORT_SIZE.y);
		float middle = facing * min(reach, 1.0);
		float one = abs(fract((px.x + px.y) / 7.0) - 0.5) * 2.0;
		float two = abs(fract((px.x - px.y) / 7.0) - 0.5) * 2.0;
		float ink = max(step(one, smoothstep(0.34, 0.03, middle)), step(two, smoothstep(0.13, 0.0, middle)));
		tone *= 1.0 - ink * vision_light.z * smoothstep(0.0, 0.02, middle);
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * tone * mix(vec3(1.0), v_grain, keeps) * (1.0 - METALLIC);

	vec3 h = normalize(LIGHT + VIEW);
	float rough = max(ROUGHNESS, 0.06);
	float a2 = pow(rough, 4.0);
	float nh = clamp(dot(n, h), 0.0, 1.0);
	float d = nh * nh * (a2 - 1.0) + 1.0;
	float shine = a2 / (PI * d * d) * 0.25 * facing * min(reach, 4.0) / max(0.1, pow(clamp(dot(LIGHT, h), 0.0, 1.0), 2.0) * (rough * 4.0 + 2.0) * 0.25);
	vec3 f0 = mix(vec3(0.08 * v_shine), ALBEDO, METALLIC);
	shine = mix(shine, step(0.22, shine) * min(shine, 1.6), hard);
	SPECULAR_LIGHT += LIGHT_COLOR * f0 * shine * mix(1.0, keeps, 0.85);

	// Down the very edge, on the lit side: a cut and not a glow.
	if (vision_light.y > 0.0) {
		float away = 1.0 - clamp(dot(v_plane, VIEW), 0.0, 1.0);
		float cut = smoothstep(0.62, 0.7, away) * smoothstep(-0.15, 0.25, dot(v_plane, LIGHT)) * smoothstep(0.8, 3.0, v_curve);
		SPECULAR_LIGHT += LIGHT_COLOR * min(reach, 1.0) * cut * vision_light.y * 0.1;
	}
}
