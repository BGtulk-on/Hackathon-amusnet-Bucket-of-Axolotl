@tool
extends Node2D
## A burning wall sconce for the Eclipse arena.

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for index: int in range(3):
		var radius: float = 49.0 - index * 12.0
		draw_circle(Vector2(0, -10), radius, Color("#b46943", 0.06), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-16, -5), Vector2(16, -5), Vector2(10, 6), Vector2(4, 8),
		Vector2(0, 21), Vector2(-4, 8), Vector2(-10, 6),
	]), Color("#493137"))
	draw_line(Vector2(-16, -5), Vector2(16, -5), Color("#a86d51"), 2.0, true)
	draw_line(Vector2(-7, 6), Vector2(7, 6), Color("#7f564a"), 1.0, true)

	var bend: float = sin(_time * 8.0) * 4.0
	var tip: Vector2 = Vector2(bend, -21.0 - sin(_time * 11.0) * 3.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-8, -6), Vector2(-7, -14), tip + Vector2(-3, 4), tip,
		Vector2(7, -15), Vector2(8, -6),
	]), Color("#bf693d"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-4, -6), Vector2(bend * 0.32, -15), Vector2(5, -6),
	]), Color("#f0b269"))
	for index: int in range(7):
		var lifetime: float = fposmod(_time * 0.58 + float(index) / 7.0, 1.0)
		var spark: Vector2 = Vector2(sin(index * 1.7 + lifetime * 3.0) * (5.0 + lifetime * 17.0),
			-14.0 - lifetime * (28.0 + float(index % 3) * 7.0))
		draw_circle(spark, 1.2 - lifetime * 0.7, Color("#efae73", 0.62 * (1.0 - lifetime)),
			true, -1.0, true)
