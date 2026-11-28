class_name SporeMushroom
extends Node2D
## A glowing mushroom that spits a spore bolt in one direction every fire_interval
## seconds while the player is near. Its cap brightens for warn_time before each shot.
## Shots are Bolts: they break on walls and the player, and can be slashed.
## Place the node on the floor; direction -1 shoots left, 1 shoots right.

const _IDLE: Color = Color(0.75, 0.95, 0.9)
const _WARN: Color = Color(1.6, 2.0, 1.8)
const _SHOT_TINT: Color = Color(0.45, 1.0, 0.8)

@export var bolt_scene: PackedScene = preload("res://levels/obstacles/bolt.tscn")
@export_enum("Left:-1", "Right:1") var direction: int = 1
@export var fire_interval: float = 2.2
## Extra wait before the first shot, to stagger mushrooms.
@export var first_shot_delay: float = 0.0
@export var warn_time: float = 0.45
@export var shot_speed: float = 260.0
@export var activation_range: float = 900.0
## Height of the shot above the floor.
@export var shot_height: float = 18.0
## Hangs on a wall instead of standing on the floor: place the node on the wall face;
## the cap points away from the wall (toward direction) and shoots straight out.
@export var on_wall: bool = false

var _timer: float = 0.0
var _player: Node2D

@onready var _cap: Sprite2D = $Cap


func _ready() -> void:
	add_to_group(&"vision_glow")
	_cap.flip_h = direction < 0
	if on_wall:
		_cap.flip_h = false
		_cap.rotation = direction * PI * 0.5
		_cap.position = Vector2(direction * 23.0, 0.0)
		WallMushroomRock.attach(self, float(direction))
	_timer = fire_interval + first_shot_delay


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
	if _player == null or global_position.distance_to(_player.global_position) > activation_range * global_scale.x:
		_cap.modulate = _IDLE
		return
	_timer -= delta
	_cap.modulate = _WARN if _timer <= warn_time else _IDLE
	if _timer <= 0.0:
		_fire()
		_timer = fire_interval


func _fire() -> void:
	var bolt: Bolt = bolt_scene.instantiate() as Bolt
	bolt.velocity = Vector2(direction * shot_speed, 0.0) * global_scale.x
	bolt.modulate = _SHOT_TINT
	bolt.add_to_group(&"vision_glow")
	get_parent().add_child(bolt)
	var muzzle: Vector2 = Vector2(direction * 48.0, 0.0) if on_wall else Vector2(direction * 16.0, -shot_height)
	bolt.global_position = global_position + muzzle * global_scale.x
	for child: Node in bolt.get_children():
		if child is CanvasItem:
			CaveRoomEffects.keep_lit(child as CanvasItem)
