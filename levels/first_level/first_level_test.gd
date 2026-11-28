extends Node

const LEVEL: PackedScene = preload("res://levels/first_level/first_level.tscn")

var _failures: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var room: Node2D = LEVEL.instantiate() as Node2D
	add_child(room)
	var ori: Player = get_tree().get_first_node_in_group(&"player") as Player
	var cannons: Array = room.get("_cannons")
	_check(cannons.size() == 7, "all seven exposed stairs have a cannon")
	for index: int in range(1, cannons.size()):
		cannons[index].stop()
	var health: Health = ori.get_node("Health")
	ori.position = Vector2(530, 259)
	await _frames(12)
	cannons[0].set("_time_left", 0.20)
	await _frames(57)
	_check(health.current == health.max_health - 1, "a standing player takes one spell hit")
	ori.respawn_at(Vector2(530, 259))
	await _frames(38)
	cannons[0].set("_time_left", 0.20)
	await _frames(23)
	Input.action_press(&"jump")
	await _frames(20)
	Input.action_release(&"jump")
	await _frames(16)
	_check(health.current == health.max_health, "a timed jump clears the same shot")

	room.queue_free()
	await _frames(2)
	room = LEVEL.instantiate() as Node2D
	add_child(room)
	ori = get_tree().get_first_node_in_group(&"player") as Player
	await _frames(20)
	Input.action_press(&"move_right")
	await _frames(234)
	Input.action_release(&"move_right")
	await _frames(24)
	_check(ori.position.x > 1100.0 and ori.position.y > 470.0,
		"Ori can descend the upper run and reach the lower right stairs")
	Input.action_press(&"move_left")
	await _frames(285)
	Input.action_release(&"move_left")
	_check(room.get("_finished") and not ori.is_dead(), "the full stair route reaches the exit alive")
	if _failures == 0:
		print("First level checks passed.")
	get_tree().quit(_failures)


func _frames(count: int) -> void:
	for frame: int in range(count):
		await get_tree().physics_frame


func _check(passed: bool, message: String) -> void:
	if passed:
		print("PASS  ", message)
	else:
		_failures += 1
		push_error("FAIL  " + message)
