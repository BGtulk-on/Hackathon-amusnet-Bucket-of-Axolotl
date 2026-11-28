shader_type canvas_item;
render_mode unshaded;

#include "res://presentation/environment/painted_backdrop.gdshaderinc"

varying vec4 backdrop_modulate;

void vertex() {
	backdrop_modulate = COLOR;
}

void fragment() {
	vec3 shot = paint_backdrop(TEXTURE, UV);
	shot += vec3(0.029, 0.046, 0.070) * backdrop_mist(UV, TIME, 0.74);
	shot += backdrop_motes(UV, TIME, vec2(25.0, 14.0)) * 0.67;
	COLOR = vec4(shot, 1.0) * backdrop_modulate;
}
