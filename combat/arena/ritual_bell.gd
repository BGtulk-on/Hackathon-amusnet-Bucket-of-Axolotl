@tool
class_name RitualBell
extends Node2D
## The ritual bell on the crown bridge. Ringing it once per fight lengthens Eclipse's next
## weak-point opening. Place it where the player should stand to ring it.

## How far from the bell (in layout units) the player can ring it.
const REACH: Vector2 = Vector2(30, 25)

var rung: bool = false
var _pulse: float = 0.0


## point is in the arena layout's space.
func can_ring(point: Vector2) -> bool:
	var offset: Vector2 = point - position
	return not rung and absf(offset.x) < REACH.x and absf(offset.y) < REACH.y


func ring() -> void:
	rung = true
	create_tween().tween_method(func(strength: float) -> void:
		_pulse = strength
		queue_redraw(), 1.0, 0.0, 0.72)


func _draw() -> void:
	if _pulse > 0.0:
		draw_arc(Vector2.ZERO, lerpf(63.0, 12.0, _pulse), 0.0, TAU, 40,
			Color("#e4b981", _pulse * 0.75), 2.0, true)
	var bronze: Color = Color("#68524a") if rung else Color("#b68c65")
	draw_line(Vector2(0, -23), Vector2(0, -12), bronze, 2.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-6, -10), Vector2(6, -10), Vector2(9, 2), Vector2(13, 7),
		Vector2(-13, 7), Vector2(-9, 2),
	]), bronze)
	draw_circle(Vector2(0, 9), 2.5, bronze.lightened(0.22), true, -1.0, true)
