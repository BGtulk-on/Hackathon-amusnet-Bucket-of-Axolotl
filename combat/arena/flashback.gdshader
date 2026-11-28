shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float memory = 1.0 - smoothstep(0.25, 0.96, progress);
	float flare = smoothstep(0.04, 0.20, progress)
		* (1.0 - smoothstep(0.20, 0.58, progress));
	float seam = 1.0 - smoothstep(0.0, 0.06, abs(uv.y - mix(0.18, 0.83, progress)));
	vec2 drift = vec2(seam * memory * 0.005, 0.0);
	vec3 live = texture(scene_texture, uv).rgb;
	vec3 recalled = texture(scene_texture, uv + drift).rgb;
	float luma = dot(recalled, vec3(0.2126, 0.7152, 0.0722));
	vec3 ink = mix(vec3(0.08, 0.045, 0.065), vec3(1.0, 0.78, 0.57), luma);
	float edge = smoothstep(0.30, 0.72, length((uv - 0.5) * vec2(1.35, 1.0)));
	vec3 result = mix(live, ink * (1.0 - edge * 0.48), memory);
	result += vec3(1.0, 0.82, 0.62) * (flare * 0.28 + seam * memory * 0.07);
	COLOR = vec4(result, 1.0);
}
