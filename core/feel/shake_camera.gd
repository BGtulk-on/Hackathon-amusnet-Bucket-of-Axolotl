class_name ShakeCamera
extends Camera2D
## Camera2D that shakes on Events.camera_shake_requested(strength, duration)
## and, optionally, follows the first node in `follow_group`.
## Shake runs on real time, so it keeps going during hit-stop.

## Group of the node to follow. Empty = do not follow.
@export var follow_group: StringName = &"player"
## Offset from the followed node (look a bit above the feet).
@export var follow_offset: Vector2 = Vector2(0, -60)
## Offset in pixels at strength 1.
@export var max_shake_offset: Vector2 = Vector2(22, 16)
## Small rotation in radians at strength 1.
@export var max_shake_rotation: float = 0.02

var _strength: float = 0.0
var _duration: float = 0.0
var _time_left: float = 0.0
var _last_usec: int = 0
var _target: Node2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ignore_rotation = false
	_last_usec = Time.get_ticks_usec()
	Events.camera_shake_requested.connect(_on_camera_shake_requested)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real_delta := float(now - _last_usec) / 1000000.0
	_last_usec = now
	_follow()
	if _time_left > 0.0:
		_time_left = maxf(_time_left - real_delta, 0.0)
		var fall_off := _time_left / _duration
		var amount := _strength * fall_off * fall_off
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * max_shake_offset * amount
		rotation = randf_range(-1.0, 1.0) * max_shake_rotation * amount
	elif offset != Vector2.ZERO or rotation != 0.0:
		offset = Vector2.ZERO
		rotation = 0.0


## Shake directly (Events.camera_shake_requested calls this).
func shake(strength: float, duration: float) -> void:
	if duration <= 0.0 or strength <= 0.0:
		return
	var remaining := _strength * (_time_left / _duration) if _time_left > 0.0 else 0.0
	_strength = maxf(strength, remaining)
	_duration = duration
	_time_left = duration


func _on_camera_shake_requested(strength: float, duration: float) -> void:
	shake(strength, duration)


func _follow() -> void:
	if follow_group == &"":
		return
	if _target == null or not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group(follow_group) as Node2D
		if _target == null:
			return
		global_position = _target.global_position + follow_offset
		reset_smoothing()
	global_position = _target.global_position + follow_offset
