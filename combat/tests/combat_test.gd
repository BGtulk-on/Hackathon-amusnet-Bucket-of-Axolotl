extends Node

const ARENA: PackedScene = preload("res://combat/arena/arena.tscn")
const ENEMY: PackedScene = preload("res://combat/enemy/ash_crawler.tscn")

var _phase: int = -1
var _player_health: int = 6
var _failures: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var arena: Node2D = _standard_arena()
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	boss.phase_changed.connect(func(phase: int) -> void: _phase = phase)
	player.connect(&"health_changed",
		func(current: int, _maximum: int) -> void: _player_health = current)
	boss.stop_attacks()
	await _frames(25)
	await _jump_right(34)
	_check(absf(player.position.y - 479.0) < 3.0, "first island is reachable")
	await _jump_right(34)
	_check(absf(player.position.y - 368.0) < 3.0, "second island is reachable")
	await _jump_right(28)
	_check(absf(player.position.y - 239.0) < 3.0, "center island clears the worm")
	await _move_right(39)
	await _frames(35)
	_check(player.position.x > 760.0, "a player can cross to the right flank")

	_place(player, Vector2(240, 601))
	boss.start_intro()
	boss.take_damage(1)
	_check(boss.current_health == 12, "closed crown resists damage")
	await _wait_phase(Eclipse.Phase.JAB_WINDUP)
	await _jump_after(33)
	await _wait_phase(Eclipse.Phase.RECOVER)
	_check(_player_health == 6, "jumping after the jab locks avoids the hit")
	_check(boss.is_crown_open(), "jab recovery exposes the crown")

	_place(player, Vector2(565, 333))
	await _swing()
	_check(boss.current_health == 11, "one slash damages the exposed crown once")

	_place(player, Vector2(977, 601))
	Input.action_press(&"move_left")
	await _frames(2)
	Input.action_release(&"move_left")
	await _wait_phase(Eclipse.Phase.ORB)
	var orb: CinderOrb = boss.get_node_or_null("CinderOrb") as CinderOrb
	_check(orb != null, "magic tentacle launches an orb")
	await _reflect_orb(orb, player)
	await _wait_phase(Eclipse.Phase.STAGGERED)
	_check(boss.current_health == 8, "sword reflection returns damage to the crown")
	_check(_player_health == 6, "the reflected orb does not hurt the player")
	_check(boss.is_crown_open(), "return leaves the crown vulnerable")

	_place(player, Vector2(240, 601))
	boss.stop_attacks()
	boss.start_intro()
	await _wait_phase(Eclipse.Phase.JAB)
	await _wait_phase(Eclipse.Phase.RECOVER)
	_check(_player_health == 4, "remaining in the jab takes one hit")
	_place(player, Vector2(1050, 601))
	var crawler: AshCrawler = ENEMY.instantiate() as AshCrawler
	crawler.position = Vector2(1170, 604)
	arena.add_child(crawler)
	await _frames(60)
	_check(_player_health == 3, "crawler windup leads to one lunge hit")
	boss.stop_attacks()
	_place(player, crawler.position - Vector2(54, 6))
	Input.action_press(&"move_right")
	await _frames(1)
	Input.action_release(&"move_right")
	var kills: Array[int] = [0]
	crawler.died.connect(func() -> void: kills[0] += 1)
	await _swing()
	await _frames(12)
	await _swing()
	_check(kills[0] == 1, "two sword hits defeat the crawler")
	crawler.queue_free()

	arena.queue_free()
	await _frames(2)
	arena = _standard_arena()
	arena.set(&"boss_health", 1)
	add_child(arena)
	boss = get_tree().get_first_node_in_group(&"boss") as Eclipse
	boss.phase_changed.connect(func(phase: int) -> void: _phase = phase)
	var deaths: Array[int] = [0]
	boss.died.connect(func() -> void: deaths[0] += 1)
	await _wait_phase(Eclipse.Phase.RECOVER)
	boss.take_damage(1)
	boss.take_damage(1)
	await _frames(2)
	_check(boss.current_health == 0 and _phase == Eclipse.Phase.DEFEATED,
		"zero health ends the encounter")
	_check(deaths[0] == 1, "boss death emits once")
	_check((boss.get_node("RootedBody/CollisionShape2D") as CollisionShape2D).disabled,
		"boss defeat clears the path")
	arena.queue_free()
	await _frames(2)
	await _test_advanced()
	await _frames(2)
	await _test_challenge()
	await _test_ledge_clearance()
	await _frames(2)
	await _test_weak_points()
	await _frames(2)
	await _test_echo_combat()
	await _frames(2)
	await _test_echo_choices()
	await _frames(2)
	await _test_precise_tentacles()
	await _frames(2)
	await _test_attack_direction()
	await _frames(2)
	await _test_unpredictable_attacks()
	await _frames(2)
	await _test_cataclysm()
	await _frames(2)
	await _test_chamber_interactables()
	await _frames(2)
	await _test_opening_cinematic()
	await _frames(2)
	await _test_ori_integration()
	if _failures == 0:
		print("Combat test passed.")
	get_tree().quit(1 if _failures > 0 else 0)


