@tool
class_name SplitKeycap
extends Control

@export var top_left_text: String = "W":
	set(v):
		top_left_text = v
		queue_redraw()

@export var bottom_right_text: String = "↑":
	set(v):
		bottom_right_text = v
		queue_redraw()

@export var label_font: Font
@export var border_color: Color = Color(0.55, 0.55, 0.58, 0.55)
@export var fill_color: Color = Color(0.05, 0.05, 0.06, 0.72)
@export var text_color: Color = Color(0.84, 0.84, 0.86, 0.88)


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill_color
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	style.shadow_size = 4
	draw_style_box(style, rect)

	# Subtle inner carved bevel
	draw_rect(
		Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0)),
		Color(1.0, 1.0, 1.0, 0.06),
		false,
		1.0
	)

	# Diagonal etched split from bottom-left to top-right
	var pad: float = 4.0
	draw_line(
		Vector2(pad, size.y - pad),
		Vector2(size.x - pad, pad),
		Color(border_color.r, border_color.g, border_color.b, border_color.a * 0.55),
		1.0,
		true
	)

	var font: Font = label_font if label_font != null else ThemeDB.fallback_font
	var font_size: int = 10

	draw_string(
		font,
		Vector2(5.0, 13.0),
		top_left_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		text_color
	)
	draw_string(
		font,
		Vector2(size.x - 14.0, size.y - 5.0),
		bottom_right_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		text_color
	)
