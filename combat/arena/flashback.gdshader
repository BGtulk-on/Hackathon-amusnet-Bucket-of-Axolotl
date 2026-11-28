shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 focus = vec2(0.50, 0.55);
	float reveal = smoothstep(0.61, 0.99, progress);
	float push = smoothstep(0.0, 0.61, progress) * (1.0 - reveal);
	float lift = smoothstep(0.0, 0.18, progress);
	float flare = smoothstep(0.55, 0.67, progress)
		* (1.0 - smoothstep(0.67, 0.91, progress));
	vec2 framed = focus + (uv - focus) * (1.0 - 0.14 * push);
	float seam = 1.0 - smoothstep(0.0, 0.065, abs(framed.y - mix(0.12, 0.88, progress)));
	vec2 drift = vec2(seam * (1.0 - reveal) * 0.006, 0.0);

	vec3 recalled = texture(scene_texture, framed + drift).rgb;
	vec3 present = texture(scene_texture, uv).rgb;
	float luma = dot(recalled, vec3(0.2126, 0.7152, 0.0722));
	vec3 sepia = mix(vec3(0.032, 0.023, 0.032), vec3(1.0, 0.78, 0.56), luma);
	float vignette = smoothstep(0.29, 0.77, length((uv - focus) * vec2(1.35, 1.0)));
	vec3 memory = sepia * (1.0 - vignette * 0.58) * mix(0.26, 1.08, lift);
	memory += vec3(0.30, 0.19, 0.11) * (seam * 0.14 + flare * 0.38);

	vec3 result = mix(memory, present, reveal);
	float bar_height = 0.115 * (1.0 - reveal);
	float from_edge = min(uv.y, 1.0 - uv.y);
	float bars = 1.0 - smoothstep(bar_height, bar_height + 0.002, from_edge);
	result *= 1.0 - bars * (1.0 - reveal);
	COLOR = vec4(result, 1.0);
}
