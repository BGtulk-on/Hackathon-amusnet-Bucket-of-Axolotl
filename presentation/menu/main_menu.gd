class_name MainMenu
extends Control

signal new_game_requested
signal settings_requested

@export var settings_panel_scene: PackedScene

@onready var _new_game_button: Button = %NewGameButton
@onready var _settings_button: Button = %SettingsButton
@onready var _exit_button: Button = %ExitButton
@onready var _settings_container: Control = %SettingsContainer
@onready var _flash_label: Label = %FlashLabel
@onready var _back_label: Label = %BackLabel
@onready var _flash_glow: TextureRect = %FlashGlow
@onready var _back_glow: TextureRect = %BackGlow

const _TITLE_IDLE_COLOR: Color = Color(0.04, 0.04, 0.05, 1.0)
const _TITLE_HOVER_COLOR: Color = Color(1.0, 1.0, 1.0, 1.0)

var _settings_instance: Control = null


func _ready() -> void:
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)
	_exit_button.pressed.connect(_on_exit_pressed)

	for button: Button in [_new_game_button, _settings_button, _exit_button]:
		button.mouse_entered.connect(_on_button_mouse_entered.bind(button))

	_setup_title_hover(_flash_label, _flash_glow)
	_setup_title_hover(_back_label, _back_glow)

	_new_game_button.grab_focus()


func _setup_title_hover(label: Label, glow: TextureRect) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	glow.modulate.a = 0.0
	label.mouse_entered.connect(_on_title_hover_changed.bind(label, glow, true))
	label.mouse_exited.connect(_on_title_hover_changed.bind(label, glow, false))


func _on_title_hover_changed(label: Label, glow: TextureRect, hovered: bool) -> void:
	var target_alpha: float = 1.0 if hovered else 0.0
	var target_color: Color = _TITLE_HOVER_COLOR if hovered else _TITLE_IDLE_COLOR
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(glow, "modulate:a", target_alpha, 0.18).set_trans(Tween.TRANS_SINE)
	tween.tween_property(label, "theme_override_colors/font_color", target_color, 0.18).set_trans(Tween.TRANS_SINE)


func _on_button_mouse_entered(button: Button) -> void:
	button.grab_focus()


func _on_new_game_pressed() -> void:
	new_game_requested.emit()
	var game_flow: Node = get_node_or_null("/root/GameFlow")
	if game_flow != null and game_flow.has_method("start_new_run"):
		game_flow.call("start_new_run")
	else:
		print("[MainMenu] New Game pressed (standalone mode — GameFlow autoload not found).")


func _on_settings_pressed() -> void:
	settings_requested.emit()
	if settings_panel_scene == null:
		print("[MainMenu] Settings pressed (no settings_panel_scene assigned yet).")
		return

	if _settings_instance == null:
		var instance: Node = settings_panel_scene.instantiate()
		if instance is Control:
			_settings_instance = instance as Control
			if _settings_instance.has_signal("closed"):
				_settings_instance.connect("closed", _on_settings_closed)
			_settings_container.add_child(_settings_instance)
	else:
		_settings_instance.visible = not _settings_instance.visible


func _on_settings_closed() -> void:
	_settings_button.grab_focus()


func _on_exit_pressed() -> void:
	get_tree().quit()
