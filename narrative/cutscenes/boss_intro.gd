extends Node2D
## Opening cutscene in Eclipse's hall. The hero is held in place and cannot move;
## Eclipse's eye flares, a spear arm runs him through and he falls. The butterfly
## flies in from the top-right corner, stops in the centre and the white flashback
## spreads from her. Starts and ends in white. Runs alone with F6. Esc skips.
## Emits finished.

signal finished

const HERO_POS: Vector2 = Vector2(330, 560)
const HERO_CHEST: Vector2 = Vector2(345, 505)
const SHOULDER: Vector2 = Vector2(905, 330)
const ARM_SCALE: float = 1.6
## The butterfly enters past the top-right corner and settles in the exact centre
## of the screen.
const VESPER_ENTER: Vector2 = Vector2(1340, 10)
const VESPER_BEND: Vector2 = Vector2(980, 60)
const VESPER_CENTER: Vector2 = Vector2(640, 360)
const _FLOOR_ROW: int = 7
const _TOP_TILE: Vector2i = Vector2i(1, 0)
const _FILL_TILE: Vector2i = Vector2i(4, 0)

## Opened when the intro ends and nothing is listening to `finished` (e.g. when the
## main menu starts the game directly).
@export_file("*.tscn") var next_scene_path: String = "res://narrative/cutscenes/butterfly_meeting.tscn"

var _done: bool = false
var _time: float = 0.0
var _shake: float = 0.0
var _bound: bool = true
var _arm_length: float = 0.0
var _flash: WhiteFlash

@onready var _stage: Node2D = $Stage
@onready var _floor: TileMapLayer = $Stage/Floor
@onready var _boss: Node2D = $Stage/Boss
@onready var _eye_glow: Sprite2D = $Stage/Boss/EyeGlow
@onready var _eye_light: PointLight2D = $Stage/Boss/EyeLight
@onready var _arm: Node2D = $Stage/Arm
@onready var _shaft: TextureRect = $Stage/Arm/Shaft
@onready var _tip: Sprite2D = $Stage/Arm/Tip
@onready var _hero: Node2D = $Stage/Hero
@onready var _hero_sprite: AnimatedSprite2D = $Stage/Hero/Sprite
@onready var _bind: Sprite2D = $Stage/Hero/Bind
@onready var _burst: CPUParticles2D = $Stage/ImpactBurst
@onready var _vesper: Node2D = $Stage/Vesper
@onready var _vesper_light: PointLight2D = $Stage/Vesper/Light
@onready var _bar_top: ColorRect = $Overlay/BarTop
@onready var _bar_bottom: ColorRect = $Overlay/BarBottom


func _ready() -> void:
	_build_floor()
	_hero.position = HERO_POS
	_arm.position = SHOULDER
	_arm.rotation = (HERO_CHEST - SHOULDER).angle()
	_arm.scale = Vector2.ONE * ARM_SCALE
	_set_arm_length(0.0)
	_vesper.visible = false
	_vesper.scale = Vector2.ZERO
	_flash = WhiteFlash.new()
	add_child(_flash)
	_flash.cover()
	_play.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	_shake = maxf(0.0, _shake - delta * 30.0)
	_stage.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	if _bound:
		# Held in place: he strains but cannot move.
		_hero_sprite.position.x = sin(_time * 38.0) * 1.2
		_bind.modulate.a = 0.55 + 0.25 * sin(_time * 4.0)
	_boss.position.y = 560.0 + sin(_time * 1.3) * 3.0


func _unhandled_input(event: InputEvent) -> void:
	if not _done and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_flash.cover()
		_finish()


func is_done() -> bool:
	return _done


func _play() -> void:
	var bars: Tween = create_tween().set_parallel()
	bars.tween_property(_bar_top, ^"position:y", 0.0, 1.0).from(-50.0)
	bars.tween_property(_bar_bottom, ^"position:y", 670.0, 1.0).from(720.0)
	await _flash.flash_out(1.4)
	if _done:
		return
	await _wait(1.4)
	if _done:
		return
	# The eye flares.
	var flare: Tween = create_tween().set_parallel()
	flare.tween_property(_eye_glow, ^"scale", Vector2.ONE * 2.4, 0.6).set_trans(Tween.TRANS_EXPO)
	flare.tween_property(_eye_glow, ^"modulate:a", 1.0, 0.6)
	flare.tween_property(_eye_light, ^"energy", 2.2, 0.6)
	_shake = 3.0
	await flare.finished
	await _wait(0.35)
	if _done:
		return
	# The spear arm runs him through.
	var reach: float = SHOULDER.distance_to(HERO_CHEST) / ARM_SCALE + 18.0
	var strike: Tween = create_tween()
	strike.tween_method(_set_arm_length, 0.0, reach, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await strike.finished
	_shake = 14.0
	_burst.restart()
	_hero_sprite.modulate = Color(2.0, 0.5, 0.5)
	_bound = false
	_hero_sprite.position.x = 0.0
	create_tween().tween_property(_bind, ^"modulate:a", 0.0, 0.3)
	await _wait(0.55)
	if _done:
		return
	# The arm pulls back; he falls.
	var retract: Tween = create_tween()
	retract.tween_method(_set_arm_length, reach, 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	var fall: Tween = create_tween().set_parallel()
	fall.tween_property(_hero_sprite, ^"rotation", -1.45, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_hero_sprite, ^"position", Vector2(-6, -14), 0.7)
	fall.tween_property(_hero_sprite, ^"modulate", Color(0.45, 0.42, 0.5), 0.9)
	create_tween().tween_property(_eye_light, ^"energy", 0.8, 1.2)
	create_tween().tween_property(_eye_glow, ^"scale", Vector2.ONE * 1.2, 1.2)
	await _wait(1.2)
	if _done:
		return
	# The butterfly flies in from the top-right corner and stops in the centre.
	_vesper.position = VESPER_ENTER
	_vesper.scale = Vector2.ONE
	_vesper.visible = true
	create_tween().tween_property(_vesper_light, ^"energy", 1.4, 1.2)
	var arrive: Tween = create_tween()
	arrive.tween_method(_fly_in, 0.0, 1.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await arrive.finished
	await _wait(0.7)
	if _done:
		return
	await _flash.flash_in(_vesper.position, 1.3)
	_finish()


## Curved flight from the top-right corner to the centre of the screen.
func _fly_in(t: float) -> void:
	var a: Vector2 = VESPER_ENTER.lerp(VESPER_BEND, t)
	var b: Vector2 = VESPER_BEND.lerp(VESPER_CENTER, t)
	_vesper.position = a.lerp(b, t)


func _set_arm_length(length: float) -> void:
	_arm_length = length
	_arm.visible = length > 1.0
	_shaft.size.x = maxf(length - 40.0, 0.0)
	_tip.position.x = maxf(length - 40.0, 0.0) + 31.0


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
	if finished.get_connections().is_empty() and not next_scene_path.is_empty():
		get_tree().change_scene_to_file.call_deferred(next_scene_path)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _build_floor() -> void:
	for x: int in range(-1, 17):
		_floor.set_cell(Vector2i(x, _FLOOR_ROW), 0, _TOP_TILE)
		for y: int in range(_FLOOR_ROW + 1, _FLOOR_ROW + 3):
			_floor.set_cell(Vector2i(x, y), 0, _FILL_TILE)
