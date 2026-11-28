class_name DialogueBox
extends CanvasLayer
## Shows a DialogueData one line at a time at the bottom of the screen, typing each
## line out. Jump, attack or ui_accept finishes the typing, then moves to the next
## line; ui_cancel skips the rest. Contract: await play(data: DialogueData).

## Emitted when a line starts, so a scene can animate along (line.cue).
signal line_started(index: int, line: DialogueLine)
signal finished

const _ADVANCE: Array[StringName] = [&"jump", &"attack", &"ui_accept"]

@export var characters_per_second: float = 45.0
@export var default_name_color: Color = Color("#f0d5ce")

var _data: DialogueData
var _index: int = -1
var _typing: bool = false
var _shown: float = 0.0
var _playing: bool = false

@onready var _panel: Control = %Panel
@onready var _name: Label = %Name
@onready var _text: Label = %Text
@onready var _more: Label = %More


func _ready() -> void:
	_panel.visible = false


func is_playing() -> bool:
	return _playing


## Plays every line, then hides. Returns when the conversation ends or is skipped.
func play(data: DialogueData) -> void:
	_data = data
	_index = -1
	_playing = true
	_panel.visible = true
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, ^"modulate:a", 1.0, 0.25)
	_next()
	await finished


func _process(delta: float) -> void:
	if not _playing:
		return
	if _typing:
		_shown += characters_per_second * delta
		_text.visible_characters = int(_shown)
		if _text.visible_characters >= _text.get_total_character_count():
			_finish_typing()
	else:
		_more.modulate.a = 0.4 + 0.6 * absf(sin(Time.get_ticks_msec() / 300.0))


func _unhandled_input(event: InputEvent) -> void:
	if not _playing or event.is_echo():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_end()
		return
	for action: StringName in _ADVANCE:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			advance()
			return


## Finishes the current line if it is still typing, otherwise shows the next one.
func advance() -> void:
	if not _playing:
		return
	if _typing:
		_finish_typing()
	else:
		_next()


func _next() -> void:
	_index += 1
	if _index >= _data.lines.size():
		_end()
		return
	var line: DialogueLine = _data.lines[_index]
	_name.text = line.speaker
	_name.add_theme_color_override(&"font_color", _data.speaker_colors.get(line.speaker, default_name_color))
	_text.text = line.text
	_text.visible_characters = 0
	_shown = 0.0
	_typing = true
	_more.visible = false
	line_started.emit(_index, line)


func _finish_typing() -> void:
	_typing = false
	_text.visible_characters = -1
	_more.visible = true


func _end() -> void:
	if not _playing:
		return
	_playing = false
	_typing = false
	var fade: Tween = create_tween()
	fade.tween_property(_panel, ^"modulate:a", 0.0, 0.25)
	fade.tween_callback(func() -> void: _panel.visible = false)
	finished.emit()
