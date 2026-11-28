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
		Vector2(377, 260), Vector2(605, 310), Vector2(1175, 310),
		Vector2(1175, 560), Vector2(684, 610), Vector2(373, 660),
	]
	_check(mushrooms.size() == back_positions.size(), "the six red crosses each have a mushroom")
	for index: int in range(mini(mushrooms.size(), back_positions.size())):
		_check(mushrooms[index].position.is_equal_approx(back_positions[index]),
			"mushroom %d is on the back of its tread" % (index + 1))
		if index != 0:
			mushrooms[index].stop()
	var mushroom: StairSporeMushroom = mushrooms[0]
	var health: Health = ori.get_node("Health")
	await _frames(5)
	_check(mushroom.get("_shot") == null, "a mushroom stays dormant with Ori on a different stair")

	ori.respawn_at(Vector2(500, 260))
	await _frames(2)
	var shot: StairSporeShot = mushroom.get("_shot")
	_check(is_instance_valid(shot) and is_equal_approx(shot.aim_point.x, 500.0),
		"the mushroom locks its aim before releasing a shot")
	await _frames(20)
	_check(shot.is_aiming() and health.current == health.max_health, "the warning deals no damage")
	await _frames(30)
	_check(health.current == health.max_health - 1, "a direct pellet hit costs one vitality")
	await _frames(20)
	_check(health.current == health.max_health - 1, "the spent pellet deals no follow-up damage")

	ori.respawn_at(Vector2(500, 260))
	mushroom.set("_cooldown", 0.0)
	await _frames(3)
	shot = mushroom.get("_shot")
	ori.position.x = 535.0
	await _frames(24)
	_check(is_instance_valid(shot) and is_equal_approx(shot.aim_point.x, 500.0),
		"the pellet keeps its original aim when Ori moves")
	await _frames(32)
	_check(health.current == health.max_health, "a narrow miss causes no splash damage")

	mushroom.stop()
	ori.respawn_at(Vector2(1009, 445))
	var blocked: StairSporeShot = StairSporeShot.new()
	blocked.position = Vector2(804, 419)
	blocked.aim_point = Vector2(1009, 425)
	room.add_child(blocked)
	await _frames(33)
	_check(is_instance_valid(blocked) and blocked.position.x < 840.0 and blocked.velocity.is_zero_approx(),
		"stone stops the projectile before it can reach Ori")
	await _frames(20)
	_check(health.current == health.max_health, "Ori can use the pillar as cover")

	var perch: StairSporeMushroom = mushrooms[2]
	perch.set_physics_process(true)
	ori.respawn_at(Vector2(1100, 350))
	await _frames(3)
	shot = perch.get("_shot")
	_check(is_instance_valid(shot) and shot.aim_point.distance_to(Vector2(1100, 332)) < 2.0,
		"the shelf mushroom aims a pellet into the aerial gap")

	perch.stop()
	ori.respawn_at(Vector2(230, 660))
	await _frames(5)
	Input.action_press(&"jump")
	await _frames(12)
	Input.action_release(&"jump")
	await _frames(2)
	Input.action_press(&"jump")
	await _frames(3)
	_check(ori.velocity.y > -390.0 and ori.get("_last_wall_normal_x") == 0.0,
		"a second press out in the open cannot launch Ori")
	Input.action_release(&"jump")

	ori.respawn_at(Vector2(680, 310))
	await _frames(38)
	await _walk_to(ori, 730)
	_check(health.current == health.max_health - 1, "the spikes damage Ori on contact")

	room.queue_free()
	await _frames(2)
	room = LEVEL.instantiate() as Node2D
	add_child(room)
	ori = get_tree().get_first_node_in_group(&"player") as Player
	health = ori.get_node("Health")
	mushrooms = room.get("_mushrooms")
	for hazard: StairSporeMushroom in mushrooms:
		hazard.stop()
	await _frames(20)
	_check(ori.position.y > 654.0 and ori.position.x < 200.0,
		"Ori starts at the lower-left floor")
	for step: Vector2 in [Vector2(354, 443), Vector2(652, 742)]:
		await _walk_to(ori, step.x)
		await _jump_to(ori, step.y)
	_check(absf(ori.position.y - 560.0) < 3.0, "Ori can climb the two lower steps")
	await _walk_to(ori, 986)
	await _frames(3)
	var hint: Label = room.get("_hint")
	_check(hint.text.contains("pillar"), "the approach shows the wall-jump prompt")

	await _kick_to_platform(ori, Vector2(1023, 445), 467.0)
	await _kick_to_platform(ori, Vector2(1018, 325), 345.0)
	await _jump_to(ori, ori.position.x)
	_check(absf(ori.position.y - 210.0) < 3.0, "Ori jumps from the middle platform onto the upper platform")
	await _jump_to(ori, 858)
	_check(absf(ori.position.y - 210.0) < 3.0, "Ori can cross from the platforms onto the pillar")
	_check(hint.text.contains("to the gate"), "the upper stairs show the exit prompt")
	await _jump_to(ori, 657)
	_check(absf(ori.position.y - 310.0) < 3.0, "Ori can clear the spikes from the top of the pillar")
	_check(health.current == health.max_health, "the jump clears the spikes without damage")
	for step: Vector2 in [Vector2(618, 541), Vector2(378, 286)]:
		await _walk_to(ori, step.x)
		await _jump_to(ori, step.y)
	await _walk_to(ori, 142)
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
	ori.respawn_at(Vector2(142, 210))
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


func _kick_to_platform(ori: Player, platform: Vector2, takeoff_height: float) -> void:
	Input.action_press(&"move_left")
	Input.action_press(&"jump")
	for frame: int in range(45):
		await _frames(1)
		if ori.is_on_wall_only() and ori.get_wall_normal().x > 0.9:
			break
	_check(ori.is_on_wall_only() and ori.get_wall_normal().x > 0.9, "Ori reaches the pillar")
	Input.action_release(&"jump")
	for frame: int in range(70):
		await _frames(1)
		if ori.position.y >= takeoff_height and ori.velocity.y >= 0.0:
			break
	Input.action_press(&"jump")
	await _frames(3)
	_check(ori.velocity.x > 300.0 and ori.velocity.y < -550.0, "Ori wall-jumps away from the pillar")
	Input.action_release(&"move_left")
	Input.action_release(&"jump")
	await _walk_to(ori, platform.x)
	await _frames(46)
	_check(absf(ori.position.y - platform.y) < 3.0, "Ori lands on the platform at y=%d" % platform.y)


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
