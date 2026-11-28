class_name StairSporeBloom
extends Node2D

const WINDUP: float = 0.50
const FLIGHT: float = 0.57
const AFTERGLOW: float = 0.27
const RADIUS: float = 34.0
const SPORE_COLOR: Color = Color("#eab1fa")

var origin: Vector2
var extra_warning: float = 0.0
var _age: float = 0.0


func windup_progress() -> float:
	return _age / WINDUP if _age < WINDUP else 0.0


func _physics_process(delta: float) -> void:
	var was_in_flight: bool = _age < WINDUP + extra_warning + FLIGHT
	_age += delta
	if was_in_flight and _age >= WINDUP + extra_warning + FLIGHT:
		_burst()
	if _age >= WINDUP + extra_warning + FLIGHT + AFTERGLOW:
		queue_free()
	queue_redraw()


func _burst() -> void:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = RADIUS
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = global_transform
	query.collision_mask = 2
	for result: Dictionary in get_world_2d().direct_space_state.intersect_shape(query):
		var player: Player = result["collider"] as Player
		if player != null:
			player.take_damage(1)
			return


func _draw() -> void:
	var progress: float = clampf((_age - WINDUP - extra_warning) / FLIGHT, 0.0, 1.0)
	if progress >= 1.0:
		var fade: float = clampf(1.0 - (_age - WINDUP - FLIGHT) / AFTERGLOW, 0.0, 1.0)
		draw_circle(Vector2.ZERO, RADIUS, Color(SPORE_COLOR, 0.41 * fade), true, -1.0, true)
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 40, Color("#fff1cd", fade), 3.0, true)
		for index: int in range(12):
			var spark: Vector2 = Vector2.from_angle(float(index) * TAU / 12.0) * RADIUS
			draw_circle(spark * (0.35 + 0.65 * (1.0 - fade)), 2.8 * fade,
				Color("#fff1cd", fade), true, -1.0, true)
		return

	draw_circle(Vector2.ZERO, RADIUS, Color(SPORE_COLOR, 0.13), true, -1.0, true)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 40, Color(SPORE_COLOR, 0.66), 1.5, true)
	draw_arc(Vector2.ZERO, RADIUS, -PI / 2.0, -PI / 2.0 + TAU * _age / (WINDUP + extra_warning + FLIGHT),
		40, Color("#ffe1a3"), 3.0, true)
	if _age >= WINDUP + extra_warning:
		for index: int in range(5, -1, -1):
			var t: float = maxf(progress - 0.043 * float(index), 0.0)
			var point: Vector2 = (origin - position).lerp(Vector2.ZERO, t)
			point.y -= sin(t * PI) * 65.0
			draw_circle(point, 7.0 - float(index), Color(SPORE_COLOR, 1.0 - 0.15 * float(index)),
				true, -1.0, true)
		var core: Vector2 = (origin - position).lerp(Vector2.ZERO, progress)
		core.y -= sin(progress * PI) * 65.0
		draw_circle(core, 3.0, Color("#fff1cd"), true, -1.0, true)
