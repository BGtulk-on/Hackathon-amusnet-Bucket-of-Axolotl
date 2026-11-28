class_name FallingSpike
extends CharacterBody2D

signal impacted(point: Vector2)

const ART: Texture2D = preload("res://assets/environments/props/mineral_stalactite.webp")
const ART_SIZE: Vector2 = Vector2(20, 49)
const MOUNT_OFFSET: float = 22.0
const PROFILE: Array[Vector2] = [
	Vector2(-9, -20), Vector2(9, -20), Vector2(5, 5),
	Vector2(0, 23), Vector2(-5, 5),
]
const DETECTION_RANGE: float = 58.0
const WARNING_TIME: float = 0.54
const FALL_GRAVITY: float = 2600.0
const MAX_FALL_SPEED: float = 1050.0
const EMBED_DEPTH: float = 8.0

enum Phase { WAITING, WARNING, FALLING, EMBEDDED }

var player: Player
var void_y: float
var size_factor: float = 1.0
var _phase: Phase = Phase.WAITING
var _warning_left: float
var _hit_player: bool = false
var _damage_zone: Area2D
var _damage_shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var shape: ConvexPolygonShape2D = ConvexPolygonShape2D.new()
	var outline: PackedVector2Array = []
	for point: Vector2 in PROFILE:
		outline.append(point * size_factor)
	shape.points = outline
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.name = &"DropShape"
	collider.shape = shape
	add_child(collider)

	_damage_zone = Area2D.new()
	_damage_zone.name = &"ContactZone"
	_damage_zone.collision_layer = 0
	_damage_zone.collision_mask = 2
	_damage_shape = CollisionShape2D.new()
	_damage_shape.name = &"HitShape"
	_damage_shape.shape = shape
	_damage_zone.add_child(_damage_shape)
	add_child(_damage_zone)
	_damage_zone.body_entered.connect(_on_player_entered)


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
				_embed(collision)
			elif global_position.y > void_y + 45.0:
				queue_free()
		Phase.EMBEDDED:
			if _damage_zone.overlaps_body(player):
				player.take_damage(1)


func _embed(collision: KinematicCollision2D) -> void:
	_phase = Phase.EMBEDDED
	velocity = Vector2.ZERO
	collision_mask = 0
	var depth: float = EMBED_DEPTH * size_factor
	global_position -= collision.get_normal() * depth
	var exposed_height: float = 43.0 * size_factor - depth
	var proximity: RectangleShape2D = RectangleShape2D.new()
	proximity.size = Vector2(18.0 * size_factor + 14.0, exposed_height)
	_damage_shape.set_deferred(&"shape", proximity)
	_damage_shape.set_deferred(&"position", Vector2(0, -20.0 * size_factor + exposed_height * 0.5))
	queue_redraw()
	impacted.emit(collision.get_position())


func _on_player_entered(body: Node2D) -> void:
	if body == player and _phase == Phase.FALLING and not _hit_player:
		_hit_player = true
		player.take_damage(2)


func _draw() -> void:
	var shift: float = sin(_warning_left * 100.0) * 2.0 if _phase == Phase.WARNING else 0.0
	var tint: Color = Color("#b7b4b0")
	var art_size: Vector2 = ART_SIZE
	var upper_left: Vector2 = Vector2(-art_size.x * 0.5, -23.0)
	if _phase == Phase.WAITING or _phase == Phase.WARNING:
		# Draw the cap inside the roof while keeping the collision shape below it.
		upper_left.y -= 9.0
		art_size.y += 9.0
		tint = Color("#494645")
	if _phase == Phase.WARNING:
		tint = tint.lerp(Color("#bd977a"), 0.60)
		draw_circle(Vector2(0, -17) * size_factor, 16.0 * size_factor,
			Color("#e9a36c", 0.20), true, -1.0, true)
	draw_texture_rect(ART, Rect2(upper_left * size_factor + Vector2(shift, 0), art_size * size_factor), false, tint)
