extends Node

const LEVEL: PackedScene = preload("res://levels/first_level/first_level.tscn")

var _failures: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var room: Node2D = LEVEL.instantiate() as Node2D
	add_child(room)
	var ori: Player = get_tree().get_first_node_in_group(&"player") as Player
	var mushrooms: Array[StairSporeMushroom] = room.get("_mushrooms")
	var back_positions: Array[Vector2] = [
		Vector2(114, 210), Vector2(364, 260), Vector2(614, 310), Vector2(1166, 360),
		Vector2(1166, 510), Vector2(966, 560), Vector2(666, 610),
	]
	_check(mushrooms.size() == back_positions.size(), "all seven treads have a spore mushroom")
	for index: int in range(mini(mushrooms.size(), back_positions.size())):
		_check(mushrooms[index].position.is_equal_approx(back_positions[index]),
			"mushroom %d is on the back of its tread" % (index + 1))
		if index != 1:
			mushrooms[index].stop()
	var mushroom: StairSporeMushroom = mushrooms[1]
	var health: Health = ori.get_node("Health")
	await _frames(5)
	_check(mushroom.get("_bloom") == null, "a mushroom stays dormant with Ori on a different stair")

	ori.respawn_at(Vector2(500, 260))
	await _frames(2)
	var bloom: StairSporeBloom = mushroom.get("_bloom")
	_check(is_instance_valid(bloom) and absf(bloom.position.x - 500.0) < 1.0,
		"approaching the mushroom marks Ori's position before launch")
	await _frames(57)
	_check(health.current == health.max_health, "the warning and traveling spore do not damage Ori")
	await _frames(13)
	_check(health.current == health.max_health - 1, "standing inside the marked bloom costs one vitality")
	await _frames(21)
	_check(health.current == health.max_health - 1, "the fading bloom deals no follow-up damage")

	ori.respawn_at(Vector2(500, 260))
	await _frames(38)
	mushroom.set("_cooldown", 0.0)
	await _frames(3)
	bloom = mushroom.get("_bloom")
	var target: Vector2 = bloom.position if is_instance_valid(bloom) else Vector2.INF
	await _frames(49)
	Input.action_press(&"jump")
	await _walk_to(ori, 570.0)
	_check(is_instance_valid(bloom) and bloom.position == target,
		"the landing ring stays fixed while Ori moves")
	await _frames(24)
	Input.action_release(&"jump")
	_check(health.current == health.max_health, "jumping away from the marked bloom avoids damage")

	mushroom.stop()
	var perch: StairSporeMushroom = mushrooms[3]
	perch.set_physics_process(true)
	ori.respawn_at(Vector2(1100, 385))
	await _frames(3)
	bloom = perch.get("_bloom")
	_check(is_instance_valid(bloom) and bloom.position.is_equal_approx(Vector2(1100, 336)),
		"the shelf mushroom marks an aerial burst in the gap")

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
