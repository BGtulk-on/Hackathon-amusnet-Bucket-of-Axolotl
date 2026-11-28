extends Area2D

enum Flight { OUTBOUND, TURNING, RETURNING }

const SPEED: float = 390.0
const RETURN_SPEED: float = 515.0
const REACH: float = 215.0
const TURN_TIME: float = 0.42
const RADIUS: float = 8.0

var heading: Vector2 = Vector2.RIGHT
var _flight: Flight = Flight.OUTBOUND
var _origin: Vector2
var _turn_time: float = TURN_TIME
var _spent: bool = false


func _ready() -> void:
	add_to_group(&"stair_spell")
	_origin = position
	collision_layer = 16
	collision_mask = 3
	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = RADIUS
	collider.shape = shape
	add_child(collider)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	match _flight:
		Flight.OUTBOUND:
			position = position.move_toward(_origin + heading * REACH, SPEED * delta)
			if position.distance_squared_to(_origin) >= (REACH - 0.1) * (REACH - 0.1):
				_begin_turn()
		Flight.TURNING:
			_turn_time -= delta
			if _turn_time <= 0.0:
				_flight = Flight.RETURNING
				for body: Node2D in get_overlapping_bodies():
					if body is Player:
						_on_body_entered(body)
		Flight.RETURNING:
			position = position.move_toward(_origin, RETURN_SPEED * delta)
			if position.is_equal_approx(_origin):
				queue_free()
	queue_redraw()


func _begin_turn() -> void:
	_flight = Flight.TURNING
	# A spell that touched stone can rewind from that point along the route it took.
	set_deferred(&"collision_mask", 2)


func _on_body_entered(body: Node2D) -> void:
	if _spent:
		return
	if not body is Player:
		if _flight == Flight.OUTBOUND:
			_begin_turn()
		return
	if _flight == Flight.TURNING:
		return
	_spent = true
	body.take_damage(1)
	queue_free()


func _draw() -> void:
	var tint: Color = Color("#db9be8")
	var travel: Vector2 = heading
	if _flight == Flight.RETURNING:
		tint = Color("#78dcee")
		travel = -heading
	if _flight == Flight.TURNING:
		var radius: float = lerpf(12.0, 26.0, _turn_time / TURN_TIME)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color("#9ce9f6"), 2.0, true)
		draw_dashed_line(Vector2.ZERO, _origin - position, Color("#9ce9f6", 0.6), 1.5, 10, true, true)
		tint = Color("#d0eff6")
	else:
		draw_line(-travel * 26.0, Vector2.ZERO, Color(tint, 0.46), 5.0, true)
	draw_circle(Vector2.ZERO, RADIUS + 5.0, Color(tint, 0.23), true, -1.0, true)
	draw_circle(Vector2.ZERO, RADIUS, tint, true, -1.0, true)
	draw_circle(Vector2.ZERO, RADIUS * 0.48, Color("#fff0d9"), true, -1.0, true)
