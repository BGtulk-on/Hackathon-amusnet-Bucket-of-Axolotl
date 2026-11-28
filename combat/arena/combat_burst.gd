class_name CombatBurst
extends Node2D

var _tint: Color
var _radius: float
var _lifetime: float
var _age: float = 0.0
var _dust: bool
var _rays: Array[Vector2] = []


static func spawn(parent: Node2D, world_point: Vector2, tint: Color, radius: float,
		lifetime: float, dust: bool = false) -> void:
	var burst: CombatBurst = CombatBurst.new()
	burst.top_level = true
	burst.z_index = 5
	burst._tint = tint
	burst._radius = radius
	burst._lifetime = lifetime
	burst._dust = dust
	var count: int = 12 if dust else 9
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.randomize()
	for index: int in range(count):
		var direction: Vector2 = Vector2.from_angle(TAU * (index + random.randf_range(-0.28, 0.28)) / count)
		burst._rays.append(direction * random.randf_range(0.53, 1.0))
	parent.add_child(burst)
	burst.global_position = world_point


func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var progress: float = clampf(_age / _lifetime, 0.0, 1.0)
	var fade: float = pow(1.0 - progress, 1.5)
	var spread: float = 1.0 - pow(1.0 - progress, 2.0)
	if _dust:
		for ray: Vector2 in _rays:
			var offset: Vector2 = ray * _radius * spread + Vector2(0, 29.0 * progress)
			draw_circle(offset, _radius * (0.03 + progress * 0.09),
				Color(_tint, fade * 0.22), true, -1.0, true)
		return

	draw_arc(Vector2.ZERO, lerpf(_radius * 0.18, _radius, spread),
		-progress, TAU - progress, 38, Color(_tint, fade * 0.52), 2.4, true)
	var core: float = clampf(1.0 - progress * 4.0, 0.0, 1.0)
	draw_circle(Vector2.ZERO, _radius * 0.14 * core, Color(_tint, core * 0.65), true, -1.0, true)
	for ray: Vector2 in _rays:
		var point: Vector2 = ray * _radius * lerpf(0.16, 1.14, spread)
		var tail: Vector2 = ray * (_radius * 0.23 * fade)
		draw_line(point - tail, point, Color(_tint.lightened(0.33), fade * 0.82),
			1.0 + fade * 1.6, true)
