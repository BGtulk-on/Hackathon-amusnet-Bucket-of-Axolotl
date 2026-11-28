class_name Bolt
extends Node2D
## Slow glowing shot fired by a WallTurret. Flies straight, hurts the player on
## contact, breaks on walls, and can be slashed (or pogoed) out of the air.

@export var lifetime: float = 6.0

var velocity: Vector2 = Vector2.ZERO
var _destroyed: bool = false

@onready var _hitbox: Hitbox = $Hitbox
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _health: Health = $Health


func _ready() -> void:
	_hitbox.hit_landed.connect(_on_hit_player)
	_hitbox.struck.connect(_on_struck)
	_health.died.connect(_destroy)
	Events.player_respawned.connect(queue_free)


func _physics_process(delta: float) -> void:
	if _destroyed:
		return
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	var step: Vector2 = velocity * delta
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1)
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		queue_free()
		return
	global_position += step


func _on_hit_player(_hurtbox_hit: Hurtbox) -> void:
	if _destroyed:
		return
	_destroy()


func _on_struck(by: Hitbox) -> void:
	if _destroyed or by == null or (by.collision_layer & 8) == 0:
		return
	_destroy()


func _destroy() -> void:
	if _destroyed:
		return
	_destroyed = true
	_hitbox.set_deferred(&"monitoring", false)
	_hitbox.set_deferred(&"monitorable", false)
	_hurtbox.set_deferred(&"monitorable", false)
	queue_free()