func _test_advanced() -> void:
	var arena: Node2D = _standard_arena()
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	_player_health = 6
	player.connect(&"health_changed",
		func(current: int, _maximum: int) -> void: _player_health = current)
	boss.phase_changed.connect(func(phase: int) -> void: _phase = phase)
	await _wait_phase(Eclipse.Phase.JAB_WINDUP)
	await _jump_after(33)
	await _wait_phase(Eclipse.Phase.RECOVER)
	boss.take_damage(6)
	_check(boss.is_desperate(), "half health unlocks advanced attacks")
	await _wait_phase(Eclipse.Phase.ORB)
	await _wait_phase(Eclipse.Phase.JAB_WINDUP)
	_check(boss.has_follow_up(), "the first eligible low-health exchange uses an advanced attack")
	await _jump_after(33)
	await _wait_phase(Eclipse.Phase.JAB)
	var first_direction: Vector2 = boss._direction
	await _wait_phase(Eclipse.Phase.ECHO_WINDUP)
	_check(not boss.is_crown_open(), "the first thrust in a combo does not expose the crown")
	_place(player, Vector2(915, 601))
	await _frames(24)
	_check(first_direction.dot(boss._direction) < 0.0, "second thrust aims at the new flank")
	_place(player, Vector2(240, 601))
	await _wait_phase(Eclipse.Phase.RECOVER)
	_check(boss.is_crown_open(), "the combo ends with a punish window")

	boss._random.seed = 924
	var picked_fault: bool = false
	var repeated_jab: bool = false
	for index: int in range(20):
		var attack: Eclipse.Attack = boss._choose_attack()
		picked_fault = picked_fault or attack == Eclipse.Attack.FAULT
		repeated_jab = repeated_jab or attack in [Eclipse.Attack.JAB, Eclipse.Attack.DOUBLE_JAB]
	_check(picked_fault and not repeated_jab, "grounded selection varies and excludes the last family")
	_place(player, Vector2(515, 358))
	var picked_fault_on_island: bool = false
	for index: int in range(20):
		picked_fault_on_island = picked_fault_on_island or boss._choose_attack() == Eclipse.Attack.FAULT
	_check(not picked_fault_on_island, "elevated players do not trigger a ground fault")
	_place(player, Vector2(240, 601))
	await _frames(2)
	var health_before: int = _player_health
	boss._begin_attack(Eclipse.Attack.FAULT)
	await _frames(28)
	await _move_right(30)
	await _wait_phase(Eclipse.Phase.RECOVER)
	_check(_player_health == health_before, "stepping out of the locked fault column avoids it")
	await _frames(47)
	boss._begin_attack(Eclipse.Attack.FAULT)
	await _wait_phase(Eclipse.Phase.RECOVER)
	_check(_player_health == health_before - 2, "standing in the fault takes one hit")

	_place(player, Vector2(977, 601))
	Input.action_press(&"move_left")
	await _frames(2)
	Input.action_release(&"move_left")
	boss._begin_attack(Eclipse.Attack.DELAYED_ORB)
	await _wait_phase(Eclipse.Phase.ORB)
	var orb: CinderOrb = boss.get_node_or_null("CinderOrb") as CinderOrb
	_check(orb != null and orb.is_charging(), "violet orb hangs in place on release")
	if orb != null:
		var origin: Vector2 = orb.position
		await _frames(31)
		_check(orb.is_charging() and orb.position.is_equal_approx(origin),
			"the delayed orb holds through its visible countdown")
		await _reflect_orb(orb, player)
	await _wait_phase(Eclipse.Phase.STAGGERED)
	_check(boss.current_health == 3, "the delayed orb can be reflected after launch")

	_place(player, Vector2(809, 473))
	boss._begin_attack(Eclipse.Attack.DELAYED_ORB)
	await _wait_phase(Eclipse.Phase.CAST)
	await _frames(61)
	_place(player, Vector2(811, 473))
	await _swing()
	await _wait_phase(Eclipse.Phase.DEFEATED)
	_check(boss.current_health == 0, "the waiting orb can be reflected before launch")
	arena.queue_free()


