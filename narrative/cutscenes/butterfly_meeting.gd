extends Node2D
## Cutscene after the hero's death in Eclipse's hall: he wakes inside the white
## flashback in a quiet cave, with Vesper beside him. She tells him how Eclipse took
## the Mystic Caves' power and that she can send him back in time to get there first
## (data/dialogue/butterfly_meeting.tres). Ends in a new white flashback.
## Runs alone with F6. Esc skips. Emits finished, and calls GameFlow.advance() when
## that autoload exists.

signal finished

const HERO_POS: Vector2 = Vector2(470, 480)
const VESPER_HOVER: Vector2 = Vector2(650, 350)
## While they talk the camera closes in on the two of them.
const TALK_FOCUS: Vector2 = Vector2(565, 395)
const TALK_ZOOM: Vector2 = Vector2(1.6, 1.6)
const _CAVE_LIGHT: Color = Color(0.5, 0.52, 0.62)
const _CAVE_DIM: Color = Color(0.28, 0.27, 0.36)
const _FLOOR_ROW: int = 6
const _TOP_TILE: Vector2i = Vector2i(1, 0)
const _FILL_TILE: Vector2i = Vector2i(4, 0)

@export var dialogue: DialogueData = preload("res://data/dialogue/butterfly_meeting.tres")
## Opened when the scene ends and nothing is listening to `finished` (e.g. when the
## main menu starts the game directly).
@export_file("*.tscn") var next_scene_path: String = "res://levels/room_1/room_1.tscn"

var _done: bool = false
var _time: float = 0.0
var _hover_base: Vector2 = VESPER_HOVER
var _light_energy: float = 0.9
var _flash: WhiteFlash
## Same darkness as the levels: only a circle around each of the two stays visible.
var _vision: LimitedVision
## Midpoint between Anima and the butterfly; the circle of light follows it.
var _focus: Node2D

@onready var _camera: Camera2D = $Camera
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
	_hero.position = HERO_POS
	# He wakes where he fell: lying on his back.
	_hero_sprite.rotation = -1.45
	_hero_sprite.position = Vector2(-6, -14)
	_vesper.position = VESPER_HOVER
	_cave_light.color = _CAVE_LIGHT
	_fade.color.a = 0.0
	# One shared circle of light around both of them, centred between the two.
	_focus = Node2D.new()
	_focus.name = &"VisionFocus"
	_focus.add_to_group(&"cutscene_focus")
	add_child(_focus)
	_place_focus()
	_vision = LimitedVision.new()
	_vision.name = &"LimitedVision"
	_vision.focus_group = &"cutscene_focus"
	_vision.focus_offset = Vector2.ZERO
	_vision.radius = 250.0
	_vision.softness = 110.0
	_vision.start_hidden = true
	add_child(_vision)
	_flash = WhiteFlash.new()
	add_child(_flash)
	_flash.cover()
	_play.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	_vesper.position = _hover_base + Vector2(sin(_time * 1.6) * 10.0, sin(_time * 2.7) * 7.0)
	_vesper_sprite.rotation = sin(_time * 1.6) * 0.12
	_vesper_light.energy = _light_energy * (0.9 + 0.1 * sin(_time * 3.0))
	_place_focus()
	if not _done:
		_hero_sprite.flip_h = _vesper.position.x < _hero.position.x


func _unhandled_input(event: InputEvent) -> void:
	if not _done and event.is_action_pressed(&"ui_cancel") and not _dialogue_box.is_playing():
		get_viewport().set_input_as_handled()
		_flash.cover()
		_finish()


## True once the scene has ended (finished or skipped).
func is_done() -> bool:
	return _done


func _play() -> void:
	var bars: Tween = create_tween().set_parallel()
	bars.tween_property(_bar_top, ^"position:y", 0.0, 1.0).from(-50.0)
	bars.tween_property(_bar_bottom, ^"position:y", 670.0, 1.0).from(720.0)
	await _flash.flash_out(1.6)
	if _done:
		return
	await _wait(0.6)
	# He gets up.
	var rise: Tween = create_tween().set_parallel()
	rise.tween_property(_hero_sprite, ^"rotation", 0.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.tween_property(_hero_sprite, ^"position", Vector2.ZERO, 0.8)
	await rise.finished
	await _wait(0.6)
	if _done:
		return
	# Close in on the two of them as they start to talk.
	var zoom_in: Tween = create_tween().set_parallel()
	zoom_in.tween_property(_camera, ^"position", TALK_FOCUS, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	zoom_in.tween_property(_camera, ^"zoom", TALK_ZOOM, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_vision.fade_to(1.0, 1.4)
	await _dialogue_box.play(dialogue)
	if _done:
		return
	# The butterfly sends him back: the flashback spreads from her.
	var charge: Tween = create_tween().set_parallel()
	charge.tween_property(self, ^"_light_energy", 2.4, 0.8)
	charge.tween_property(_vesper_glow, ^"scale", Vector2.ONE * 2.6, 0.8)
	await charge.finished
	await _flash.flash_in(get_viewport().get_canvas_transform() * _vesper.global_position, 1.3)
	_finish()


func _on_line_started(_index: int, line: DialogueLine) -> void:
	match line.cue:
		&"startle":
			var up: Tween = create_tween()
			up.tween_property(_hero, ^"position:y", HERO_POS.y - 18.0, 0.12).set_ease(Tween.EASE_OUT)
			up.tween_property(_hero, ^"position:y", HERO_POS.y, 0.14).set_ease(Tween.EASE_IN)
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
			create_tween().tween_property(self, ^"_hover_base", VESPER_HOVER + Vector2(40.0, -30.0), 1.2) \
				.set_trans(Tween.TRANS_SINE)


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
	var flow: Node = get_node_or_null(^"/root/GameFlow")
	if flow != null and flow.has_method(&"advance"):
		flow.call(&"advance")
	elif finished.get_connections().is_empty() and not next_scene_path.is_empty():
		get_tree().change_scene_to_file.call_deferred(next_scene_path)


func _place_focus() -> void:
	if _focus != null:
		_focus.global_position = (_hero.global_position + Vector2(0.0, -55.0)).lerp(_vesper.global_position, 0.5)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _build_floor() -> void:
	for x: int in range(-1, 17):
		_floor.set_cell(Vector2i(x, _FLOOR_ROW), 0, _TOP_TILE)
		for y: int in range(_FLOOR_ROW + 1, _FLOOR_ROW + 4):
			_floor.set_cell(Vector2i(x, y), 0, _FILL_TILE)
