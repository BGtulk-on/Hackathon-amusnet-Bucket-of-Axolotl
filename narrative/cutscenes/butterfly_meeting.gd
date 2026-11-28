extends Node2D
## Cutscene: the hero walks into a dark cave and meets Vesper, the glowing butterfly.
## They talk (data/dialogue/butterfly_meeting.tres), then Vesper flies off to lead the
## way and the hero follows. Runs alone with F6. Esc skips the walk-in and the talk.
## Emits finished at the end, and calls GameFlow.advance() when that autoload exists.

signal finished

const HERO_START: Vector2 = Vector2(-90, 480)
const HERO_STOP: Vector2 = Vector2(470, 480)
const VESPER_START: Vector2 = Vector2(1380, 140)
const VESPER_HOVER: Vector2 = Vector2(650, 350)
const _CAVE_LIGHT: Color = Color(0.5, 0.52, 0.62)
const _CAVE_DIM: Color = Color(0.28, 0.27, 0.36)
const _FLOOR_ROW: int = 6
const _TOP_TILE: Vector2i = Vector2i(1, 0)
const _FILL_TILE: Vector2i = Vector2i(4, 0)

@export var dialogue: DialogueData = preload("res://data/dialogue/butterfly_meeting.tres")
@export var hero_walk_seconds: float = 2.4

var _done: bool = false
var _time: float = 0.0
var _hovering: bool = false
var _hover_base: Vector2 = VESPER_HOVER
var _light_energy: float = 0.9

@onready var _floor: TileMapLayer = $Floor
@onready var _cave_light: CanvasModulate = $CaveLight
@onready var _hero: Node2D = $Hero
@onready var _hero_sprite: AnimatedSprite2D = $Hero/Sprite
@onready var _vesper: Node2D = $Vesper
@onready var _vesper_sprite: AnimatedSprite2D = $Vesper/Sprite
@onready var _vesper_light: PointLight2D = $Vesper/Light
@onready var _vesper_glow: Sprite2D = $Vesper/Glow
@onready var _dialogue_box: DialogueBox = $DialogueBox
@onready var _fade: ColorRect = $Overlay/Fade
@onready var _bar_top: ColorRect = $Overlay/BarTop
@onready var _bar_bottom: ColorRect = $Overlay/BarBottom


func _ready() -> void:
	_build_floor()
	_dialogue_box.line_started.connect(_on_line_started)
	_hero.position = HERO_START
	_vesper.position = VESPER_START
	_vesper.modulate.a = 0.0
	_cave_light.color = _CAVE_LIGHT
	_fade.color.a = 1.0
	_play.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	if _hovering:
		_vesper.position = _hover_base + Vector2(sin(_time * 1.6) * 10.0, sin(_time * 2.7) * 7.0)
		_face_vesper()
	_vesper_light.energy = _light_energy * (0.9 + 0.1 * sin(_time * 3.0))


func _unhandled_input(event: InputEvent) -> void:
	if not _done and event.is_action_pressed(&"ui_cancel") and not _dialogue_box.is_playing():
		get_viewport().set_input_as_handled()
		_finish()


## True once the scene has ended (finished or skipped).
func is_done() -> bool:
	return _done


func _play() -> void:
	var opening: Tween = create_tween().set_parallel()
	opening.tween_property(_fade, ^"color:a", 0.0, 1.2)
	opening.tween_property(_bar_top, ^"position:y", 0.0, 1.0).from(-50.0)
	opening.tween_property(_bar_bottom, ^"position:y", 670.0, 1.0).from(720.0)
	# The hero walks in and stops.
	_hero_sprite.play(&"run")
	var walk: Tween = create_tween()
	walk.tween_property(_hero, ^"position", HERO_STOP, hero_walk_seconds)
	await walk.finished
	if _done:
		return
	_hero_sprite.play(&"idle")
	await _wait(0.7)
	if _done:
		return
	# A light appears and Vesper flies in, circles the hero and settles in front of him.
	create_tween().tween_property(_vesper, ^"modulate:a", 1.0, 0.8)
	await _fly([VESPER_START, Vector2(1020, 200), Vector2(640, 260), Vector2(420, 320),
		Vector2(380, 390), Vector2(470, 420), Vector2(570, 370), VESPER_HOVER], 3.6)
	if _done:
		return
	_hover_base = VESPER_HOVER
	_hovering = true
	await _wait(0.5)
	if _done:
		return
	await _dialogue_box.play(dialogue)
	if _done:
		return
	# Vesper leads the way out; the hero runs after her.
	_hovering = false
	_hero_sprite.flip_h = false
	var exit_fly: Signal = _fly([_vesper.position, Vector2(820, 300), Vector2(1080, 230), Vector2(1400, 170)], 2.2)
	await _wait(0.5)
	if _done:
		return
	_hero_sprite.play(&"run")
	create_tween().tween_property(_hero, ^"position:x", 1000.0, 2.0)
	await _wait(1.0)
	_finish()
	await exit_fly


