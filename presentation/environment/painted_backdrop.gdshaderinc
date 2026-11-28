float backdrop_luma(vec3 color) {
	return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

vec3 paint_backdrop(sampler2D image, vec2 uv) {
	// Grade the original pixel without averaging its neighbors.
	vec3 stone = texture(image, uv).rgb;
	float value = backdrop_luma(stone);
	float bands = value * 18.0;
	float stepped = (floor(bands) + smoothstep(0.22, 0.78, fract(bands))) / 18.0;
	return max(mix(vec3(value), stone, 1.22) + vec3((stepped - value) * 0.47), vec3(0.0));
}

float backdrop_mist(vec2 uv, float seconds, float height) {
	float drift = uv.x * 11.0 - seconds * 0.28;
	float ribbon = height + 0.033 * sin(drift) + 0.019 * sin(drift * 1.8 + 0.8);
	float falloff = abs(uv.y - ribbon);
	return (1.0 - smoothstep(0.012, 0.11, falloff)) * (0.66 + 0.34 * sin(drift * 0.56));
}

vec3 backdrop_motes(vec2 uv, float seconds, vec2 grid) {
	vec2 position = uv * grid + vec2(-0.17, 0.11) * seconds;
	vec2 cell = floor(position);
	vec3 seed = fract(sin(vec3(
		dot(cell, vec2(63.9, 81.7)),
		dot(cell, vec2(112.1, 37.6)),
		dot(cell, vec2(29.4, 157.3))
	)) * 43758.5453);
	vec2 center = 0.23 + seed.xy * 0.54;
	center.x += 0.055 * sin(seconds * 1.05 + seed.y * 6.28);
	float radius = mix(0.017, 0.037, seed.z);
	float distance_to_mote = length(fract(position) - center);
	float core = 1.0 - smoothstep(radius * 0.50, radius, distance_to_mote);
	float halo = 1.0 - smoothstep(radius, radius * 2.1, distance_to_mote);
	float flicker = 0.52 + 0.48 * sin(seconds * 1.45 + seed.x * 6.28);
	return vec3(0.26, 0.34, 0.49) * (core * 0.82 + halo * 0.18) * flicker
		* smoothstep(0.61, 0.88, seed.z);
}
