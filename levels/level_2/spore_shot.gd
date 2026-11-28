class_name StairSporeShot
extends CharacterBody2D

signal released

const WINDUP: float = 0.42
const FLIGHT_SPEED: float = 390.0
const GRAVITY: float = 590.0
const MAX_FLIGHT_TIME: float = 0.82
const IMPACT_TIME: float = 0.14
const PELLET_RADIUS: float = 4.0
const HUSK: Color = Color("#b9a48b")

var aim_point: Vector2
var landing_mark: Vector2 = Vector2.INF

var _windup_left: float = WINDUP
var _flight_left: float = MAX_FLIGHT_TIME
var _impact_left: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 3
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = PELLET_RADIUS
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)


func is_aiming() -> bool:
	return _windup_left > 0.0


func _physics_process(delta: float) -> void:
	if _impact_left > 0.0:
		_impact_left -= delta
		if _impact_left <= 0.0:
			queue_free()
		queue_redraw()
		return
	if is_aiming():
		_windup_left -= delta
		if not is_aiming():
			var displacement: Vector2 = aim_point - global_position
			var travel: float = clampf(displacement.length() / FLIGHT_SPEED, 0.20, 0.53)
			velocity = displacement / travel - Vector2(0.0, 0.5 * GRAVITY * travel)
			released.emit()
			queue_redraw()
		return

	var motion: Vector2 = velocity * delta + Vector2(0, 0.5 * GRAVITY * delta * delta)
	var collision: KinematicCollision2D = move_and_collide(motion)
	if collision != null:
		var hit_player: Player = collision.get_collider() as Player
		if hit_player != null:
			hit_player.take_damage(1)
		velocity = Vector2.ZERO
		_impact_left = IMPACT_TIME
		queue_redraw()
		return
	velocity.y += GRAVITY * delta
	_flight_left -= delta
	if _flight_left <= 0.0:
		queue_free()


func _draw() -> void:
	if is_aiming():
		if landing_mark != Vector2.INF:
			var mark: Vector2 = to_local(landing_mark)
			draw_line(mark - Vector2(7, 0), mark + Vector2(7, 0), Color("#cfb88d", 0.75), 1.5, true)
		return
	if _impact_left > 0.0:
		var fade: float = _impact_left / IMPACT_TIME
		draw_circle(Vector2(-4, 0), 3.0, Color(HUSK, fade * 0.39), true, -1.0, true)
		draw_circle(Vector2(3, -3), 4.0, Color(HUSK, fade * 0.28), true, -1.0, true)
		draw_circle(Vector2(1, 2), 2.0, Color(HUSK, fade * 0.45), true, -1.0, true)
		return
	draw_circle(Vector2.ZERO, PELLET_RADIUS, Color("#443631"), true, -1.0, true)
	draw_circle(Vector2(-1, -1), 2.5, HUSK, true, -1.0, true)
