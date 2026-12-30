shader_type spatial;
render_mode skip_vertex_transform, cull_back;
// One surface for everything, while a vision is on: a wall, a car, a coat or a gun, wearing the maps it always wore. VisionDirector builds one of these from each StandardMaterial3D on the
// street and puts the old one back afterward. It makes the variants by adding lines under this one: TRIPLANAR, WORLD_MAPPED, CUTOUT, CLOSE_LENS.
//VARIANT
#include "res://shaders/vision_light.gdshaderinc"

uniform sampler2D albedo_map : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roughness_map : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_map : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform sampler2D ao_map : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform sampler2D emission_map : source_color, hint_default_black, repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
// Its own color, when it's sharing a material with everything else that's only a different color.
instance uniform vec4 vision_dye : source_color = vec4(1.0);
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);
uniform float bump = 0.0;
uniform float rough = 1.0;
uniform float metal = 0.0;
uniform float gloss = 0.5;
uniform vec4 rough_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 metal_channel = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 ao_channel = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
// The color is a tint for the picture, and not something on top of it.
uniform bool emission_times = false;
uniform bool painted_by_vertex = false;
uniform float cut_at = 0.5;
uniform float lens = 58.0;
uniform float clip = 0.12;

varying vec3 v_at;
varying vec3 v_mapped;

