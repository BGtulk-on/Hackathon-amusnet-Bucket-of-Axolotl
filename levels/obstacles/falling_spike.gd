class_name StalactiteDrop
extends Node2D
## A stalactite hanging from the ceiling. When the player passes underneath it shakes,
## then drops. It shatters on the ground or on the player, and grows back after
## reset_time, or at once when the player respawns.
## Place the node where the spike meets the ceiling.

enum Phase { WAITING, SHAKING, FALLING, BROKEN }

## Width of the detection zone under the spike.
@export var trigger_width: float = 160.0
## How far below the ceiling the player is detected.
@export var trigger_depth: float = 600.0
@export var shake_time: float = 0.25
@export var gravity: float = 3200.0
@export var max_fall_distance: float = 1600.0
@export var reset_time: float = 2.5

var _phase: Phase = Phase.WAITING
var _velocity: float = 0.0
var _timer: float = 0.0

@onready var _body: Node2D = $Body
@onready var _hitbox: Hitbox = $Body/Hitbox
@onready var _tip: Marker2D = $Body/Tip
@onready var _trigger: Area2D = $Trigger
@onready var _trigger_shape: CollisionShape2D = $Trigger/CollisionShape2D


func _ready() -> void:
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(trigger_width, trigger_depth)
	_trigger_shape.shape = shape
	_trigger_shape.position = Vector2(0.0, trigger_depth * 0.5)
	_trigger.body_entered.connect(_on_trigger_body_entered)
	_hitbox.hit_landed.connect(_on_hitbox_hit)
	Events.player_respawned.connect(_reset)
	_reset()


func _physics_process(delta: float) -> void:
	match _phase:
		Phase.SHAKING:
			_timer -= delta
			_body.position.x = randf_range(-3.0, 3.0)
			if _timer <= 0.0:
				_body.position.x = 0.0
				_phase = Phase.FALLING
				_hitbox.set_deferred(&"monitoring", true)
		Phase.FALLING:
			_fall(delta)
		Phase.BROKEN:
			_timer -= delta
			if _timer <= 0.0:
				_reset()


func _fall(delta: float) -> void:
	_velocity += gravity * delta
	var step: float = _velocity * delta
	var from: Vector2 = _tip.global_position
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, step * global_scale.y), 1)
	var result: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		_body.global_position.y += (result[&"position"] as Vector2).y - from.y
		_shatter()
		return
	_body.position.y += step
	if _body.position.y > max_fall_distance:
		_shatter()


func _shatter() -> void:
	_phase = Phase.BROKEN
	_timer = reset_time
	_hitbox.set_deferred(&"monitoring", false)
	_body.visible = false
	Events.camera_shake_requested.emit(3.0, 0.1)


func _reset() -> void:
	_phase = Phase.WAITING
	_velocity = 0.0
	_body.position = Vector2.ZERO
	_body.visible = true
	_hitbox.set_deferred(&"monitoring", false)


func _on_trigger_body_entered(body: Node2D) -> void:
	if _phase == Phase.WAITING and body.is_in_group(&"player"):
		_phase = Phase.SHAKING
		_timer = shake_time


func _on_hitbox_hit(_hurtbox: Hurtbox) -> void:
	_shatter()
