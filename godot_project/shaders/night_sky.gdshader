shader_type sky;
// Stand-in for an .hdr: low cloud over a valley, a full moon behind it (March 3, 2026), and the town's own sodium glow.

uniform vec3 zenith : source_color = vec3(0.012, 0.018, 0.034);
uniform vec3 horizon : source_color = vec3(0.055, 0.062, 0.085);
uniform vec3 town_glow : source_color = vec3(0.34, 0.17, 0.07);
uniform vec3 moon_color : source_color = vec3(0.62, 0.70, 0.86);
uniform sampler2D cloud_shape : repeat_enable, filter_linear_mipmap;

void sky() {
	vec3 dir = EYEDIR;
	float up = max(dir.y, 0.0);
	vec3 color = mix(horizon, zenith, pow(up, 0.45));
	color += town_glow * 0.16 * exp(-up * 9.0) * (0.6 + 0.4 * dir.x);

	vec2 plane = dir.xz / (up + 0.18);
	float cloud = texture(cloud_shape, plane * 0.11).r * 0.65 + texture(cloud_shape, plane * 0.31 + 0.37).r * 0.35;
	cloud = smoothstep(0.38, 0.78, cloud);

	if (LIGHT0_ENABLED) {
		float near = max(dot(dir, LIGHT0_DIRECTION), 0.0);
		float disc = smoothstep(0.99965, 0.9998, near);
		float halo = pow(near, 90.0) * 0.22 + pow(near, 9.0) * 0.05;
		color += moon_color * (disc * 5.0 * (1.0 - cloud * 0.92) + halo * (0.5 + cloud * 0.8));
	}
	color = mix(color, horizon * 0.85 + town_glow * 0.05 * exp(-up * 4.0), cloud * 0.55);
	COLOR = dir.y < 0.0 ? horizon * 0.35 : color;
}
