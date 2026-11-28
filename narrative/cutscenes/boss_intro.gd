extends Node2D
## Opening cutscene in Eclipse's hall. Opens as if it were live gameplay: the
## hero paces nervously, swings a feeble slash and attempts pathetic little jumps
## in panic before Eclipse's eye flares and a spear arm runs him through. Cutscene
## bars close in as he falls, then the butterfly flies in from the top-right
## corner to the hero's body and the white flashback spreads from her. Starts
## and ends in white. Runs alone with F6. Esc skips. Emits finished.

signal finished

const HERO_POS: Vector2 = Vector2(330, 560)
const HERO_CHEST_OFFSET: Vector2 = Vector2(15, -55)
const HERO_SPRITE_SCALE: Vector2 = Vector2(0.4, 0.4)
const HERO_MIN_X: float = 95.0
const HERO_MAX_X: float = 640.0
const HERO_SPEED: float = 280.0
const HERO_JUMP_VELOCITY: float = -620.0
const HERO_GRAVITY: float = 1650.0
const HERO_FALL_GRAVITY_MULT: float = 1.6
# Shoulder stub of boss_body_no_left_arm*.png in Boss local space (2.3x scale vs 1.85x in arena).
const LEFT_SHOULDER: Vector2 = Vector2(-68.0, -221.0)
const WHIP_FRAMES: SpriteFrames = preload("res://combat/boss/whip_arm_frames.tres")
const WHIP_PAINTED_FRACTION: float = 0.86
const WHIP_MIN_WIDTH: float = 180.0
const WHIP_MAX_WIDTH: float = 300.0
## The butterfly enters past the top-right corner and settles over the hero's
## fallen body.
const VESPER_ENTER: Vector2 = Vector2(1340, 10)
const VESPER_BEND: Vector2 = Vector2(820, 120)
const VESPER_BODY_OFFSET: Vector2 = Vector2(0, -30)
const _FLOOR_ROW: int = 7
const _TOP_TILE: Vector2i = Vector2i(1, 0)
const _FILL_TILE: Vector2i = Vector2i(4, 0)

static var _whip_textures: Array[Texture2D] = []

## Opened when the intro ends and nothing is listening to `finished` (e.g. when the
## main menu starts the game directly).
@export_file("*.tscn") var next_scene_path: String = "res://narrative/cutscenes/butterfly_meeting.tscn"

var _done: bool = false
var _time: float = 0.0
var _shake: float = 0.0
var _acting: bool = true
var _hero_move_dir: float = 0.0
var _hero_vel: Vector2 = Vector2.ZERO
var _on_floor: bool = true
var _attack_timer: float = 0.0
var _strike_target: Vector2 = HERO_POS + HERO_CHEST_OFFSET
var _vesper_target: Vector2 = HERO_POS + VESPER_BODY_OFFSET
var _arm_progress: float = 0.0
var _arm_frame: int = 5
var _shoulder_cap: JointCap
var _flash: WhiteFlash
var _squash_tween: Tween

@onready var _stage: Node2D = $Stage
@onready var _floor: TileMapLayer = $Stage/Floor
@onready var _boss: Node2D = $Stage/Boss
@onready var _boss_body: AnimatedSprite2D = $Stage/Boss/Body
@onready var _whip_arm: Line2D = $Stage/Boss/WhipArm
@onready var _eye_glow: Sprite2D = $Stage/Boss/EyeGlow
@onready var _eye_light: PointLight2D = $Stage/Boss/EyeLight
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
	_load_whip_textures()
	_build_shoulder_cap()
	_hero.position = HERO_POS
	_hero_sprite.play(&"idle")
	_bind.visible = false
	_set_arm_progress(0.0)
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
	if _acting and not _done:
		_update_hero_motion(delta)
	_boss.position.y = 560.0 + sin(_time * 1.3) * 3.0


func _unhandled_input(event: InputEvent) -> void:
	if not _done and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_flash.cover()
		_finish()


func is_done() -> bool:
	return _done


