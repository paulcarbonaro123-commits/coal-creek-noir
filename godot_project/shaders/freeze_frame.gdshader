shader_type canvas_item;
// The street, stopped: a flash, the color drained out of it, and a slow push in.
uniform float since = 0.0;

void fragment() {
	vec2 from = (UV - 0.5) / (1.0 + 0.05 * (1.0 - exp(-since * 0.5))) + 0.5;
	vec3 seen = texture(TEXTURE, from).rgb;
	float gray = dot(seen, vec3(0.3, 0.59, 0.11));
	vec3 inked = mix(vec3(0.05, 0.02, 0.022), vec3(0.98, 0.86, 0.72), smoothstep(0.0, 0.42, gray));
	float red = smoothstep(0.08, 0.3, seen.r - max(seen.g, seen.b));
	inked = mix(inked, seen * 1.2, red);
	COLOR = vec4(mix(inked, vec3(1.0), 0.8 * exp(-since * 9.0)), 1.0);
}