func _test_challenge() -> void:
	var previous_canvas: Vector2i = get_window().content_scale_size
	var arena: Node2D = _arena_for_combat()
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	_player_health = 6
	player.connect(&"health_changed",
		func(current: int, _maximum: int) -> void: _player_health = current)
	boss.phase_changed.connect(func(phase: int) -> void: _phase = phase)
	_check(get_window().content_scale_size == Vector2i(1920, 1080),
		"challenge arena runs on a 1920 by 1080 canvas")
	_check(boss.current_health == 24 and boss.position == Vector2(960, 930),
		"challenge arena positions the larger 24 HP boss at center")
	await _frames(25)
	await _jump_right(34)
	_check(absf(player.position.y - 718.5) < 3.0, "the enlarged islands remain reachable")

	boss._enter(Eclipse.Phase.REST, 2.0)
	_place(player, Vector2(827, 901))
	await _frames(12)
	_check(_player_health == 5, "pressing against the fitted body deals one chip hit")
	await _frames(12)
	_check(_player_health == 5, "body contact respects player invulnerability")
	boss._weak_point = Eclipse.WeakPoint.CROWN
	boss._enter(Eclipse.Phase.RECOVER, 1.20)
	_place(player, Vector2(848, 500))
	await _swing()
	_check(boss.current_health == 21, "the exposed crown rewards a more difficult route")

	_place(player, Vector2(332, 900))
	await _frames(55)
	boss._begin_attack(Eclipse.Attack.SWEEP)
	_check(boss._strikes.size() == 1, "crosslash sweeps only the middle band")
	await _wait_phase(Eclipse.Phase.RECOVER)
	_check(_player_health == 5, "staying on the floor passes under the crosslash")

	boss._begin_attack(Eclipse.Attack.RIFT)
	await _wait_phase(Eclipse.Phase.RIFT)
	_check(boss._strikes.size() == 3, "rift rain marks three sequential strikes")
	await _frames(22)
	_check(_player_health == 2, "standing in a rift column costs three HP")
	await _wait_phase(Eclipse.Phase.RECOVER)
	_check(_player_health == 2 and boss.is_weak_point_open(),
		"rift rain ends in an exposed weak-point window")
	arena.queue_free()
	await _frames(2)
	_check(get_window().content_scale_size == previous_canvas,
		"leaving the arena restores the project's viewport")


func _test_ledge_clearance() -> void:
	var arena: Node2D = _arena_for_combat()
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	boss.stop_attacks()
	for side: float in [-1.0, 1.0]:
		_place(player, Vector2(960.0 + side * 198.0, 545.0))
		await _frames(12)
		_check(player.is_on_floor(), "the trimmed upper island still supports the player")
		var inward: StringName = &"move_right" if side < 0.0 else &"move_left"
		var outward: StringName = &"move_left" if side < 0.0 else &"move_right"
		Input.action_press(inward)
		await _frames(18)
		Input.action_release(inward)
		await _frames(47)
		_check(player.is_on_floor() and player.position.y > 897.0,
			"walking off the inner edge clears the boss and reaches the floor")
		var flank: float = player.position.x
		Input.action_press(outward)
		await _frames(19)
		Input.action_release(outward)
		_check((player.position.x - flank) * side > 105.0,
			"the player can walk away from the boss after the drop")
	_place(player, Vector2(762.0, 545.0))
	await _frames(12)
	await _jump_right(28)
	_check(absf(player.position.y - 358.5) < 3.0,
		"the trimmed island still allows the jump above Eclipse")
	_place(player, Vector2(809.0, 491.0))
	player.call(&"take_damage", 6)
	await _frames(75)
	_check(player.is_on_floor() and player.position.y > 897.0,
		"a player defeated in midair falls through the gap to the floor")
	arena.queue_free()


