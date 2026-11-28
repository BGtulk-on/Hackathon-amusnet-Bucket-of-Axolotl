shader_type canvas_item;
render_mode unshaded;

#include "res://presentation/environment/soft_backdrop.gdshaderinc"

uniform sampler2D panorama : source_color, filter_linear, repeat_disable;
uniform vec3 tint = vec3(0.77, 0.81, 0.87);
uniform vec2 panorama_scale = vec2(1.0);

void fragment() {
	vec2 uv = UV;
	vec3 stone = sample_soft_backdrop(panorama, (uv - 0.5) * panorama_scale + 0.5);
	float haze = smoothstep(0.40, 0.94, uv.y) * (1.0 - smoothstep(0.93, 1.0, uv.y));
	float vignette = smoothstep(0.34, 0.82, length((uv - 0.5) * vec2(0.95, 0.73)));
	vec3 color = stone * tint + vec3(0.022, 0.027, 0.043) * haze;
	COLOR = vec4(color * (1.0 - 0.16 * vignette), 1.0);
}
