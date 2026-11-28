shader_type canvas_item;
render_mode unshaded;

#include "res://presentation/environment/painted_backdrop.gdshaderinc"

uniform sampler2D panorama : source_color, filter_linear, repeat_disable;
uniform vec3 tint = vec3(0.77, 0.81, 0.87);

void fragment() {
	vec2 uv = UV;
	vec3 stone = paint_backdrop(panorama, uv);
	float haze = smoothstep(0.40, 0.94, uv.y) * (1.0 - smoothstep(0.93, 1.0, uv.y));
	float vignette = smoothstep(0.34, 0.82, length((uv - 0.5) * vec2(0.95, 0.73)));
	vec3 color = stone * tint + vec3(0.022, 0.027, 0.043) * haze;
	color += vec3(0.032, 0.045, 0.071) * backdrop_mist(uv, TIME, 0.76);
	color += backdrop_motes(uv, TIME, vec2(25.0, 14.0)) * 0.74;
	COLOR = vec4(color * (1.0 - 0.16 * vignette), 1.0);
}