func _test_weak_points() -> void:
	var arena: Node2D = _arena_for_combat()
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	await _frames(5)
	boss.stop_attacks()
	boss._random.seed = 413
	var seen: Array[Eclipse.WeakPoint] = []
	var repeated: bool = false
	for target: Vector2 in [Vector2(-250, -4), Vector2(250, -4), Vector2(-74, -245)]:
		for index: int in range(12):
			var last: Eclipse.WeakPoint = boss._weak_point
			boss._pick_weak_point(target)
			repeated = repeated or boss._weak_point == last
			if not seen.has(boss._weak_point):
				seen.append(boss._weak_point)
	_check(seen.size() == 7 and not repeated,
		"position-aware selection reaches all seven spots without immediate repeats")

	boss._weak_point = Eclipse.WeakPoint.LEFT_ROOT
	boss._weak_point_spent = false
	boss._enter(Eclipse.Phase.JAB_WINDUP, 1.0)
	_place(player, Vector2(655, 864))
	await _swing()
	_check(boss.current_health == 24 and not boss.is_weak_point_open(),
		"the preview marker is armored during windup")
	await _frames(5)
	boss._enter(Eclipse.Phase.RECOVER, 2.4)
	_place(player, Vector2(848, 500))
	await _swing()
	_check(boss.current_health == 24 and not boss.is_crown_open(),
		"striking the crown does no damage while the root is exposed")
	await _frames(5)
	_place(player, Vector2(655, 864))
	await _swing()
	_check(boss.current_health == 21 and not boss.is_weak_point_open(),
		"the selected root takes a boosted hit and seals")
	await _frames(5)
	_place(player, Vector2(655, 864))
	await _swing()
	_check(boss.current_health == 21, "a second slash cannot damage a spent weak point")
	var tested: Array[Eclipse.WeakPoint] = [
		Eclipse.WeakPoint.LEFT_FLANK, Eclipse.WeakPoint.RIGHT_FLANK, Eclipse.WeakPoint.RIGHT_ROOT,
		Eclipse.WeakPoint.LEFT_TIP, Eclipse.WeakPoint.RIGHT_TIP,
	]
	for point: Eclipse.WeakPoint in tested:
		var before: int = boss.current_health
		var spot: Vector2 = boss.to_global(Eclipse.WEAK_POINT_POSITIONS[point])
		var side: float = signf(spot.x - boss.position.x)
		_place(player, spot + Vector2(side * 71.0, -9.0))
		var inward: StringName = &"move_left" if side > 0.0 else &"move_right"
		Input.action_press(inward)
		await _frames(1)
		Input.action_release(inward)
		boss._weak_point = point
		boss._weak_point_spent = false
		boss._enter(Eclipse.Phase.RECOVER, 2.0)
		await _frames(5)
		await _swing()
		var damage: int = player.get(&"_swing_damage") + Eclipse.WEAK_POINT_BONUS[point]
		_check(boss.current_health == before - damage, "%s is physically hittable" % boss.weak_point_name())
	arena.queue_free()


func _test_echo_combat() -> void:
	var arena: Node2D = _arena_for_combat()
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	await _frames(5)
	boss.stop_attacks()
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	var old_key: InputEventKey = InputEventKey.new()
	old_key.physical_keycode = KEY_J
	_check(InputMap.action_has_event(&"attack", click)
		and not InputMap.action_has_event(&"attack", old_key), "left mouse replaces J for attack")

	Input.action_press(&"dash")
	await _frames(2)
	Input.action_release(&"dash")
	player.call(&"take_contact_damage", 1)
	_check(not player.get(&"_echo_charged"), "body contact cannot charge Echo")
	player.call(&"take_damage", 3)
	_check(player.get(&"_echo_charged") and player.get(&"_health") == 6,
		"dashing through an attack charges Echo and avoids damage")
	await _frames(12)
	_place(player, Vector2(220, 900))
	await _swing()
	_check(player.get(&"_echo_charged"), "an ordinary slash saves the Echo charge")
	await _frames(44)
	boss._weak_point = Eclipse.WeakPoint.LEFT_ROOT
	boss._weak_point_spent = false
	boss._enter(Eclipse.Phase.RECOVER, 2.0)
	_place(player, Vector2(655, 864))
	Input.action_press(&"down")
	await _swing()
	Input.action_release(&"down")
	_check(boss.current_health == 20 and not player.get(&"_echo_charged"),
		"a deliberate Echo strike spends the charge for two bonus damage")
	_check(boss.is_weak_point_open() and boss._weak_point == Eclipse.WeakPoint.LEFT_FLANK,
		"Echo rupture moves the opening from the tentacle root to the flank")
	var forbidden: bool = false
	for index: int in range(20):
		forbidden = forbidden or boss._choose_attack() in [
			Eclipse.Attack.JAB, Eclipse.Attack.DOUBLE_JAB, Eclipse.Attack.FAULT, Eclipse.Attack.SWEEP,
		]
	_check(not forbidden, "straining the jab tentacle forces a magic response")
	boss._strained_limb = 1
	forbidden = false
	for index: int in range(20):
		forbidden = forbidden or boss._choose_attack() in [
			Eclipse.Attack.ORB, Eclipse.Attack.DELAYED_ORB, Eclipse.Attack.RIFT, Eclipse.Attack.SWEEP,
		]
	_check(not forbidden, "straining the magic tentacle forces a physical response")
	_place(player, Vector2(200, 901))
	await _frames(7)
	await _swing()
	await _frames(7)
	await _swing()
	_check(player.get(&"_combo_step") == 2 and player.get(&"_swing_damage") == 2,
		"the third consecutive strike is a heavier finisher")
	await _frames(50)
	await _swing()
	_check(player.get(&"_combo_step") == 0, "pausing resets the sword sequence")
	await _frames(46)
	click.position = Vector2(100, 850)
	click.global_position = click.position
	click.pressed = true
	get_viewport().push_input(click, true)
	await _frames(2)
	_check(player.get(&"_swing") > 0.0, "a mouse click through the viewport starts a strike")
	click.pressed = false
	get_viewport().push_input(click, true)
	arena.queue_free()


