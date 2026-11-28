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
	_check(health.current == health.max_health, "a timed jump clears the outward shot")
	ori.respawn_at(Vector2(150, 650))
	await _frames(65)
	cannons[0].set("_time_left", 0.10)
	await _frames(45)
	var bolt: Area2D = get_tree().get_first_node_in_group(&"stair_spell") as Area2D
	_check(bolt != null and bolt.get("_flight") == 1, "the bolt pauses and warns before rewinding")
	if bolt != null:
		var turn_point: Vector2 = bolt.position
		await _frames(29)
		_check(is_instance_valid(bolt) and bolt.position.x < turn_point.x - 20.0
			and bolt.get("_flight") == 2, "the returning shot retraces the outward path")

	room.queue_free()
	await _frames(2)
	room = LEVEL.instantiate() as Node2D
	add_child(room)
	ori = get_tree().get_first_node_in_group(&"player") as Player
	await _frames(20)
	_check(ori.position.y > 654.0 and ori.position.x < 200.0,
		"Ori starts at the lower-left floor")
	for step: Vector2 in [Vector2(354, 443), Vector2(652, 742), Vector2(952, 1044)]:
		await _walk_to(ori, step.x)
		await _jump_to(ori, step.y)
	_check(absf(ori.position.y - 510.0) < 3.0, "Ori can climb the three lower stairs")
	await _walk_to(ori, 1028)
	Input.action_press(&"move_left")
	Input.action_press(&"jump")
	await _frames(23)
	Input.action_release(&"jump")
	await _frames(2)
	Input.action_press(&"jump")
	await _frames(3)
	_check(not ori.get("_air_jump_available") and ori.velocity.y < -490.0,
		"the second jump gives Ori one new burst of height")
	await _frames(33)
	Input.action_release(&"move_left")
	await _frames(38)
	Input.action_release(&"jump")
	_check(absf(ori.position.y - 310.0) < 3.0, "double jump clears the gap to the upper stairs without stepping stones")
	for step: Vector2 in [Vector2(628, 541), Vector2(378, 286)]:
		await _walk_to(ori, step.x)
		await _jump_to(ori, step.y)
	await _walk_to(ori, 163)
	_check(room.get("_finished") and not ori.is_dead(), "the climb ends at the upper-left exit")
	if _failures == 0:
		print("First level checks passed.")
	get_tree().quit(_failures)


func _walk_to(ori: Player, x: float) -> void:
	var direction: StringName = &"move_right" if ori.position.x < x else &"move_left"
	Input.action_press(direction)
	for frame: int in range(150):
		var remaining: float = x - ori.position.x if direction == &"move_right" else ori.position.x - x
		if remaining < 4.5:
			break
		await _frames(1)
	Input.action_release(direction)


func _jump_to(ori: Player, x: float) -> void:
	Input.action_press(&"jump")
	await _walk_to(ori, x)
	await _frames(44)
	Input.action_release(&"jump")


func _frames(count: int) -> void:
	for frame: int in range(count):
		await get_tree().physics_frame


func _check(passed: bool, message: String) -> void:
	if passed:
		print("PASS  ", message)
	else:
		_failures += 1
		push_error("FAIL  " + message)
