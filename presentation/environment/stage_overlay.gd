extends CanvasLayer

@onready var _arrival_flash: ColorRect = %ArrivalFlash
@onready var _pause_screen: ColorRect = %PauseScreen
@onready var _resume_button: Button = %Resume
@onready var _exit_button: Button = %Exit

var _paused_here: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not InputMap.has_action(&"pause"):
		InputMap.add_action(&"pause")
		var escape: InputEventKey = InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		InputMap.action_add_event(&"pause", escape)
	_resume_button.pressed.connect(_resume)
	_exit_button.pressed.connect(_exit_game)
	_style_like_blessing_cards()
	var flash: Tween = create_tween().set_ignore_time_scale(true)
	flash.tween_interval(0.04)
	flash.tween_property(_arrival_flash, "color:a", 0.0, 0.46).set_trans(Tween.TRANS_SINE)
	flash.tween_callback(_arrival_flash.hide)


## The pause screen wears the blessing cards' plain old style (BlessingMenu): a grey
## square frame with an inner rule, capitals, a small diamond ornament.
func _style_like_blessing_cards() -> void:
	var content: VBoxContainer = _pause_screen.get_node(^"Center/Frame/Inset/Content")
	_pause_screen.color = Color(0.05, 0.05, 0.055, 0.78)
	var frame: PanelContainer = _pause_screen.get_node(^"Center/Frame")
	var card: StyleBoxFlat = StyleBoxFlat.new()
	card.bg_color = Color(0.2, 0.2, 0.21, 0.96)
	card.set_border_width_all(2)
	card.border_color = Color(0.62, 0.62, 0.62)
	frame.add_theme_stylebox_override(&"panel", card)
	# The inner rule of the double-line frame, a few pixels inside the border.
	frame.draw.connect(func() -> void:
		frame.draw_rect(Rect2(Vector2(7, 7), frame.size - Vector2(14, 14)),
			Color(0.62, 0.62, 0.62, 0.5), false, 1.0)
	)

	var title: Label = content.get_node(^"Title")
	title.text = "PAUSED"
	title.add_theme_font_size_override(&"font_size", 40)
	title.add_theme_color_override(&"font_color", Color(0.93, 0.93, 0.93))
	var rule: TextureRect = content.get_node(^"Rule")
	rule.hide()
	var ornament: Label = Label.new()
	ornament.text = "—   ◆   —"
	ornament.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ornament.add_theme_font_override(&"font", title.get_theme_font(&"font"))
	ornament.add_theme_font_size_override(&"font_size", 16)
	ornament.add_theme_color_override(&"font_color", Color(0.62, 0.62, 0.62, 0.8))
	content.add_child(ornament)
	content.move_child(ornament, rule.get_index())

	_style_button(_resume_button, "RESUME  ·  ESC")
	_style_button(_exit_button, "EXIT")


func _style_button(button: Button, label: String) -> void:
	button.text = label
	button.add_theme_font_size_override(&"font_size", 20)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(0.16, 0.16, 0.17, 0.96) if state != &"focus" else Color(0, 0, 0, 0)
		box.draw_center = state != &"focus"
		box.set_border_width_all(2 if state in [&"hover", &"focus"] else 1)
		box.border_color = Color(0.93, 0.93, 0.93) if state in [&"hover", &"focus"] else Color(0.62, 0.62, 0.62)
		button.add_theme_stylebox_override(state, box)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		button.add_theme_color_override(color_name,
			Color(0.85, 0.85, 0.85) if color_name == &"font_color" else Color(0.97, 0.97, 0.97))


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


func _exit_game() -> void:
	get_tree().quit()