func _test_precise_tentacles() -> void:
	var arena: Node2D = _arena_for_combat()
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	await _frames(5)
	boss.stop_attacks()
	player.set_physics_process(false)
	boss._target = player
	boss._phase = Eclipse.Phase.SWEEP
	var strike: Rect2 = Rect2(-640, -250, 1280, 180)
	_place(player, boss.to_global(Vector2(-350, -225)))
	await _frames(2)
	boss._check_limb_paths(boss._pattern_paths(strike, 0.12), 42.0)
	_check(player.get(&"_health") == 6,
		"empty space inside the old sweep rectangle is safe")
	_place(player, boss.to_global(Vector2(-350, -150)))
	await _frames(2)
	boss._check_limb_paths(boss._pattern_paths(strike, 0.12), 42.0)
	_check(player.get(&"_health") == 3,
		"touching the visible sweep tentacle deals damage")
	player.set_physics_process(true)
	await _frames(65)
	player.set_physics_process(false)
	boss._phase = Eclipse.Phase.RIFT
	boss._landed_hit = false
	strike = Rect2(-350, -490, 64, 490)
	_place(player, boss.to_global(Vector2(-318, -3)))
	await _frames(2)
	boss._check_limb_paths(boss._pattern_paths(strike, 0.0), 24.0)
	_check(player.get(&"_health") == 3,
		"the unextended end of a descending rift tentacle is safe")
	arena.queue_free()


func _test_attack_direction() -> void:
	var arena: Node2D = _arena_for_combat()
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	boss.stop_attacks()
	await _frames(20)
	var attack: Area2D = player.get(&"_attack")
	var collider: CollisionShape2D = player.get(&"_attack_shape")
	var blade: ConvexPolygonShape2D = collider.shape as ConvexPolygonShape2D
	for side: float in [-1.0, -1.0, 1.0, -1.0, 1.0]:
		await _frames(27)
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = player.get_global_transform_with_canvas() * Vector2(side * 180.0, 0)
		click.pressed = true
		get_viewport().push_input(click, true)
		await _frames(2)
		click.pressed = false
		get_viewport().push_input(click, true)
		var aligned: bool = true
		for vertex: Vector2 in blade.points:
			var local_vertex: Vector2 = player.to_local(attack.to_global(vertex))
			aligned = aligned and local_vertex.x * side > 0.0
		_check(aligned and player.get(&"_swing_facing") == side,
			"repeated and alternating clicks keep the hitbox on the clicked side")
		Input.action_press(&"move_right" if side < 0.0 else &"move_left")
		await _frames(4)
		Input.action_release(&"move_right")
		Input.action_release(&"move_left")
		_check(player.get(&"_swing_facing") == side,
			"turning during a swing preserves its attack direction")

	await _frames(30)
	player.set(&"_swing_cooldown", 0.09)
	var buffered: InputEventMouseButton = InputEventMouseButton.new()
	buffered.button_index = MOUSE_BUTTON_LEFT
	buffered.position = player.get_global_transform_with_canvas() * Vector2(-100, 0)
	buffered.pressed = true
	get_viewport().push_input(buffered, true)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = player.get_global_transform_with_canvas() * Vector2(200, 0)
	get_viewport().push_input(motion, true)
	await _frames(8)
	buffered.pressed = false
	get_viewport().push_input(buffered, true)
	_check(player.get(&"_swing") > 0.0 and player.get(&"_swing_facing") == -1.0,
		"a buffered click preserves its direction when the mouse moves")

	for aim: Vector2 in [Vector2(0, -180), Vector2(130, -130), Vector2(-130, 120)]:
		await _frames(30)
		var aimed: InputEventMouseButton = InputEventMouseButton.new()
		aimed.button_index = MOUSE_BUTTON_LEFT
		aimed.position = player.get_global_transform_with_canvas() * aim
		aimed.pressed = true
		get_viewport().push_input(aimed, true)
		await _frames(2)
		aimed.pressed = false
		get_viewport().push_input(aimed, true)
		var tip: Vector2 = player.to_local(attack.to_global(Vector2(80, 0)))
		_check(player.get(&"_swing") > 0.0 and tip.normalized().dot(aim.normalized()) > 0.99,
			"the strike rotates to point at the clicked cursor position")
	arena.queue_free()


