shader_type spatial;
// Wet asphalt and slush. Mapped from the world, so slabs of any size join up. Puddles are nearly smooth and flat:
// that is what lets screen-space reflections and lamp highlights lie down in them.

uniform sampler2D albedo_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roughness_map : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform sampler2D puddle_shape : hint_default_black, repeat_enable, filter_linear_mipmap;
uniform bool roughness_in_green = false;
uniform float repeat_size = 3.0;
uniform float puddles : hint_range(0.0, 1.0) = 0.5;
uniform float dampness : hint_range(0.0, 1.0) = 0.55;
// The weather: more water or less, and new snow on what is left.
uniform float more_puddles : hint_range(-0.5, 0.5) = 0.0;
uniform float dust : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 uv = world_position.xz / repeat_size;
	float up = smoothstep(0.7, 0.95, world_normal.y);
	vec3 rough = texture(roughness_map, uv).rgb;
	float dry = roughness_in_green ? rough.g : rough.r;

	float shape = texture(puddle_shape, world_position.xz / 17.0).r;
	float ragged = texture(puddle_shape, world_position.xz / 3.1).r * 0.18;
	float edge = 1.0 - clamp(puddles + more_puddles, 0.0, 1.3) * 0.62;
	float pool = smoothstep(edge, edge + 0.13, shape + ragged) * up;
	// Damp ground darkens before it shines.
	float soak = smoothstep(edge - 0.22, edge + 0.05, shape + ragged) * up;

	vec3 bump = texture(normal_map, uv).xyz * 2.0 - 1.0;
	bump.xy *= mix(0.8, 0.03, pool);
	vec3 bent = normalize(vec3(bump.x, 1.0, -bump.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(world_normal, bent, up), 0.0)).xyz);

	ALBEDO = texture(albedo_map, uv).rgb * mix(mix(1.0, 0.62, max(dampness * 0.8, soak)), 0.36, pool);
	ROUGHNESS = mix(mix(dry, dry * 0.5, max(dampness * 0.7, soak)), 0.04, pool);
	SPECULAR = mix(0.5, 0.75, pool);
	METALLIC = 0.0;
	// It lies where the ground is high and dry, and melts at the edge of a puddle.
	float grain = texture(puddle_shape, world_position.xz / 1.3).r;
	float lies = dust * up * (1.0 - soak) * smoothstep(0.3, 0.85, grain + (1.0 - shape) * 0.35);
	ALBEDO = mix(ALBEDO, vec3(0.62, 0.67, 0.74), lies * 0.8);
	ROUGHNESS = mix(ROUGHNESS, 0.85, lies);
}
