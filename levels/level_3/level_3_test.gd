extends Node

const LEVEL: PackedScene = preload("res://levels/level_3/level_3.tscn")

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
	await _verify_spike()
	await _verify_void()
	await _verify_one_dash_falls_short()
	await _verify_route()
	if _failures == 0:
		print("Level 3 checks passed.")
	get_tree().quit(_failures)


func _verify_spike() -> void:
	var room: Node2D = LEVEL.instantiate() as Node2D
	add_child(room)
	var ori: Player = room.get("_player")
	var hit_platform: StaticBody2D = _platform_at(room, Vector2i(76, 13))
	var nearby_platform: StaticBody2D = _platform_at(room, Vector2i(69, 12))
	var spike: FallingSpike
	var shortest: float = INF
	var tallest: float = 0.0
	var matched_shapes: bool = true
	for child: Node in room.get_children():
		var pillar: FallingSpike = child as FallingSpike
		if pillar == null:
			continue
		var drop: CollisionShape2D = pillar.get_node(^"DropShape") as CollisionShape2D
		var contact: CollisionShape2D = pillar.get_node(^"ContactZone/HitShape") as CollisionShape2D
		var footprint: ConvexPolygonShape2D = drop.shape as ConvexPolygonShape2D
		shortest = minf(shortest, footprint.points[3].y - footprint.points[0].y)
		tallest = maxf(tallest, footprint.points[3].y - footprint.points[0].y)
		matched_shapes = matched_shapes and drop.shape == contact.shape
		if is_equal_approx(pillar.position.x, 2448.0):
			spike = pillar
	_check(tallest > shortest * 1.9 and matched_shapes,
		"the falling pillars have different sizes with matching impact and damage shapes")
	await _frames(35)
	_check(is_instance_valid(spike) and spike.velocity == Vector2.ZERO, "a distant spike stays suspended")
	ori.respawn_at(Vector2(2485, 416))
	await _frames(12)
	_check(spike.velocity == Vector2.ZERO and is_instance_valid(hit_platform.get_node(^"Slab")),
		"approaching a spike gives a warning before it drops")
	await _frames(38)
	_check(is_instance_valid(spike) and spike.velocity.y > 0.0, "entering the lane releases the spike")
	await _frames(18)
	_check(not is_instance_valid(hit_platform),
		"the falling spike removes the impacted platform")
	_check(is_instance_valid(nearby_platform.get_node(^"Slab")),
		"the impact leaves neighboring platforms in place")
	await _frames(34)
	_check(ori.is_dead(), "the broken platform loses collision and Ori falls into the void")
	room.queue_free()
	await _frames(2)

	room = LEVEL.instantiate() as Node2D
	add_child(room)
	ori = room.get("_player")
	ori.respawn_at(Vector2(2448, 416))
	await _frames(61)
	var health: Health = ori.get_node("Health")
	_check(health.current == health.max_health - 2 and not ori.is_dead(),
		"a falling spike costs two vitality on contact")
	room.queue_free()
	await _frames(2)


func _platform_at(room: Node2D, cell: Vector2i) -> StaticBody2D:
	var platforms: Dictionary[StaticBody2D, Rect2i] = room.get("_breakable")
	for platform: StaticBody2D in platforms:
		if platforms[platform].has_point(cell):
			return platform
	return null


func _verify_void() -> void:
	var flow: FlowProbe = FlowProbe.new()
	add_child(flow)
	var room: Node2D = LEVEL.instantiate() as Node2D
	add_child(room)
	room.set("_flow", flow)
	var ori: Player = room.get("_player")
	var health: Health = ori.get_node("Health")
	ori.respawn_at(Vector2(2540, 529))
	await _frames(2)
	_check(ori.is_dead() and health.current == 0, "the void kills immediately at full health during respawn immunity")
	var jump: InputEventAction = InputEventAction.new()
	jump.action = &"jump"
	jump.pressed = true
	room.call(&"_unhandled_input", jump)
	await _frames(2)
	_check(flow.retries == 1 and flow.advances == 0, "retry restarts the GameFlow step")
	room.queue_free()
	await _frames(2)

	room = LEVEL.instantiate() as Node2D
	add_child(room)
	room.set("_flow", flow)
	ori = room.get("_player")
	ori.respawn_at(Vector2(76, 128))
	await _frames(4)
	_check(flow.advances == 1 and not ori.is_dead(), "the finish gate advances GameFlow once")
	room.queue_free()
	flow.queue_free()
	await _frames(2)


func _verify_one_dash_falls_short() -> void:
	var room: Node2D = LEVEL.instantiate() as Node2D
	add_child(room)
	var ori: Player = room.get("_player")
	ori.respawn_at(Vector2(2225, 384))
	await _frames(4)
	Input.action_press(&"move_left")
	Input.action_press(&"jump")
	await _frames(21)
	Input.action_press(&"dash")
	await _frames(2)
	Input.action_release(&"dash")
	await _frames(65)
	Input.action_release(&"jump")
	Input.action_release(&"move_left")
	_check(ori.is_dead(), "one jump and air dash fall short of the first widened chasm")
	room.queue_free()
	await _frames(2)