func _test_unpredictable_attacks() -> void:
	var arena: Node2D = _arena_for_combat()
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	boss.phase_changed.connect(func(phase: int) -> void: _phase = phase)
	await _frames(6)
	boss._random.seed = 83
	var openers: Array[Eclipse.Attack] = []
	for sample: int in range(30):
		var choice: Eclipse.Attack = boss._choose_attack()
		if not openers.has(choice):
			openers.append(choice)
	_check(openers.size() >= 4 and openers.has(Eclipse.Attack.FEINT),
		"challenge openings vary before Eclipse has taken damage")

	_place(player, Vector2(360, 900))
	await _frames(1)
	boss._begin_attack(Eclipse.Attack.FEINT)
	var false_aim: Vector2 = boss._direction
	_place(player, Vector2(1500, 900))
	await _wait_phase(Eclipse.Phase.JAB_WINDUP)
	_check(false_aim.dot(boss._direction) < 0.0 and player.get(&"_health") == 6,
		"the feint does no damage and can retarget across the arena")
	_check(boss._remaining >= Eclipse.LOCK_TIME, "the real jab has a full lock warning")

	_place(player, Vector2(1250, 900))
	boss._begin_attack(Eclipse.Attack.PINCER)
	var initial: Vector2 = boss._pincer_target
	_place(player, Vector2(1420, 900))
	await _frames(8)
	_check(boss._pincer_target.x > initial.x, "Pincer tracks during the first part of its tell")
	while boss._remaining > Eclipse.PINCER_LOCK_TIME:
		await _frames(1)
	var locked: Vector2 = boss._pincer_target
	_place(player, Vector2(1570, 900))
	await _wait_phase(Eclipse.Phase.PINCER)
	_check(boss._pincer_target == locked, "Pincer keeps its marked convergence point after locking")
	await _wait_phase(Eclipse.Phase.RECOVER)
	_check(player.get(&"_health") == 6 and boss.is_weak_point_open(),
		"clearing the Pincer paths avoids damage and opens the weak point")
	_place(player, Vector2(1375, 900))
	boss._begin_attack(Eclipse.Attack.PINCER)
	await _wait_phase(Eclipse.Phase.RECOVER)
	_check(player.get(&"_health") == 3, "standing at Pincer's convergence takes one hit")
	arena.queue_free()


func _test_cataclysm() -> void:
	var scene: PackedScene = load("res://combat/arena/cataclysm.tscn") as PackedScene
	var arena: Node2D = scene.instantiate() as Node2D
	arena.set(&"cinematic_intro", false)
	arena.set(&"player_scene", null)
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	boss.stop_attacks()
	_check(boss.cataclysm and boss.current_health == 48 and boss._attack_damage() == 6,
		"Cataclysm loads with double boss health and lethal primary attacks")
	_place(player, Vector2(175, 600) * 1.5)
	arena.set(&"_collapse_timer", 0.0)
	await _frames(2)
	var floor_index: int = arena.get(&"_marked_floor")
	var island_index: int = arena.get(&"_marked_island")
	var floor_before: Array = arena.get(&"_floor_bodies")
	var islands_before: Array = arena.get(&"_island_bodies")
	_check(floor_index >= 0 and island_index >= 0
		and is_instance_valid(floor_before[floor_index]) and is_instance_valid(islands_before[island_index]),
		"collapse warnings precede removal of floor and island colliders")
	for wave: int in range(6):
		arena.set(&"_collapse_timer", 0.0)
		await _frames(2)
		if wave < 5:
			arena.set(&"_collapse_timer", 0.0)
			await _frames(2)
	var lifts_after: Array = arena.get(&"_lifts")
	_check(lifts_after.count(null) == 2, "Cataclysm takes both lifts with their floor sections")
	var floor_after: Array = arena.get(&"_floor_bodies")
	var islands_after: Array = arena.get(&"_island_bodies")
	_check(floor_after.count(null) == 4 and islands_after.count(null) == 6,
		"Cataclysm destroys four floor sections and six islands")

	await _jump_right(38)
	_check(absf(player.position.y - 739.5) < 3.0, "the first remnant is reachable after every collapse")
	await _jump_right(31)
	_check(absf(player.position.y - 558.0) < 3.0, "the upper remnant is reachable")
	await _jump_right(28)
	_check(absf(player.position.y - 358.5) < 3.0, "the final route reaches the bridge above Eclipse")

	_place(player, Vector2(260, 630) * 1.5)
	await _frames(35)
	_check(player.get(&"_health") == 0, "a gap in the destroyed floor is lethal")
	arena.queue_free()


