class_name BlessingPowers
extends Node
## The blessings that act in the final fight (added by Arena._apply_consequences):
## - Stillness: every 10 s the boss's world slows for 3 s; the player's hits do 20% less.
## - God Mode (V, once): 10 s of double damage and two extra hearts, then the player
##   takes double damage for the rest of the fight.
## - Echo (V): the screen shakes and 1-5 stones fall on the boss for 20 each; costs a
##   heart per use.

const POWER_ACTION: StringName = &"blessing_power"
const STILL_EVERY: float = 10.0
const STILL_FOR: float = 3.0
const STILL_SPEED: float = 0.35
const GOD_FOR: float = 10.0
const STONE: Texture2D = preload("res://assets/environments/modular/details/rocks/rocks_09.png")

var _arena: Node2D
var _boss: Eclipse
var _player: Node2D
var _health: Health

var _still_clock: float = 0.0
var _still: bool = false
var _god_left: float = 0.0
var _god_used: bool = false
var _echo_busy: bool = false
var _tint: ColorRect
var _hint: Label


func setup(arena: Node2D, boss: Eclipse, player: Node2D) -> void:
	_arena = arena
	_boss = boss
	_player = player
	_health = player.get_node_or_null(^"Health") as Health


func _ready() -> void:
	name = &"BlessingPowers"
	Blessings.world_time_scale = 1.0
	if not InputMap.has_action(POWER_ACTION):
		InputMap.add_action(POWER_ACTION)
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = KEY_V
		InputMap.action_add_event(POWER_ACTION, key)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_tint = ColorRect.new()
	_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tint.color = Color(0.45, 0.35, 0.9, 0.0)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_tint)
	_hint = Label.new()
	_hint.position = Vector2(24, 676)
	_hint.add_theme_font_size_override(&"font_size", 16)
	_hint.add_theme_color_override(&"font_color", Color(0.9, 0.82, 1.0, 0.85))
	_hint.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
	_hint.add_theme_constant_override(&"outline_size", 4)
	layer.add_child(_hint)
	_update_hint()
	_update_damage()


func _exit_tree() -> void:
	Blessings.world_time_scale = 1.0


func _process(delta: float) -> void:
	if _fight_over():
		if _still:
			_set_still(false)
		return
	if Blessings.has(Blessings.Id.STILLNESS):
		_still_clock += delta
		if not _still and _still_clock >= STILL_EVERY:
			_still_clock = 0.0
			_set_still(true)
		elif _still and _still_clock >= STILL_FOR:
			_still_clock = 0.0
			_set_still(false)
	if _god_left > 0.0:
		_god_left -= delta
		if _god_left <= 0.0:
			_end_god_mode()
		_update_hint()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(POWER_ACTION) or _fight_over():
		return
	match Blessings.power():
		Blessings.Id.GOD_MODE:
			_start_god_mode()
		Blessings.Id.ECHO:
			_echo()
		_:
			return
	get_viewport().set_input_as_handled()


func _fight_over() -> bool:
	return bool(_arena.get(&"_finished")) or not is_instance_valid(_boss)


## The player's hit on the boss: the run's base hit, then the timed effects.
func _update_damage() -> void:
	var scale: float = Blessings.boss_hit()
	if _god_left > 0.0:
		scale *= 2.0
	if _still:
		scale *= 0.8
	_boss.direct_damage_scale = scale


func _set_still(on: bool) -> void:
	_still = on
	Blessings.world_time_scale = STILL_SPEED if on else 1.0
	create_tween().tween_property(_tint, "color:a", 0.14 if on else 0.0, 0.3)
	_update_damage()


func _start_god_mode() -> void:
	if _god_used or _health == null or _health.is_dead():
		return
	_god_used = true
	_god_left = GOD_FOR
	_health.max_health += 4
	_health.heal(4)
	_player.modulate = Color(1.35, 1.2, 0.75)
	Events.camera_shake_requested.emit(4.0, 0.25)
	_update_damage()
	_update_hint()


func _end_god_mode() -> void:
	_god_left = 0.0
	_health.max_health = maxi(2, _health.max_health - 4)
	if _health.current > 0:
		_health.current = clampi(_health.current, 1, _health.max_health)
		_health.changed.emit(_health.current, _health.max_health)
	_player.modulate = Color.WHITE
	_player.set(&"damage_taken_scale", 2)
	_update_damage()
	_update_hint()


func _echo() -> void:
	if _echo_busy or _health == null or _health.current <= 2:
		return
	_echo_busy = true
	_health.take_damage(2)
	Events.camera_shake_requested.emit(9.0, 0.8)
	var stones: int = randi_range(1, 5)
	for index: int in range(stones):
		_drop_stone(index * 0.28)
	await get_tree().create_timer(stones * 0.28 + 0.6).timeout
	_echo_busy = false


func _drop_stone(delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if _fight_over():
		return
	var target: Vector2 = _arena.to_local(_boss.crown_position()) + Vector2(randf_range(-60.0, 60.0), 0.0)
	var stone: Sprite2D = Sprite2D.new()
	stone.texture = STONE
	stone.scale = Vector2.ONE * randf_range(0.22, 0.34)
	stone.rotation = randf() * TAU
	stone.position = target - Vector2(randf_range(-30.0, 30.0), 620.0)
	stone.z_index = 20
	_arena.add_child(stone)
	var fall: Tween = stone.create_tween().set_parallel(true)
	fall.tween_property(stone, "position", target, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(stone, "rotation", stone.rotation + randf_range(-2.0, 2.0), 0.5)
	await fall.finished
	if is_instance_valid(_boss) and not _fight_over():
		_boss.deal_damage(Blessings.ECHO_STONE_DAMAGE)
		CombatBurst.spawn(_arena, _arena.to_global(target), Color("#cdb7ff"), 46.0, 0.4)
		Events.camera_shake_requested.emit(3.0, 0.12)
	stone.queue_free()


func _update_hint() -> void:
	match Blessings.power():
		Blessings.Id.GOD_MODE:
			if _god_left > 0.0:
				_hint.text = "God Mode · %d s" % ceili(_god_left)
			else:
				_hint.text = "God Mode spent" if _god_used else "V · God Mode"
		Blessings.Id.ECHO:
			_hint.text = "V · Echo (costs a heart)"
		_:
			_hint.text = ""
