class_name StairSporeMushroom
extends Node2D

const CAP: Texture2D = preload("res://assets/environments/modular/details/mushrooms/glowing_mushroom_45.png")
const MUZZLE: Vector2 = Vector2(0.0, -32.0)
const COOLDOWN: float = 2.35

var player: Player
var facing: float = 1.0
var reach: float = 250.0
var perch: bool = false

var _cooldown: float = 0.0
var _shot: StairSporeShot


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown > 0.0 or is_instance_valid(_shot) or player.is_dead():
		return
	var offset: Vector2 = player.global_position - global_position
	var distance: float = offset.x * facing
	if distance < 18.0 or distance > reach:
		return
	if perch:
		if offset.y < -48.0 or offset.y > 94.0:
			return
	elif not player.is_on_floor() or absf(offset.y) > 12.0:
		return

	var target_y: float = player.global_position.y - 18.0 if perch \
		else global_position.y - StairSporeShot.PELLET_RADIUS
	_shot = StairSporeShot.new()
	_shot.position = position + MUZZLE + Vector2(facing * 12.0, 0)
	_shot.aim_point = Vector2(player.global_position.x, target_y)
	if not perch:
		_shot.landing_mark = Vector2(player.global_position.x, global_position.y - 2.0)
	_shot.released.connect(queue_redraw)
	CaveRoomEffects.keep_lit(_shot)
	get_parent().add_child(_shot)
	_cooldown = COOLDOWN
	queue_redraw()


func stop() -> void:
	set_physics_process(false)
	if is_instance_valid(_shot):
		_shot.queue_free()
	queue_redraw()


func _draw() -> void:
	var aiming: bool = is_physics_processing() and is_instance_valid(_shot) and _shot.is_aiming()
	var tint: Color = Color("#f3c289") if aiming else Color("#b69ccb")
	draw_circle(MUZZLE, 20.0, Color(tint, 0.10 if aiming else 0.055), true, -1.0, true)
	draw_texture_rect(CAP, Rect2(-25, -45, 50, 46), false, tint)
	if aiming:
		draw_circle(MUZZLE + Vector2(facing * 12.0, 0), 2.2, Color("#eed1a7"), true, -1.0, true)
