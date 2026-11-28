class_name WallTurret
extends Node2D
## Enemy bolted to a wall. While the player is in range it fires a slow Bolt every
## fire_interval seconds; its eye glows for warn_time first so the player can react.
## Three slashes destroy it; it comes back when the player respawns.
## Rotate the node so +X points away from the wall.

const _IDLE_EYE: Color = Color(0.55, 0.2, 0.1)
const _WARN_EYE: Color = Color(1.0, 0.8, 0.3)
const _HURT_FLASH: Color = Color(2.0, 2.0, 2.0)

@export var bolt_scene: PackedScene = preload("res://levels/obstacles/bolt.tscn")
@export var fire_interval: float = 2.2
## Extra wait before the first shot, to stagger turrets that share a wall.
@export var first_shot_delay: float = 0.0
@export var warn_time: float = 0.45
@export var bolt_speed: float = 380.0
@export var activation_range: float = 1100.0
## When true, shots are aimed at the player instead of straight out of the wall.
@export var aim_at_player: bool = false

var _timer: float = 0.0
var _flash_timer: float = 0.0
var _player: Node2D

@onready var _health: Health = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _contact: Hitbox = $Contact
@onready var _visual: Node2D = $Visual
@onready var _eye: Polygon2D = $Visual/Eye
@onready var _muzzle: Marker2D = $Muzzle


func _ready() -> void:
	_health.died.connect(_on_died)
	_hurtbox.hurt.connect(_on_hurt)
	Events.player_respawned.connect(_revive)
	_timer = fire_interval + first_shot_delay


func _physics_process(delta: float) -> void:
	if _health.is_dead():
		return
	_flash_timer = maxf(_flash_timer - delta, 0.0)
	_visual.modulate = _HURT_FLASH if _flash_timer > 0.0 else Color.WHITE
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
	if _player == null or global_position.distance_to(_player.global_position) > activation_range * global_scale.x:
		_eye.color = _IDLE_EYE
		return
	_timer -= delta
	_eye.color = _WARN_EYE if _timer <= warn_time else _IDLE_EYE
	if _timer <= 0.0:
		_fire()
		_timer = fire_interval


func is_destroyed() -> bool:
	return _health.is_dead()


func _fire() -> void:
	var direction: Vector2 = global_transform.x.normalized()
	if aim_at_player:
		direction = (_player.global_position + Vector2(0.0, -20.0) - _muzzle.global_position).normalized()
	var bolt: Bolt = bolt_scene.instantiate() as Bolt
	bolt.velocity = direction * bolt_speed * global_scale.x
	get_parent().add_child(bolt)
	bolt.global_position = _muzzle.global_position


func _on_hurt(_amount: int, _source: Hitbox) -> void:
	_flash_timer = 0.08


func _on_died() -> void:
	visible = false
	_hurtbox.set_deferred(&"monitorable", false)
	_contact.set_deferred(&"monitoring", false)
	Events.camera_shake_requested.emit(4.0, 0.15)


func _revive() -> void:
	_health.reset()
	visible = true
	_hurtbox.set_deferred(&"monitorable", true)
	_contact.set_deferred(&"monitoring", true)
	_timer = fire_interval + first_shot_delay
