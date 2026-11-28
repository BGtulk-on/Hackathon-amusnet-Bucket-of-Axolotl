extends Node2D
## Shared script for platforming levels. The scene needs Player, Camera and
## Hud/CompleteLabel as children, and nodes with the unique names %PlayerSpawn,
## %KillZone (Area2D) and %Goal (Area2D) anywhere below it (usually under a scaled
## World node). Falling into the kill zone or dying sends the player back to the
## start; touching the goal completes the level. Runs alone with F6.

@export var respawn_delay: float = 0.8
## How far above the player's feet the camera looks.
@export var camera_height: float = 40.0
## Direction (-1 left, 1 right) the player faces at the start.
@export var start_facing: int = -1

var _completed: bool = false

@onready var _player: Player = $Player
@onready var _spawn: Marker2D = %PlayerSpawn
@onready var _camera: Camera2D = $Camera
@onready var _kill_zone: Area2D = %KillZone
@onready var _goal: Area2D = %Goal
@onready var _complete_label: Label = $Hud/CompleteLabel


func _ready() -> void:
	_kill_zone.body_entered.connect(_on_kill_zone_body_entered)
	_goal.body_entered.connect(_on_goal_body_entered)
	_player.died.connect(_on_player_died)
	_complete_label.visible = false
	_player.global_position = _spawn.global_position
	_player.facing = start_facing
	_snap_camera()


func _process(_delta: float) -> void:
	_camera.global_position = _player.global_position + Vector2(0.0, -camera_height)


func _respawn() -> void:
	_player.respawn_at(_spawn.global_position)
	_snap_camera()


func _snap_camera() -> void:
	_camera.global_position = _player.global_position + Vector2(0.0, -camera_height)
	_camera.reset_smoothing()


func _on_kill_zone_body_entered(body: Node2D) -> void:
	if body == _player:
		_respawn()


func _on_player_died() -> void:
	await get_tree().create_timer(respawn_delay).timeout
	_respawn()


func _on_goal_body_entered(body: Node2D) -> void:
	if body != _player or _completed:
		return
	_completed = true
	_complete_label.visible = true
	_player.set_controls_enabled(false)
	var flow: Node = get_node_or_null(^"/root/GameFlow")
	if flow != null and flow.has_method(&"advance"):
		flow.call(&"advance")