func _play() -> void:
	_play_stressed_gameplay()
	await _flash.flash_out(1.4)
	if _done:
		return
	await _wait(2.0)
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
	# The spear arm runs him through wherever he ran or hopped.
	_boss_body.play(&"body_no_left")
	_arm_frame = 5
	var strike: Tween = create_tween()
	strike.tween_method(_set_arm_progress, 0.0, 1.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await strike.finished
	_acting = false
	_hero_move_dir = 0.0
	_strike_target = _hero_chest()
	_shake = 14.0
	_burst.position = _strike_target
	_burst.restart()
	if is_instance_valid(_squash_tween):
		_squash_tween.kill()
	_hero_sprite.position = Vector2.ZERO
	_hero_sprite.scale = HERO_SPRITE_SCALE
	_hero_sprite.play(&"hurt")
	_hero_sprite.modulate = Color(2.0, 0.5, 0.5)
	var bars: Tween = create_tween().set_parallel()
	bars.tween_property(_bar_top, ^"position:y", 0.0, 0.6).from(-50.0)
	bars.tween_property(_bar_bottom, ^"position:y", 670.0, 0.6).from(720.0)
	await _wait(0.55)
	if _done:
		return
	# The arm pulls back; he falls.
	_arm_frame = 9
	var retract: Tween = create_tween()
	retract.tween_method(_set_arm_progress, 1.0, 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	retract.finished.connect(func() -> void: _boss_body.play(&"idle"))
	_hero_sprite.play(&"die")
	if _hero.position.y < HERO_POS.y:
		create_tween().tween_property(_hero, ^"position:y", HERO_POS.y, 0.16) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	create_tween().tween_property(_hero_sprite, ^"modulate", Color(0.45, 0.42, 0.5), 0.9)
	create_tween().tween_property(_eye_light, ^"energy", 0.8, 1.2)
	create_tween().tween_property(_eye_glow, ^"scale", Vector2.ONE * 1.2, 1.2)
	await _wait(1.2)
	if _done:
		return
	# The butterfly flies in from the top-right corner and stops at the hero's body.
	_vesper_target = _hero.position + VESPER_BODY_OFFSET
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


## Curved flight from the top-right corner to the hero's fallen body.
func _fly_in(t: float) -> void:
	var a: Vector2 = VESPER_ENTER.lerp(VESPER_BEND, t)
	var b: Vector2 = VESPER_BEND.lerp(_vesper_target, t)
	_vesper.position = a.lerp(b, t)


func _hero_chest() -> Vector2:
	return _hero.position + HERO_CHEST_OFFSET


## Choreographed "mini gameplay" where the hero acts stressed before being killed:
## nervous pacing, real jumps, a feeble slash and panicked retreat.
func _play_stressed_gameplay() -> void:
	await _wait(0.5)
	if not _acting or _done:
		return
	# Cautious step forward, then immediately backs off.
	_hero_move_dir = 0.65
	await _wait(0.22)
	_hero_move_dir = -0.85
	await _wait(0.30)
	_hero_move_dir = 0.0
	_hero_sprite.flip_h = false
	await _wait(0.08)
	if not _acting or _done:
		return
	# Nervous jump #1 in place.
	_trigger_jump(HERO_JUMP_VELOCITY * 0.96)
	await _wait(0.68)
	if not _acting or _done:
		return
	# Desperate little charge and feeble slash that doesn't come close to Eclipse.
	_hero_move_dir = 0.95
	await _wait(0.28)
	_hero_move_dir = 0.0
	_hero_sprite.flip_h = false
	_attack_timer = 0.28
	_hero_sprite.play(&"attack_side")
	await _wait(0.28)
	if not _acting or _done:
		return
	# Scrambles backward, then jumps back in stress.
	_hero_move_dir = -1.0
	await _wait(0.34)
	if not _acting or _done:
		return
	_hero_move_dir = -0.75
	_trigger_jump(HERO_JUMP_VELOCITY * 1.03)
	await _wait(0.72)
	if not _acting or _done:
		return
	# Eye is flaring: frantic escape jump while backing away.
	_hero_sprite.flip_h = false
	_hero_move_dir = -0.6
	_trigger_jump(HERO_JUMP_VELOCITY * 0.92)
	await _wait(0.62)
	if not _acting or _done:
		return
	_hero_move_dir = 0.0
	_hero_sprite.flip_h = false


func _trigger_jump(velocity_y: float) -> void:
	if not _acting or _done:
		return
	_on_floor = false
	_hero_vel.y = velocity_y
	_play_squash(Vector2(0.36, 0.45), 0.14)


func _update_hero_motion(delta: float) -> void:
	_hero_vel.x = _hero_move_dir * HERO_SPEED
	if _hero_move_dir != 0.0 and _attack_timer <= 0.0:
		_hero_sprite.flip_h = _hero_move_dir < 0.0
	if _attack_timer > 0.0:
		_attack_timer = maxf(0.0, _attack_timer - delta)
	if not _on_floor:
		var grav: float = HERO_GRAVITY * (HERO_FALL_GRAVITY_MULT if _hero_vel.y > 0.0 else 1.0)
		_hero_vel.y += grav * delta
	_hero.position.x = clampf(_hero.position.x + _hero_vel.x * delta, HERO_MIN_X, HERO_MAX_X)
	_hero.position.y += _hero_vel.y * delta
	if _hero.position.y >= HERO_POS.y:
		if not _on_floor:
			_on_floor = true
			_play_squash(Vector2(0.46, 0.35), 0.12)
		_hero.position.y = HERO_POS.y
		_hero_vel.y = 0.0
	if _attack_timer > 0.0:
		return
	var anim: StringName
	if not _on_floor:
		anim = &"jump" if _hero_vel.y < 0.0 else &"fall"
	elif absf(_hero_move_dir) > 0.05:
		anim = &"run"
	else:
		anim = &"idle"
	if _hero_sprite.animation != anim:
		_hero_sprite.play(anim)


func _play_squash(from_scale: Vector2, duration: float) -> void:
	if is_instance_valid(_squash_tween):
		_squash_tween.kill()
	_hero_sprite.scale = from_scale
	_squash_tween = create_tween()
	_squash_tween.tween_property(_hero_sprite, ^"scale", HERO_SPRITE_SCALE, duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


static func _load_whip_textures() -> void:
	if not _whip_textures.is_empty():
		return
	for index: int in range(WHIP_FRAMES.get_frame_count(&"spike")):
		var image: Image = WHIP_FRAMES.get_frame_texture(&"spike", index).get_image()
		image.decompress()
		image.rotate_90(CLOCKWISE)
		_whip_textures.append(ImageTexture.create_from_image(image))


func _build_shoulder_cap() -> void:
	_shoulder_cap = JointCap.new()
	_shoulder_cap.name = &"LeftShoulderCap"
	_shoulder_cap.material = _whip_arm.material
	_shoulder_cap.visible = false
	_boss.add_child(_shoulder_cap)
	_boss.move_child(_shoulder_cap, _whip_arm.get_index() + 1)


func _set_arm_progress(progress: float) -> void:
	_arm_progress = progress
	var active: bool = progress > 0.01
	_whip_arm.visible = active
	_shoulder_cap.visible = active
	if not active:
		return
	if _acting:
		_strike_target = _hero_chest()
	var target_local: Vector2 = _boss.to_local(_strike_target)
	var dir: Vector2 = LEFT_SHOULDER.direction_to(target_local)
	var full_dist: float = LEFT_SHOULDER.distance_to(target_local) + 28.0
	var tip: Vector2 = LEFT_SHOULDER + dir * (full_dist * progress)
	var length: float = LEFT_SHOULDER.distance_to(tip)
	var overshoot: float = length * (1.0 / WHIP_PAINTED_FRACTION - 1.0)
	_whip_arm.points = PackedVector2Array([LEFT_SHOULDER, tip + dir * overshoot])
	_whip_arm.width = clampf((length + overshoot) * 0.5, WHIP_MIN_WIDTH, WHIP_MAX_WIDTH)
	var frame: int = _arm_frame
	if _arm_frame == 5 and progress < 0.99:
		frame = clampi(int(roundf(lerpf(1.0, 5.0, progress))), 1, 5)
	_whip_arm.texture = _whip_textures[clampi(frame, 0, _whip_textures.size() - 1)]
	_shoulder_cap.position = LEFT_SHOULDER
	_shoulder_cap.radius = _whip_arm.width * 9.0 / 128.0 + 1.5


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