func _verify_route() -> void:
	var room: Node2D = LEVEL.instantiate() as Node2D
	add_child(room)
	var ori: Player = room.get("_player")
	# Keep accelerated tests deterministic without changing real-time gameplay.
	if OS.get_cmdline_user_args().has("--skip-hit-stop"):
		ori.hit_stop_duration = 0.0
	await _frames(4)
	_check(ori.position.x > 3300.0 and ori.is_on_floor(), "Ori begins in the new eastern chamber")
	await _cross(ori, 3344, 3232, 384)
	await _cross(ori, 3182, 3070, 352)
	await _cross(ori, 3023, 2923, 416)
	await _cross(ori, 2896, 2781, 416)
	await _cross(ori, 2630, 2460, 416)
	await _cross(ori, 2420, 2260, 384)
	await _pogo_cross(ori, 2225, 2004, 1777)
	await _cross(ori, 1773, 1640, 352)
	await _cross(ori, 1558, 1455, 384)
	await _pogo_cross(ori, 1455, 1228, 1009, true)
	await _cross(ori, 887, 755, 384)
	await _cross(ori, 694, 585, 416)
	await _cross(ori, 560, 451, 384)
	await _cross(ori, 430, 369, 352)
	await _climb_exit(ori, room.get_node(^"CrystalSeal"))
	_check(room.get("_finished") and not ori.is_dead(), "the right-to-left route reaches the upper-left gate")


func _cross(ori: Player, launch: float, target: float, floor: float, dash: bool = false) -> void:
	await _walk_to(ori, launch)
	Input.action_press(&"move_left")
	Input.action_press(&"jump")
	if dash:
		await _frames(11)
		Input.action_press(&"dash")
		await _frames(2)
		Input.action_release(&"dash")
	await _walk_to(ori, target)
	await _wait_for_floor(ori)
	Input.action_release(&"jump")
	_check(ori.is_on_floor() and absf(ori.position.y - floor) < 2.0,
		"the route lands on the ledge near x=%d" % target)


func _pogo_cross(ori: Player, launch: float, crystal: float, target: float, dash_in: bool = false) -> void:
	await _walk_to(ori, launch)
	Input.action_press(&"jump")
	if dash_in:
		Input.action_press(&"move_left")
		await _frames(8)
		Input.action_press(&"dash")
		await _frames(2)
		Input.action_release(&"dash")
	await _walk_to(ori, crystal + 36)
	if dash_in:
		_check(ori.get("_air_dashes_left") == 0, "the approach spends Ori's air dash")
	for frame: int in range(27):
		if ori.position.y >= 315.0 or ori.is_dead():
			break
		await _frames(1)
	Input.action_press(&"attack_down")
	await _walk_to(ori, crystal + 22)
	Input.action_release(&"attack_down")
	for frame: int in range(12):
		if ori.velocity.y < -500.0 or ori.is_dead():
			break
		await _frames(1)
	_check(ori.velocity.y < -500.0, "the down slash bounces Ori off the crystal near x=%d" % crystal)
	_check(ori.get("_air_dashes_left") == ori.air_dashes, "a crystal bounce replenishes Ori's air dash")
	Input.action_press(&"move_left")
	var states: StateMachine = ori.get_node("StateMachine") as StateMachine
	for frame: int in range(180):
		if states.get_state_name() != &"AttackDown" or ori.is_dead():
			break
		await _frames(1)
	Input.action_press(&"dash")
	await _frames(2)
	Input.action_release(&"dash")
	await _walk_to(ori, target)
	await _wait_for_floor(ori)
	Input.action_release(&"jump")
	_check(ori.is_on_floor() and absf(ori.position.y - 384.0) < 2.0,
		"the bounce and air dash reach the far ledge near x=%d" % target)


func _climb_exit(ori: Player, seal: CrystalSeal) -> void:
	Input.action_press(&"move_left")
	Input.action_press(&"jump")
	for frame: int in range(28):
		await _frames(1)
		if ori.is_on_wall_only() and ori.get_wall_normal().x > 0.9:
			break
	_check(ori.is_on_wall_only() and ori.get_wall_normal().x > 0.9, "Ori reaches the upper pillar")
	Input.action_release(&"jump")
	for frame: int in range(30):
		await _frames(1)
		if ori.velocity.y >= 0.0:
			break
	Input.action_press(&"jump")
	await _frames(3)
	_check(ori.velocity.y < -400.0, "Ori can kick from the upper pillar")
	await _walk_to(ori, 304)
	await _wait_for_floor(ori)
	Input.action_release(&"jump")
	_check(ori.is_on_floor() and absf(ori.position.y - 192.0) < 2.0, "Ori lands on top of the pillar")
	await _frames(3)
	Input.action_press(&"jump")
	await _walk_to(ori, 142)
	await _wait_for_floor(ori)
	Input.action_release(&"jump")
	_check(ori.position.x > 130.0 and is_instance_valid(seal), "the crystal seal blocks the exit")
	for strike: int in range(2):
		Input.action_press(&"attack")
		await _frames(2)
		Input.action_release(&"attack")
		await _frames(25)
	_check(not is_instance_valid(seal), "two strikes shatter the seal")
	await _walk_to(ori, 76)


func _walk_to(ori: Player, target: float) -> void:
	var action: StringName = &"move_left" if ori.position.x > target else &"move_right"
	var sign: float = -1.0 if action == &"move_left" else 1.0
	Input.action_press(action)
	for frame: int in range(120):
		if (target - ori.position.x) * sign < 4.0 or ori.is_dead():
			break
		await _frames(1)
	Input.action_release(action)


func _wait_for_floor(ori: Player) -> void:
	for frame: int in range(65):
		if ori.is_on_floor() or ori.is_dead():
			break
		await _frames(1)


func _frames(count: int) -> void:
	for frame: int in range(count):
		await get_tree().physics_frame


func _check(passed: bool, description: String) -> void:
	if passed:
		print("PASS  ", description)
	else:
		_failures += 1
		push_error("FAIL  " + description)