void vertex() {
	vec3 at = vision_warp((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
#ifdef CLOSE_LENS
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
	v_at = at;
#ifdef WORLD_MAPPED
	// From where it's ended up, so a brick on a taller wall is still the size of a brick.
	v_mapped = at * uv_scale + uv_offset;
#else
	v_mapped = VERTEX * uv_scale + uv_offset;
#endif
#ifndef TRIPLANAR
	UV = UV * uv_scale.xy + uv_offset.xy;
#endif
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
#ifdef CLOSE_LENS
	float flip = sign(PROJECTION_MATRIX[1][1]);
	float aspect = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0];
	float f = flip / tan(lens * PI / 360.0);
	PROJECTION_MATRIX[0][0] = f / aspect;
	PROJECTION_MATRIX[1][1] = f;
	Z_CLIP_SCALE = clip;
#endif
}

// How far down the mips to go for a picture `across` pixels wide: what's left is where it's light and where it's dark. Counted from the top one that's loaded.
float broad(sampler2D map, float across) {
	return max(0.0, log2(float(textureSize(map, 0).x) / across));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 across = dFdx(VERTEX);
	vec3 down = dFdy(VERTEX);
	vec3 face = normalize(cross(across, down));
	face = dot(face, n) < 0.0 ? -face : face;
	v_curve = max(length(dFdx(n)) / max(length(across), 1e-5), length(dFdy(n)) / max(length(down), 1e-5));

	// What it's wearing.
	vec4 paint;
	vec3 tones;
	vec4 rough_at;
	vec4 metal_at;
	vec4 ao_at;
	vec3 bent = n;
#ifdef TRIPLANAR
#ifdef WORLD_MAPPED
	mat3 to_view = mat3(VIEW_MATRIX);
#else
	mat3 to_view = mat3(VIEW_MATRIX) * mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
#endif
	vec3 own = n * to_view;
	vec3 w = pow(abs(own), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec2 a = vec2(-v_mapped.z, -v_mapped.y);
	vec2 b = vec2(v_mapped.x, v_mapped.z);
	vec2 c = vec2(v_mapped.x, -v_mapped.y);
	paint = texture(albedo_map, a) * w.x + texture(albedo_map, b) * w.y + texture(albedo_map, c) * w.z;
	float deep = broad(albedo_map, 5.0);
	tones = textureLod(albedo_map, a, deep).rgb * w.x + textureLod(albedo_map, b, deep).rgb * w.y + textureLod(albedo_map, c, deep).rgb * w.z;
	rough_at = texture(roughness_map, a) * w.x + texture(roughness_map, b) * w.y + texture(roughness_map, c) * w.z;
	metal_at = texture(metal_map, a) * w.x + texture(metal_map, b) * w.y + texture(metal_map, c) * w.z;
	ao_at = texture(ao_map, a) * w.x + texture(ao_map, b) * w.y + texture(ao_map, c) * w.z;
	if (bump > 0.0) {
		vec2 na = (texture(normal_map, a).xy * 2.0 - 1.0) * w.x;
		vec2 nb = (texture(normal_map, b).xy * 2.0 - 1.0) * w.y;
		vec2 nc = (texture(normal_map, c).xy * 2.0 - 1.0) * w.z;
		vec3 push = vec3(nb.x + nc.x, na.y + nc.y, -na.x - nb.y);
		bent = normalize(n + to_view * push * bump);
	}
#else
	paint = texture(albedo_map, UV);
	tones = textureLod(albedo_map, UV, broad(albedo_map, 40.0)).rgb;
	rough_at = texture(roughness_map, UV);
	metal_at = texture(metal_map, UV);
	ao_at = texture(ao_map, UV);
	if (bump > 0.0) {
		// The way the picture runs across the surface, from how it changes between pixels, so a mesh with no tangents is no trouble.
		vec2 u1 = dFdx(UV);
		vec2 u2 = dFdy(UV);
		vec3 p2 = cross(down, n);
		vec3 p1 = cross(n, across);
		vec3 t = p2 * u1.x + p1 * u2.x;
		vec3 s = p2 * u1.y + p1 * u2.y;
		float turned = sign(dot(cross(across, down), n));
		float size = inversesqrt(max(max(dot(t, t), dot(s, s)), 1e-20));
		vec2 bumps = (texture(normal_map, UV).xy * 2.0 - 1.0) * bump;
		bent = normalize(n + (t * bumps.x - s * bumps.y) * size * turned);
	}
#endif
#ifdef CUTOUT
	if (paint.a * tint.a * vision_dye.a < cut_at) {
		discard;
	}
#endif
	vec3 dye = tint.rgb * vision_dye.rgb * (painted_by_vertex ? COLOR.rgb : vec3(1.0));
	paint.rgb *= dye;
	tones *= dye;

	// Planes. The real ones, from the mesh, and then the few directions a knife would have left.
	float planes = vision_shape.y;
	vec3 plane = n;
	if (planes > 0.0) {
		mat3 body = mat3(VIEW_MATRIX) * mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
		vec3 carved = normalize(body * vision_carve(n * body));
		plane = normalize(mix(n, normalize(face * 0.3 + carved * 0.7), planes));
	}
	vec3 bumps_on_it = normalize(plane + (bent - n) * (1.0 - 0.65 * planes));

	// What nobody would have painted from over there.
	float lost = max(vision_shape.z, vision_light.w * smoothstep(9.0, 34.0, length(VERTEX)));
	float up_close = 1.0 - vision_light.w * smoothstep(9.0, 34.0, length(VERTEX));
	v_plane = plane;
	v_bumps = normalize(mix(plane, bumps_on_it, up_close));
	v_grain = mix(vec3(1.0), clamp(paint.rgb / max(tones, vec3(0.012)), vec3(0.3), vec3(3.0)), lost * up_close);
	v_shine = gloss;

	ALBEDO = mix(paint.rgb, tones, lost);
	NORMAL = normalize(mix(bumps_on_it, plane, lost));
	ROUGHNESS = clamp(mix(dot(rough_at, rough_channel) * rough, 0.92, lost * 0.45), 0.0, 1.0);
	METALLIC = dot(metal_at, metal_channel) * metal * (1.0 - 0.35 * lost);
	SPECULAR = gloss;
	AO = mix(dot(ao_at, ao_channel), 1.0, lost);
	vec3 lit_up = texture(emission_map, UV).rgb;
	EMISSION = (emission_times ? emission * lit_up : emission + lit_up) * emission_energy;

	// Moon down the back of somebody. Only on things that stand by themselves: a road has no edge to catch it.
	if (vision_light.y > 0.0 && vision_root.w > 0.5 && vision_root.w < 8.5) {
		float away = 1.0 - clamp(dot(plane, VIEW), 0.0, 1.0);
		float over = clamp((INV_VIEW_MATRIX * vec4(plane, 0.0)).y * 0.6 + 0.55, 0.0, 1.0);
		EMISSION += vision_edge.rgb * smoothstep(0.66, 0.74, away) * over * smoothstep(0.8, 3.0, v_curve) * vision_light.y * 0.16;
	}
}
