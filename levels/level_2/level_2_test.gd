extends Node

const LEVEL: PackedScene = preload("res://levels/level_2/level_2.tscn")

class FlowProbe extends Node:
	var advances: int = 0
	var retries: int = 0

	func advance() -> void:
		advances += 1

	func retry_current() -> void:
		retries += 1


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
	var echo: StairSporeBloom = mushroom.get("_echo")
	_check(is_instance_valid(echo) and is_equal_approx(echo.position.x, 420.0)
		and echo.extra_warning > 0.0, "upper mushrooms mark a staggered second blast toward the exit")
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
	_check(is_instance_valid(bloom) and bloom.position.is_equal_approx(Vector2(1100, 367)),
		"the shelf mushroom marks an aerial burst in the gap")

	perch.stop()
	ori.respawn_at(Vector2(230, 660))
	await _frames(5)
	Input.action_press(&"jump")
	await _frames(12)
	Input.action_release(&"jump")
	await _frames(2)
	Input.action_press(&"jump")
	await _frames(3)
	_check(ori.velocity.y > -390.0 and ori.get("_last_wall") == 0.0,
		"a second press out in the open cannot launch Ori")
	Input.action_release(&"jump")

	ori.respawn_at(Vector2(1004, 510))
	await _frames(5)
	Input.action_press(&"move_left")
	Input.action_press(&"jump")
	await _frames(23)
	Input.action_press(&"dash")
	await _frames(4)
	_check(ori.velocity.x < -500.0, "Ori can still air dash in Level 2")
	Input.action_release(&"dash")
	Input.action_release(&"move_left")
	Input.action_release(&"jump")
	await _frames(45)
	_check(ori.is_on_floor() and ori.position.y > 500.0,
		"an air dash cannot bypass the wall kick to the upper shelf")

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
	await _walk_to(ori, 1004)
	await _frames(3)
	var hint: Label = room.get("_hint")
	_check(hint.text.contains("kick left"), "the approach shows the wall-jump prompt")

	Input.action_press(&"move_right")
	Input.action_press(&"jump")
	for frame: int in range(45):
		await _frames(1)
		if ori.is_on_wall_only():
			break
	_check(ori.is_on_wall_only() and ori.get_wall_normal().x < -0.9,
		"Ori can reach the marked wall with a ground jump")
	Input.action_release(&"jump")
	await _frames(7)
	_check(ori.is_on_wall_only() and ori.velocity.y <= 125.0,
		"holding toward the wall slows the descent before takeoff")
	Input.action_release(&"move_right")
	Input.action_press(&"move_left")
	Input.action_press(&"jump")
	await _frames(3)
	_check(ori.velocity.x < -300.0 and ori.velocity.y < -550.0,
		"pressing left and jump together kicks Ori away from the wall")
	await _walk_to(ori, 840.0)
	await _frames(34)
	Input.action_release(&"jump")
	_check(absf(ori.position.y - 310.0) < 3.0, "the wall kick clears the gap to the upper stairs")
	_check(hint.text.contains("to the gate"), "the upper stairs show the exit prompt")
	for step: Vector2 in [Vector2(628, 541), Vector2(378, 286)]:
		await _walk_to(ori, step.x)
		await _jump_to(ori, step.y)
	await _walk_to(ori, 163)
	_check(room.get("_finished") and not ori.is_dead(), "the climb ends at the upper-left exit")
	room.free()
	await _check_flow()
	if _failures == 0:
		print("Level 2 checks passed.")
	get_tree().quit(_failures)


func _check_flow() -> void:
	var flow: FlowProbe = FlowProbe.new()
	add_child(flow)
	var room: Node2D = LEVEL.instantiate() as Node2D
	add_child(room)
	room.set("_active_flow", flow)
	var ori: Player = room.get("_player")
	ori.respawn_at(Vector2(161, 210))
	await _frames(4)
	var jump: InputEventAction = InputEventAction.new()
	jump.action = &"jump"
	jump.pressed = true
	room.call(&"_unhandled_input", jump)
	await _frames(2)
	_check(flow.advances == 1 and flow.retries == 0, "the gate advances GameFlow once and ignores replay input")
	room.free()

	room = LEVEL.instantiate() as Node2D
	add_child(room)
	room.set("_active_flow", flow)
	ori = room.get("_player")
	ori.force_death()
	await _frames(2)
	room.call(&"_unhandled_input", jump)
	await _frames(2)
	_check(flow.advances == 1 and flow.retries == 1, "dying retries the active stairs through GameFlow")
	room.free()
	flow.queue_free()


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