func _test_echo_choices() -> void:
	var arena: Node2D = _arena_for_combat()
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	await _frames(20)
	boss.stop_attacks()
	boss._weak_point = Eclipse.WeakPoint.LEFT_TIP
	boss._enter(Eclipse.Phase.RECOVER, 1.20)
	boss.take_echo_damage(3)
	_check(boss._weak_point == Eclipse.WeakPoint.LEFT_ROOT and boss.is_weak_point_open(),
		"a ruptured tip opens its root as the follow-up")
	boss.take_echo_damage(3)
	_check(not boss.is_weak_point_open(), "a rupture grants at most one follow-up")
	boss._weak_point = Eclipse.WeakPoint.LEFT_FLANK
	boss._weak_point_spent = false
	boss.take_damage(1)
	boss._begin_attack(Eclipse.Attack.SWEEP)
	_check(is_equal_approx(boss._duration, 1.09), "a flank hit lengthens the next windup")
	boss._begin_attack(Eclipse.Attack.SWEEP)
	_check(is_equal_approx(boss._duration, 0.77), "the following windup returns to normal duration")

	Input.action_press(&"dash")
	await _frames(2)
	Input.action_release(&"dash")
	player.call(&"take_damage", 3)
	await _frames(10)
	var altitude: float = player.position.y
	Input.action_press(&"up")
	Input.action_press(&"dash")
	await _frames(4)
	Input.action_release(&"dash")
	Input.action_release(&"up")
	_check(player.position.y < altitude - 40.0 and not player.get(&"_echo_charged"),
		"Echo lift spends the charge to rise even during dash cooldown")
	player.call(&"take_damage", 3)
	_check(player.get(&"_health") == 6 and not player.get(&"_echo_charged"),
		"Echo lift avoids damage without refunding its charge")
	await _frames(30)
	boss._begin_attack(Eclipse.Attack.DELAYED_ORB)
	boss._launch_orb()
	var orb: CinderOrb = boss.get_node_or_null("CinderOrb") as CinderOrb
	_place(player, orb.global_position - Vector2(85, 0))
	await _swing()
	_check(player.get(&"_echo_charged"), "a reflection at the start of a swing earns Echo")
	arena.queue_free()


func _test_chamber_interactables() -> void:
	var arena: Node2D = _arena_for_combat()
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	await _frames(5)
	boss._enter(Eclipse.Phase.REST, 30.0)
	var lifts: Array = arena.get(&"_lifts")
	var lift: ChamberLift = lifts[0]
	_place(player, lift.position - Vector2(0, 33))
	await _frames(15)
	_check(player.is_on_floor() and lift.can_board(player.global_position), "the lift can be boarded and operated")
	var start_y: float = lift.position.y
	var event: InputEventAction = InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	get_viewport().push_input(event, true)
	await _frames(102)
	_check(lift.position.y < start_y - 245.0 and lift.can_board(player.global_position) and player.is_on_floor(),
		"the stone lift carries the player to its upper stop")

	_place(player, Vector2(960, 356))
	get_viewport().push_input(event, true)
	_check(boss.has_bell_opening(), "the bell on the crown bridge arms a longer opening")
	boss._weak_point = Eclipse.WeakPoint.CROWN
	boss._expose_weak_point(Eclipse.Phase.RECOVER, 1.2)
	_check(boss._duration > 2.0 and not boss.has_bell_opening(),
		"the bell extends one recovery and spends its effect")
	get_viewport().push_input(event, true)
	_check(not boss.has_bell_opening(), "the bell can ring only once per fight")
	arena.queue_free()