## Flies Vesper smoothly through the points; returns when she arrives.
func _fly(points: Array[Vector2], seconds: float) -> Signal:
	var curve: Curve2D = Curve2D.new()
	for i: int in points.size():
		var before: Vector2 = points[maxi(i - 1, 0)]
		var after: Vector2 = points[mini(i + 1, points.size() - 1)]
		var handle: Vector2 = (after - before) * 0.25
		curve.add_point(points[i], -handle, handle)
	var length: float = curve.get_baked_length()
	var tween: Tween = create_tween()
	tween.tween_method(func(t: float) -> void:
		var previous: Vector2 = _vesper.position
		_vesper.position = curve.sample_baked(t * length, true)
		var moved: Vector2 = _vesper.position - previous
		_vesper_sprite.rotation = lerpf(_vesper_sprite.rotation, clampf(moved.x * 0.03, -0.4, 0.4), 0.2)
		_face_vesper(),
		0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tween.finished


func _face_vesper() -> void:
	if not _done:
		_hero_sprite.flip_h = _vesper.position.x < _hero.position.x


func _on_line_started(_index: int, line: DialogueLine) -> void:
	match line.cue:
		&"startle":
			var hop: Tween = create_tween().set_parallel()
			hop.tween_property(_hero, ^"position:x", _hero.position.x - 26.0, 0.25)
			var up: Tween = create_tween()
			up.tween_property(_hero, ^"position:y", HERO_STOP.y - 18.0, 0.12).set_ease(Tween.EASE_OUT)
			up.tween_property(_hero, ^"position:y", HERO_STOP.y, 0.14).set_ease(Tween.EASE_IN)
		&"glow":
			var glow: Tween = create_tween().set_parallel()
			glow.tween_property(self, ^"_light_energy", 1.8, 0.4)
			glow.tween_property(_vesper_glow, ^"scale", Vector2.ONE * 1.9, 0.4)
			glow.chain().tween_property(self, ^"_light_energy", 1.0, 0.8)
			glow.tween_property(_vesper_glow, ^"scale", Vector2.ONE * 1.3, 0.8)
		&"dim":
			var dim: Tween = create_tween()
			dim.tween_property(_cave_light, ^"color", _CAVE_DIM, 0.6)
			dim.tween_interval(1.4)
			dim.tween_property(_cave_light, ^"color", _CAVE_LIGHT, 1.0)
		&"lead":
			create_tween().tween_property(self, ^"_hover_base", VESPER_HOVER + Vector2(90.0, -30.0), 1.2) \
				.set_trans(Tween.TRANS_SINE)
		&"follow":
			_hero_sprite.play(&"run")
			var step: Tween = create_tween()
			step.tween_property(_hero, ^"position:x", _hero.position.x + 50.0, 0.45)
			step.tween_callback(_hero_sprite.play.bind(&"idle"))


func _finish() -> void:
	if _done:
		return
	_done = true
	var closing: Tween = create_tween()
	closing.tween_property(_fade, ^"color:a", 1.0, 0.8)
	await closing.finished
	finished.emit()
	var flow: Node = get_node_or_null(^"/root/GameFlow")
	if flow != null and flow.has_method(&"advance"):
		flow.call(&"advance")


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _build_floor() -> void:
	for x: int in range(-1, 17):
		_floor.set_cell(Vector2i(x, _FLOOR_ROW), 0, _TOP_TILE)
		for y: int in range(_FLOOR_ROW + 1, _FLOOR_ROW + 4):
			_floor.set_cell(Vector2i(x, y), 0, _FILL_TILE)
