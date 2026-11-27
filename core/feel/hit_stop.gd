class_name HitStop
extends Node
## Freeze-frame on impact. Listens to Events.hit_stop_requested(seconds) and drops
## Engine.time_scale for that many real seconds. The timer ignores time scale.
## The Player scene carries one, so every gameplay scene has hit-stop.

## Time scale while frozen. 0.05 = almost stopped but not paused.
@export_range(0.0, 1.0) var frozen_time_scale: float = 0.05
## Requests longer than this are clamped, so a bug can never freeze the game.
@export var max_seconds: float = 0.3

var _until_msec: int = 0
var _active: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.hit_stop_requested.connect(_on_hit_stop_requested)


func _exit_tree() -> void:
	if _active:
		Engine.time_scale = 1.0
		_active = false


func _on_hit_stop_requested(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var end_msec := Time.get_ticks_msec() + int(minf(seconds, max_seconds) * 1000.0)
	_until_msec = maxi(_until_msec, end_msec)
	if _active:
		return
	_active = true
	Engine.time_scale = frozen_time_scale
	while _active and Time.get_ticks_msec() < _until_msec:
		var remaining := float(_until_msec - Time.get_ticks_msec()) / 1000.0
		await get_tree().create_timer(maxf(remaining, 0.001), true, false, true).timeout
	if _active:
		Engine.time_scale = 1.0
		_active = false
