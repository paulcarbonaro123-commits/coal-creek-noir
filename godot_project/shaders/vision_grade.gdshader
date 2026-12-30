shader_type canvas_item;
// The last thing that happens to the picture, under the hud: how much color is left in it, and for the woodcut, which three.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float saturation = 1.0;
// 0 leaves the tones alone. 1 is black, bone, amber and oxblood, and very little in between.
uniform float cut : hint_range(0.0, 1.0) = 0.0;
uniform vec3 bone : source_color = vec3(0.89, 0.85, 0.76);
uniform vec3 amber : source_color = vec3(0.93, 0.58, 0.2);
uniform vec3 oxblood : source_color = vec3(0.5, 0.07, 0.09);

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 out_c = mix(vec3(l), c, saturation);
	if (cut > 0.0) {
		float most = max(c.r, max(c.g, c.b));
		float least = min(c.r, min(c.g, c.b));
		float colored = (most - least) / max(most, 0.02);
		float warm = smoothstep(0.18, 0.5, colored) * step(c.b, c.r);
		float red = warm * smoothstep(0.42, 0.3, c.g / max(c.r, 0.02));
		vec3 paper = mix(mix(bone, amber, warm), oxblood * 1.5, red);
		// Red counts for more than it weighs, or a jacket would go out with the shadows.
		float t = l + red * 0.1;
		float tone = 0.32 * smoothstep(0.1, 0.13, t) + 0.33 * smoothstep(0.24, 0.27, t) + 0.35 * smoothstep(0.46, 0.5, t);
		out_c = mix(out_c, paper * tone, cut);
	}
	COLOR = vec4(out_c, 1.0);
}
