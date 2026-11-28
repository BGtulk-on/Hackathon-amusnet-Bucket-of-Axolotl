class_name SettingsPanel
extends Control

signal closed

@onready var _sound_mushroom: MushroomSlider = %SoundMushroom
@onready var _brightness_mushroom: MushroomSlider = %BrightnessMushroom
@onready var _sound_percent: Label = %SoundPercent
@onready var _brightness_percent: Label = %BrightnessPercent
@onready var _close_button: Button = %CloseButton
@onready var _dim_overlay: ColorRect = %DimOverlay
@onready var _bright_overlay: ColorRect = %BrightOverlay

static var _saved_volume: float = 0.8
static var _saved_brightness: float = 0.5


func _ready() -> void:
	_sound_mushroom.value = _saved_volume
	_brightness_mushroom.value = _saved_brightness

	_sound_mushroom.value_changed.connect(_on_sound_changed)
	_brightness_mushroom.value_changed.connect(_on_brightness_changed)
	_close_button.pressed.connect(_on_close_pressed)

	_apply_sound(_saved_volume)
	_apply_brightness(_saved_brightness)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		_on_close_pressed()
		get_viewport().set_input_as_handled()


func _on_sound_changed(new_value: float) -> void:
	_saved_volume = new_value
	_apply_sound(new_value)


func _on_brightness_changed(new_value: float) -> void:
	_saved_brightness = new_value
	_apply_brightness(new_value)


func _apply_sound(volume_linear: float) -> void:
	_sound_percent.text = "%d%%" % int(roundf(volume_linear * 100.0))
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		if volume_linear <= 0.005:
			AudioServer.set_bus_mute(master_idx, true)
		else:
			AudioServer.set_bus_mute(master_idx, false)
			AudioServer.set_bus_volume_db(master_idx, linear_to_db(volume_linear))


func _apply_brightness(brightness: float) -> void:
	_brightness_percent.text = "%d%%" % int(roundf(brightness * 100.0))
	# 0.5 = neutral, < 0.5 darkens screen, > 0.5 brightens screen
	if brightness < 0.5:
		var dark_alpha: float = (0.5 - brightness) * 1.45
		_dim_overlay.color = Color(0.0, 0.0, 0.0, clampf(dark_alpha, 0.0, 0.78))
		_bright_overlay.color = Color(1.0, 1.0, 1.0, 0.0)
	else:
		var light_alpha: float = (brightness - 0.5) * 0.45
		_dim_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
		_bright_overlay.color = Color(1.0, 1.0, 1.0, clampf(light_alpha, 0.0, 0.25))


func _on_close_pressed() -> void:
	visible = false
	closed.emit()
