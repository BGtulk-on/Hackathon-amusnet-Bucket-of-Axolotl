shader_type canvas_item;
render_mode unshaded;

#include "res://presentation/environment/soft_backdrop.gdshaderinc"

varying vec4 backdrop_modulate;

void vertex() {
	backdrop_modulate = COLOR;
}

void fragment() {
	COLOR = vec4(sample_soft_backdrop(TEXTURE, UV), 1.0) * backdrop_modulate;
}
