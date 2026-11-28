extends CanvasLayer

@onready var _arrival_flash: ColorRect = %ArrivalFlash
@onready var _pause_screen: ColorRect = %PauseScreen
@onready var _resume_button: Button = %Resume

var _paused_here: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not InputMap.has_action(&"pause"):
		InputMap.add_action(&"pause")
		var escape: InputEventKey = InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		InputMap.action_add_event(&"pause", escape)
	_resume_button.pressed.connect(_resume)
	var flash: Tween = create_tween().set_ignore_time_scale(true)
	flash.tween_interval(0.04)
	flash.tween_property(_arrival_flash, "color:a", 0.0, 0.46).set_trans(Tween.TRANS_SINE)
	flash.tween_callback(_arrival_flash.hide)


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
		return
	if _paused_here:
		_resume()
	elif not get_tree().paused:
		_paused_here = true
		get_tree().paused = true
		_pause_screen.show()
		_resume_button.grab_focus()
	else:
		return
	get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if _paused_here:
		get_tree().paused = false


func _resume() -> void:
	_paused_here = false
	_pause_screen.hide()
	get_tree().paused = false
