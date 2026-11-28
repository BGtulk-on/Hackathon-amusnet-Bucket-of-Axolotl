extends Area2D

const SPEED: float = 390.0
const RADIUS: float = 8.0

var heading: Vector2 = Vector2.RIGHT
var _age: float = 0.0
var _spent: bool = false


func _ready() -> void:
	add_to_group(&"stair_spell")
	collision_layer = 16
	collision_mask = 3
	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = RADIUS
	collider.shape = shape
	add_child(collider)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += heading * SPEED * delta
	_age += delta
	if _age > 4.0:
		queue_free()
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _spent:
		return
	_spent = true
	if body is Player:
		body.take_damage(1)
	queue_free()


func _draw() -> void:
	draw_line(-heading * 26.0, Vector2.ZERO, Color("#d18bd6", 0.46), 5.0, true)
	draw_circle(Vector2.ZERO, RADIUS + 5.0, Color("#d694ee", 0.23), true, -1.0, true)
	draw_circle(Vector2.ZERO, RADIUS, Color("#db9be8"), true, -1.0, true)
	draw_circle(Vector2.ZERO, RADIUS * 0.48, Color("#fff0d9"), true, -1.0, true)
