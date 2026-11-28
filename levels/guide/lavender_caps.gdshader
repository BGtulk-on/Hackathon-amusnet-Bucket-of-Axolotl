shader_type canvas_item;

void fragment() {
	float luminance = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
	COLOR.rgb = luminance * vec3(0.94, 0.83, 1.0);
}
