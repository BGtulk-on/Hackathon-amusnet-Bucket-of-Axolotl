shader_type canvas_item;
render_mode unshaded;

uniform float cave_offset = 0.0;

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float rock_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	float upper = mix(hash(cell), hash(cell + vec2(1.0, 0.0)), blend.x);
	float lower = mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), blend.x);
	return mix(upper, lower, blend.y);
}

float rock_profile(float x, float offset) {
	float ridge = x + offset + rock_noise(vec2(x * 0.5, offset)) * 0.65;
	vec2 cell = vec2(floor(ridge), offset);
	float height = mix(0.12, 0.88, hash(cell));
	float peak = mix(0.28, 0.72, hash(cell + vec2(0.0, 4.0)));
	float position = fract(ridge);
	float taper = min(position / peak, (1.0 - position) / (1.0 - peak));
	return height * pow(taper, 2.1);
}

void fragment() {
	vec2 uv = UV;
	float x = uv.x + cave_offset;
	vec2 stone = vec2(x * 8.0, uv.y * 5.0);
	float relief = rock_noise(stone) * 0.55;
	relief += rock_noise(stone * vec2(3.2, 1.65)) * 0.30;
	relief += rock_noise(stone * 9.0) * 0.15;
	float ribs = rock_noise(vec2(x * 18.0 + relief * 1.8, uv.y * 2.5));
	float mist = exp(-5.0 * abs(uv.y - 0.53 + relief * 0.12));
	float vignette = smoothstep(0.15, 0.76, length((uv - vec2(0.52, 0.52)) * vec2(1.0, 0.84)));
	vec3 color = vec3(0.034, 0.037, 0.051);
	color += vec3(0.046, 0.050, 0.057) * (relief * 0.75 + ribs * 0.34);
	color += vec3(0.020, 0.036, 0.048) * mist;

	float rock_x = x + (rock_noise(stone * vec2(1.4, 3.0)) - 0.5) * 0.024;
	float ceiling = 0.08 + rock_profile(rock_x * 16.0, 3.0) * 0.38 + relief * 0.055;
	float cavern_floor = 0.92 - rock_profile(rock_x * 13.0, 9.0) * 0.33 - relief * 0.05;
	float silhouettes = 1.0 - smoothstep(ceiling - 0.010, ceiling + 0.016, uv.y);
	silhouettes = max(silhouettes, smoothstep(cavern_floor - 0.016, cavern_floor + 0.010, uv.y));
	vec3 dark_rock = vec3(0.028, 0.027, 0.037) + relief * vec3(0.021, 0.019, 0.024);
	color = mix(color, dark_rock, silhouettes * 0.82);
	COLOR = vec4(color * (1.0 - vignette * 0.36), 1.0);
}
