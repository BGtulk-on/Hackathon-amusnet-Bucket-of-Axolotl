class_name CrystalSeal
extends StaticBody2D

signal shattered(point: Vector2)

const CRYSTAL: Texture2D = preload("res://assets/environments/props/mineral_stalactite.webp")
const SIZE: Vector2 = Vector2(52, 96)

var _health: Health


func _ready() -> void:
	CaveRoomEffects.keep_lit(self)
	collision_layer = 1
	collision_mask = 0
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = SIZE
	var solid: CollisionShape2D = CollisionShape2D.new()
	solid.shape = shape
	add_child(solid)

	_health = Health.new()
	_health.max_health = 2
	add_child(_health)
	_health.damaged.connect(_on_damaged)
	_health.died.connect(_on_shattered)
	var hurtbox: Hurtbox = Hurtbox.new()
	hurtbox.health = _health
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.invulnerable_time = 0.18
	var hit_shape: CollisionShape2D = CollisionShape2D.new()
	hit_shape.shape = shape
	hurtbox.add_child(hit_shape)
	add_child(hurtbox)


func _on_damaged(_amount: int) -> void:
	queue_redraw()


func _on_shattered() -> void:
	shattered.emit(global_position)
	queue_free()


func _draw() -> void:
	var tint: Color = Color("#9bf2d9") if _health.current == 2 else Color("#f6c9a1")
	draw_texture_rect(CRYSTAL, Rect2(-SIZE * 0.5, SIZE), false, tint)
	draw_set_transform(Vector2.ZERO, PI)
	draw_texture_rect(CRYSTAL, Rect2(-SIZE * 0.5, SIZE), false, Color(tint, 0.79))