func _test_opening_cinematic() -> void:
	var scene: PackedScene = load("res://combat/arena/cataclysm.tscn") as PackedScene
	var arena: Node2D = scene.instantiate() as Node2D
	arena.set(&"player_scene", null)
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	await _frames(180)
	_check(arena.has_node("StartFlashback") and not boss._started and not player.get(&"_controls_enabled"),
		"three seconds in, the cinematic still holds the player and the boss")
	_check(is_equal_approx(arena.get(&"_collapse_timer"), 4.0),
		"Cataclysm cannot destroy terrain during the flashback")
	await _frames(66)
	_check(not arena.has_node("StartFlashback") and boss._started and player.get(&"_controls_enabled"),
		"after four seconds, the flashback releases control and starts the boss")
	arena.queue_free()


func _test_ori_integration() -> void:
	var arena: Node2D = ARENA.instantiate() as Node2D
	arena.set(&"cinematic_intro", false)
	add_child(arena)
	var boss: Eclipse = get_tree().get_first_node_in_group(&"boss") as Eclipse
	var ori: ArenaOri = get_tree().get_first_node_in_group(&"player") as ArenaOri
	_check(ori != null and ori.get_node_or_null("Visual/Sprite") is AnimatedSprite2D,
		"the live arena uses Ori and the painted player scene from main")
	if ori == null:
		arena.queue_free()
		return
	await _frames(25)
	boss.stop_attacks()
	Input.action_press(&"jump")
	await _move_right(34)
	Input.action_release(&"jump")
	await _frames(38)
	_check(ori.is_on_floor() and absf(ori.position.y - 747.0) < 4.0,
		"Ori can climb onto the arena's first island")

	_place(ori, Vector2(645, 929))
	await _frames(5)
	boss._weak_point = Eclipse.WeakPoint.LEFT_ROOT
	boss._enter(Eclipse.Phase.RECOVER, 2.0)
	await _swing()
	_check(boss.current_health == 22,
		"Ori's animated slash deals damage through the shared weak-point hitbox")
	await _frames(40)
	_place(ori, Vector2(645, 929))
	await _frames(5)
	boss._begin_attack(Eclipse.Attack.DELAYED_ORB)
	boss._launch_orb()
	var orb: CinderOrb = boss.get_node_or_null("CinderOrb") as CinderOrb
	orb.global_position = Vector2(732, 869)
	boss.phase_changed.connect(func(phase: int) -> void: _phase = phase)
	await _swing()
	# HitStop runs on wall-clock time, so its length in headless frames varies; wait for the
	# stagger instead of a fixed frame count.
	await _wait_phase(Eclipse.Phase.STAGGERED)
	_check(boss.current_health == 19 and boss.is_weak_point_open(),
		"Ori's animated slash reflects the orb and staggers Eclipse")
	arena.queue_free()


func _arena_for_combat() -> Node2D:
	var arena: Node2D = ARENA.instantiate() as Node2D
	arena.set(&"cinematic_intro", false)
	arena.set(&"player_scene", null)
	return arena


func _reflect_orb(orb: CinderOrb, player: CharacterBody2D) -> void:
	for frame: int in range(140):
		if not is_instance_valid(orb):
			return
		var offset: Vector2 = orb.global_position - player.global_position
		if offset.x >= -77.0 and offset.x <= -18.0 and absf(offset.y) < 36.0:
			await _swing()
			return
		await _frames(1)


func _standard_arena() -> Node2D:
	var arena: Node2D = _arena_for_combat()
	arena.set(&"challenge_mode", false)
	arena.set(&"boss_health", 12)
	return arena


func _place(player: CharacterBody2D, point: Vector2) -> void:
	player.position = point
	player.velocity = Vector2.ZERO


func _jump_after(frame_count: int) -> void:
	await _frames(frame_count)
	Input.action_press(&"jump")
	await _frames(1)
	Input.action_release(&"jump")


func _jump_right(travel_frames: int) -> void:
	Input.action_press(&"jump")
	await _move_right(1)
	Input.action_release(&"jump")
	await _move_right(travel_frames - 1)
	await _frames(38)


func _move_right(frame_count: int) -> void:
	Input.action_press(&"move_right")
	await _frames(frame_count)
	Input.action_release(&"move_right")


func _swing() -> void:
	Input.action_press(&"attack")
	await _frames(1)
	Input.action_release(&"attack")
	await _frames(16)


func _wait_phase(phase: int) -> void:
	for frame: int in range(500):
		if _phase == phase:
			return
		await _frames(1)
	_check(false, "phase %s arrived in time (current %s)" % [phase, _phase])


func _frames(count: int) -> void:
	for frame: int in range(count):
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS  ", description)
	else:
		_failures += 1
		push_error("FAIL  " + description)
