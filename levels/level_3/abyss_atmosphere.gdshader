shader_type canvas_item;
render_mode unshaded;

#include "res://presentation/environment/soft_backdrop.gdshaderinc"

uniform sampler2D panorama : source_color, filter_linear, repeat_disable;
uniform vec2 panorama_scale = vec2(1.0);
uniform vec3 cavern_tint = vec3(0.72, 0.76, 0.84);
uniform float void_height = 0.7333;
uniform float cavern_height = 1.0;

float mist_hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float mist_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 fraction = fract(point);
	vec2 blend = fraction * fraction * (3.0 - 2.0 * fraction);
	float upper = mix(mist_hash(cell), mist_hash(cell + vec2(1.0, 0.0)), blend.x);
	float lower = mix(mist_hash(cell + vec2(0.0, 1.0)), mist_hash(cell + vec2(1.0)), blend.x);
	return mix(upper, lower, blend.y);
}

void fragment() {
	vec2 uv = vec2(UV.x, UV.y / cavern_height);
	vec2 art_uv = vec2(uv.x, min(uv.y, 1.0));
	vec3 rock = sample_soft_backdrop(panorama, (art_uv - 0.5) * panorama_scale + 0.5);
	float depth = smoothstep(void_height - 0.06, 1.0, uv.y);
	rock *= mix(cavern_tint, vec3(0.42, 0.40, 0.52), depth);

	// Draw mist across the threshold using soft, drifting bands in world space.
	float drift = TIME * 0.13;
	float eddies = mist_noise(vec2(uv.x * 14.0 - drift, uv.y * 27.0));
	float ripples = mist_noise(vec2(uv.x * 33.0 + drift * 0.56, uv.y * 53.0));
	float mist_center = void_height + 0.035 + (eddies - 0.5) * 0.075;
	float distance_to_mist = (uv.y - mist_center) / 0.040;
	float rim_mist = exp(-distance_to_mist * distance_to_mist) * mix(0.23, 0.84, ripples);
	float lower_mist = smoothstep(void_height, void_height + 0.14, uv.y)
		* (1.0 - smoothstep(0.92, 1.0, uv.y)) * eddies * 0.40;
	vec3 tint = vec3(0.145, 0.162, 0.235);
	vec3 cavern = mix(rock, tint, rim_mist * 0.64 + lower_mist * 0.55);
	float deep_void = smoothstep(0.88, 1.30, uv.y);
	COLOR = vec4(mix(cavern, vec3(0.022, 0.023, 0.035), deep_void), 1.0);
}
