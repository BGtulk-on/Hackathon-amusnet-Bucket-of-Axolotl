class_name JointCap
extends Node2D
## A round cap over the seam where a drawn limb meets Eclipse's painted body, so the joint reads
## as one rounded piece at any angle. Flat dark fill with a soft darker rim, like the paintings.

var radius: float = 12.0:
	set(value):
		if not is_equal_approx(radius, value):
			radius = value
			queue_redraw()
var color: Color = Color(0.11, 0.12, 0.15):
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius + 1.0, Color(color.darkened(0.3), 0.3), true, -1.0, true)
	draw_circle(Vector2.ZERO, radius, color, true, -1.0, true)
