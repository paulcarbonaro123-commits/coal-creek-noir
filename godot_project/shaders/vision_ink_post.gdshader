shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// A pen, and layers of mist, over everything that's solid. It lies in front of the camera and is blended on, so fire, glass and smoke are still there under it.
// The line is weighted by shadow: where there's light on an edge there's no line at all, and it swells going into the dark.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D normals : hint_normal_roughness_texture, repeat_disable, filter_nearest;
// calligraphic_ink_weight, 0 to 1. At 1 the heaviest line is about five pixels, at 1080.
uniform float ink_weight = 0.0;
uniform vec3 ink_color : source_color = vec3(0.012, 0.011, 0.014);
// haze_slab_stepping: how many sheets of mist there are between here and the end of the street. 0 is none.
uniform float slabs = 0.0;
uniform float haze_from = 14.0;
uniform float haze_to = 140.0;
uniform float haze_most = 0.92;
// Something solid never goes all the way into it: there's always a shape.
uniform float haze_on_solid = 0.6;
uniform vec3 haze_near : source_color = vec3(0.1, 0.12, 0.16);
uniform vec3 haze_far : source_color = vec3(0.3, 0.35, 0.42);

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

vec3 spot(vec2 uv, mat4 unproject) {
	vec4 p = unproject * vec4(uv * 2.0 - 1.0, texture(depths, uv).r, 1.0);
	return p.xyz / p.w;
}
vec3 facing(vec2 uv) {
	return normalize(texture(normals, uv).xyz * 2.0 - 1.0);
}
float light_at(vec2 uv, float blur) {
	return dot(textureLod(screen, uv, blur).rgb, vec3(0.3, 0.59, 0.11));
}
float wobble(vec2 p) {
	return 0.5 + 0.25 * sin(p.x * 0.031 + sin(p.y * 0.017) * 2.1) + 0.25 * sin(p.y * 0.043 + sin(p.x * 0.023) * 1.7);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float raw = texture(depths, uv).r;
	bool sky = raw <= 0.000001;
	vec3 here = spot(uv, INV_PROJECTION_MATRIX);
	float far = sky ? 4000.0 : -here.z;
	float scale = VIEWPORT_SIZE.y / 1080.0;

	float ink = 0.0;
	if (ink_weight > 0.0 && !sky) {
		// How dark it is round here, and not on this one pixel.
		float around = light_at(uv, 4.0);
		float dark = 1.0 - smoothstep(0.035, 0.2, around);
		float wide = ink_weight * dark * (0.55 + 0.6 * wobble(FRAGCOORD.xy)) * 2.6;
		// Finer further off, like anything drawn with one pen.
		wide *= mix(1.0, 0.4, smoothstep(8.0, 45.0, far));
		if (wide > 0.3) {
			// A line thinner than a pixel is a paler one, or it would come out as dots.
			vec2 step_by = vec2(max(wide, 1.25) * scale) / VIEWPORT_SIZE;
			vec3 n = facing(uv);
			float slope = max(0.12, abs(dot(n, normalize(-here))));
			float edge = 0.0;
			float crease = 0.0;
			for (int i = 0; i < 4; i++) {
				vec2 off = (i == 0 ? vec2(1.0, 0.0) : i == 1 ? vec2(0.0, 1.0) : i == 2 ? vec2(0.7, 0.7) : vec2(0.7, -0.7)) * step_by;
				vec3 a = spot(uv + off, INV_PROJECTION_MATRIX);
				vec3 b = spot(uv - off, INV_PROJECTION_MATRIX);
				// A surface going away evenly isn't an edge. A jump in it is.
				edge = max(edge, abs(a.z + b.z - 2.0 * here.z) / (far * 0.02 / slope + 0.02));
				float together = step(abs(a.z - b.z), far * 0.06 + 0.05);
				crease = max(crease, (1.0 - dot(facing(uv + off), facing(uv - off))) * together);
			}
			ink = max(smoothstep(0.8, 1.6, edge), smoothstep(0.3, 0.7, crease) * 0.9) * smoothstep(0.3, 1.25, wide);
		}
	}

	// Sheets of mist, each one flat, with a clear edge to it.
	float haze = 0.0;
	vec3 mist = haze_near;
	if (slabs > 0.0) {
		float along = clamp((far - haze_from) / (haze_to - haze_from), 0.0, 1.0);
		along = pow(along, 0.62) * slabs;
		float which = floor(along) + smoothstep(0.86, 1.0, fract(along));
		haze = clamp(which / slabs, 0.0, 1.0);
		mist = mix(haze_near, haze_far, haze);
		haze *= haze_on_solid;
		if (sky) {
			// It thins out going up, so there's something for a chimney to stand against.
			vec3 look = normalize((INV_VIEW_MATRIX * vec4(here, 0.0)).xyz);
			haze = mix(1.0, 0.35, smoothstep(0.0, 0.75, look.y));
			// The photograph has a street lamp of its own in it, over the trees. Not here.
			haze = max(haze, smoothstep(0.12, 0.4, light_at(uv, 2.0)) * 1.08);
		}
		haze *= haze_most;
		// A lamp is a lamp, however much there is in front of it.
		haze *= sky ? 1.0 : 1.0 - smoothstep(0.55, 1.1, light_at(uv, 0.0));
	}
	ALBEDO = mix(mist, ink_color, ink);
	ALPHA = clamp(haze + ink * (1.0 - haze * 0.75), 0.0, 1.0);
}
