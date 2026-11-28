class_name StairSporeMushroom
extends Node2D

const CAP: Texture2D = preload("res://assets/Flash_a_Back_Modular_Assets/details/mushrooms/glowing_mushroom_45.png")
const MUZZLE: Vector2 = Vector2(0.0, -34.0)

var player: Player
var facing: float = 1.0
var reach: float = 250.0
var perch: bool = false
var paired: bool = false
var _cooldown: float = 0.0
var _bloom: StairSporeBloom
var _echo: StairSporeBloom


func _physics_process(delta: float) -> void:
	queue_redraw()
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown > 0.0 or is_instance_valid(_bloom) or player.is_dead():
		return
	var offset: Vector2 = player.global_position - global_position
	var distance: float = offset.x * facing
	if distance < 12.0 or distance > reach + 28.0:
		return
	if perch:
		if offset.y < -48.0 or offset.y > 94.0:
			return
	elif not player.is_on_floor() or absf(offset.y) > 12.0:
		return

	var strike: float = clampf(distance, 18.0, reach)
	var height: float = clampf(offset.y - 18.0, -45.0, 76.0) if perch else -6.0
	_bloom = _spawn_bloom(Vector2(facing * strike, height), 0.0)
	if paired:
		var follow_up: float = strike - 80.0 if strike >= 98.0 else strike + 80.0
		_echo = _spawn_bloom(Vector2(facing * follow_up, height), 0.32)
	_cooldown = 2.35


func _spawn_bloom(target: Vector2, extra_warning: float) -> StairSporeBloom:
	var bloom: StairSporeBloom = StairSporeBloom.new()
	bloom.origin = position + MUZZLE
	bloom.position = position + target
	bloom.extra_warning = extra_warning
	CaveRoomEffects.keep_lit(bloom)
	get_parent().add_child(bloom)
	return bloom


func stop() -> void:
	set_physics_process(false)
	if is_instance_valid(_bloom):
		_bloom.queue_free()
	if is_instance_valid(_echo):
		_echo.queue_free()
	queue_redraw()


func _draw() -> void:
	var charge: float = 0.0
	if is_physics_processing() and is_instance_valid(_bloom):
		charge = _bloom.windup_progress()
	var color: Color = Color("#bd98f0").lerp(Color("#ffd1a7"), charge)
	draw_circle(MUZZLE, 29.0 + 8.0 * charge, Color(color, 0.10 + 0.12 * charge), true, -1.0, true)
	draw_circle(MUZZLE, 18.0 + 6.0 * charge, Color(color, 0.11), true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2.ZERO, Vector2(side * 17.0, -3.0), Color("#9c78b6"), 1.5, true)
	var size: Vector2 = Vector2(53.0 + 9.0 * charge, 48.0 + 8.0 * charge)
	draw_texture_rect(CAP, Rect2(Vector2(-size.x / 2.0, -size.y + 2.0), size), false, color)
	for spot: Vector2 in [Vector2(-12.0, -34.0), Vector2(0.0, -40.0), Vector2(10.0, -32.0)]:
		draw_circle(spot + Vector2(0.0, -6.0 * charge), 1.5 + charge, Color("#fff2cf"), true, -1.0, true)
