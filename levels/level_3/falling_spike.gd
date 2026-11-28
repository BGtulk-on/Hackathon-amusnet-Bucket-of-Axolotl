class_name FallingSpike
extends CharacterBody2D

signal impacted(surface: StaticBody2D, point: Vector2)

const ART: Texture2D = preload("res://assets/environments/modular/details/spikes/stalactite_16.png")
const DETECTION_RANGE: float = 58.0
const WARNING_TIME: float = 0.70
const FALL_GRAVITY: float = 2600.0
const MAX_FALL_SPEED: float = 1050.0

enum Phase { WAITING, WARNING, FALLING }

var player: Player
var void_y: float
var _phase: Phase = Phase.WAITING
var _warning_left: float
var _hit_player: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(14.0, 39.0)
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)

	var damage_zone: Area2D = Area2D.new()
	damage_zone.collision_layer = 0
	damage_zone.collision_mask = 2
	var damage_shape: CollisionShape2D = CollisionShape2D.new()
	damage_shape.shape = shape
	damage_zone.add_child(damage_shape)
	add_child(damage_zone)
	damage_zone.body_entered.connect(_on_player_entered)


func _physics_process(delta: float) -> void:
	match _phase:
		Phase.WAITING:
			var offset: Vector2 = player.global_position - global_position
			if not player.is_dead() and absf(offset.x) <= DETECTION_RANGE and offset.y > 0.0:
				_phase = Phase.WARNING
				_warning_left = WARNING_TIME
		Phase.WARNING:
			_warning_left -= delta
			if _warning_left <= 0.0:
				_phase = Phase.FALLING
			queue_redraw()
		Phase.FALLING:
			velocity.y = minf(velocity.y + FALL_GRAVITY * delta, MAX_FALL_SPEED)
			var collision: KinematicCollision2D = move_and_collide(velocity * delta)
			if collision != null:
				impacted.emit(collision.get_collider() as StaticBody2D, collision.get_position())
				queue_free()
			elif global_position.y > void_y + 45.0:
				queue_free()


func _on_player_entered(body: Node2D) -> void:
	if body == player and _phase == Phase.FALLING and not _hit_player:
		_hit_player = true
		player.take_damage(1)


func _draw() -> void:
	var shift: float = sin(_warning_left * 100.0) * 2.0 if _phase == Phase.WARNING else 0.0
	var tint: Color = Color("#b8b0b9")
	if _phase == Phase.WARNING:
		tint = Color("#ffd09c")
		draw_circle(Vector2(0, -17), 16.0, Color("#e9a36c", 0.20), true, -1.0, true)
	draw_texture_rect(ART, Rect2(Vector2(shift - 14.0, -23.0), Vector2(28.0, 44.0)), false, tint)
