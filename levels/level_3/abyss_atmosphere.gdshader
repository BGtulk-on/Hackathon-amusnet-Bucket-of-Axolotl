shader_type canvas_item;
render_mode unshaded;

#include "res://presentation/environment/painted_backdrop.gdshaderinc"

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
	vec3 rock = paint_backdrop(TEXTURE, vec2(uv.x, min(uv.y, 1.0)));
	float depth = smoothstep(void_height - 0.06, 1.0, uv.y);
	rock *= mix(vec3(0.75, 0.80, 0.84), vec3(0.42, 0.40, 0.52), depth);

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
	float mote_visibility = 1.0 - smoothstep(0.64, 0.89, uv.y);
	cavern += backdrop_motes(uv, TIME, vec2(66.0, 14.0)) * mote_visibility * 0.78;
	float deep_void = smoothstep(0.88, 1.30, uv.y);
	COLOR = vec4(mix(cavern, vec3(0.022, 0.023, 0.035), deep_void), 1.0);
}
