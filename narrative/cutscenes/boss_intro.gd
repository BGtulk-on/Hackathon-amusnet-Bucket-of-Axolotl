extends Node2D
## Opening cutscene in Eclipse's hall. The hero is held in place and cannot move;
## Eclipse's eye flares, a spear arm runs him through and he falls. The butterfly
## flies in from the top-right corner, stops in the centre and the white flashback
## spreads from her. Starts and ends in white. Runs alone with F6. Esc skips.
## Emits finished.

signal finished

const HERO_POS: Vector2 = Vector2(330, 560)
const HERO_CHEST: Vector2 = Vector2(345, 505)
# Shoulder stub of boss_body_no_left_arm*.png in Boss local space (2.3x scale vs 1.85x in arena).
const LEFT_SHOULDER: Vector2 = Vector2(-68.0, -221.0)
const WHIP_FRAMES: SpriteFrames = preload("res://combat/boss/whip_arm_frames.tres")
const WHIP_PAINTED_FRACTION: float = 0.86
const WHIP_MIN_WIDTH: float = 180.0
const WHIP_MAX_WIDTH: float = 300.0
## The butterfly enters past the top-right corner and settles in the exact centre
## of the screen.
const VESPER_ENTER: Vector2 = Vector2(1340, 10)
const VESPER_BEND: Vector2 = Vector2(980, 60)
const VESPER_CENTER: Vector2 = Vector2(640, 360)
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
var _bound: bool = true
var _arm_progress: float = 0.0
var _arm_frame: int = 5
var _shoulder_cap: JointCap
var _flash: WhiteFlash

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
	_boss_body.play(&"body_no_left")
	_arm_frame = 5
	var strike: Tween = create_tween()
	strike.tween_method(_set_arm_progress, 0.0, 1.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await strike.finished
	_shake = 14.0
	_burst.restart()
	_hero_sprite.play(&"hurt")
	_hero_sprite.modulate = Color(2.0, 0.5, 0.5)
	_bound = false
	_hero_sprite.position.x = 0.0
	create_tween().tween_property(_bind, ^"modulate:a", 0.0, 0.3)
	await _wait(0.55)
	if _done:
		return
	# The arm pulls back; he falls.
	_arm_frame = 9
	var retract: Tween = create_tween()
	retract.tween_method(_set_arm_progress, 1.0, 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	retract.finished.connect(func() -> void: _boss_body.play(&"idle"))
	_hero_sprite.play(&"die")
	create_tween().tween_property(_hero_sprite, ^"modulate", Color(0.45, 0.42, 0.5), 0.9)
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
	var target_local: Vector2 = _boss.to_local(HERO_CHEST)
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
