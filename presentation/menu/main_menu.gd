class_name MainMenu
extends Control

signal new_game_requested
signal settings_requested
signal intro_flashback_finished

@export var settings_panel_scene: PackedScene
@export_file("*.tscn") var next_scene_path: String = ""
@export var butterfly_flight_seconds: float = 6.5

@onready var _new_game_button: Button = %NewGameButton
@onready var _settings_button: Button = %SettingsButton
@onready var _exit_button: Button = %ExitButton
@onready var _settings_container: Control = %SettingsContainer
@onready var _flash_label: Label = %FlashLabel
@onready var _back_label: Label = %BackLabel
@onready var _flash_glow: TextureRect = %FlashGlow
@onready var _back_glow: TextureRect = %BackGlow
@onready var _butterfly_path: Path2D = %ButterflyPath
@onready var _butterfly_follower: PathFollow2D = %ButterflyFollower
@onready var _butterfly_sprite: AnimatedSprite2D = %ButterflySprite
@onready var _flash_overlay: ColorRect = %FlashOverlay

const _TITLE_IDLE_COLOR: Color = Color(0.04, 0.04, 0.05, 1.0)
const _TITLE_HOVER_COLOR: Color = Color(1.0, 1.0, 1.0, 1.0)
const _MENU_CAVE: Texture2D = preload("res://assets/environments/backdrops/cave_gallery.webp")

var _settings_instance: Control = null
var _intro_playing: bool = false


func _ready() -> void:
	CaveDressing.set_backdrop($Background as ColorRect, _MENU_CAVE, Vector3(0.25, 0.27, 0.34))
	var accent_material: CanvasItemMaterial = CanvasItemMaterial.new()
	accent_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for accent: TextureRect in [$Layout/TitleRow/LeftLine, $Layout/TitleRow/MiddleLine, $Layout/TitleRow/RightLine]:
		accent.material = accent_material
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)
	_exit_button.pressed.connect(_on_exit_pressed)

	for button: Button in [_new_game_button, _settings_button, _exit_button]:
		button.mouse_entered.connect(_on_button_mouse_entered.bind(button))

	_setup_title_hover(_flash_label, _flash_glow)
	_setup_title_hover(_back_label, _back_glow)

	if _butterfly_path != null:
		_butterfly_path.visible = false
	if _flash_overlay != null:
		_flash_overlay.visible = false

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
	if _intro_playing:
		return
	button.grab_focus()


func _on_new_game_pressed() -> void:
	if _intro_playing:
		return
	_intro_playing = true
	new_game_requested.emit()

	for button: Button in [_new_game_button, _settings_button, _exit_button]:
		button.disabled = true

	await _play_butterfly_and_flashback()
	intro_flashback_finished.emit()

	if not next_scene_path.is_empty():
		var transition: Node = get_node_or_null("/root/Transition")
		if transition != null and transition.has_method("change_scene"):
			transition.call("change_scene", next_scene_path, 2)
		else:
			get_tree().change_scene_to_file(next_scene_path)
		return

	var game_flow: Node = get_node_or_null("/root/GameFlow")
	if game_flow != null and game_flow.has_method("start_new_run"):
		game_flow.call("start_new_run")
	else:
		print("[MainMenu] White flashback complete — ready for Room 0.")
		await get_tree().create_timer(0.45).timeout
		_reset_after_preview_flash()


func _play_butterfly_and_flashback() -> void:
	if _butterfly_path != null and _butterfly_follower != null:
		_butterfly_path.visible = true
		_butterfly_follower.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_set_butterfly_flight_t(0.0)
		if _butterfly_sprite != null:
			_butterfly_sprite.play(&"fly")

		var fade_in: Tween = create_tween()
		fade_in.tween_property(_butterfly_follower, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)

		# Continuous silky-smooth parametric spiral flight with zero stops or sharp turns
		var fly_tween: Tween = create_tween()
		fly_tween.tween_method(_set_butterfly_flight_t, 0.0, 1.0, butterfly_flight_seconds) \
			.set_trans(Tween.TRANS_LINEAR)
		await fly_tween.finished

	# Mystical white flashback triggered when the butterfly reaches NEW GAME
	if _flash_overlay != null and _flash_overlay.material is ShaderMaterial:
		var mat: ShaderMaterial = _flash_overlay.material as ShaderMaterial
		var btn_center: Vector2 = _new_game_button.global_position + _new_game_button.size * 0.5
		var vp_size: Vector2 = get_viewport_rect().size
		if vp_size.x > 0.0 and vp_size.y > 0.0:
			mat.set_shader_parameter("origin_uv", btn_center / vp_size)
		mat.set_shader_parameter("progress", 0.0)
		_flash_overlay.visible = true
		_flash_overlay.modulate.a = 1.0

		var flash_tween: Tween = create_tween()
		flash_tween.tween_property(mat, "shader_parameter/progress", 1.0, 0.9) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await flash_tween.finished
		await get_tree().create_timer(0.35).timeout


func _set_butterfly_flight_t(t: float) -> void:
	if _butterfly_follower == null:
		return
	var pos: Vector2 = _sample_butterfly_spiral(t)
	var next_pos: Vector2 = _sample_butterfly_spiral(minf(t + 0.005, 1.0))
	_butterfly_follower.global_position = pos
	var vel: Vector2 = next_pos - pos
	if vel.length_squared() > 0.001 and _butterfly_sprite != null:
		_butterfly_sprite.rotation = lerpf(_butterfly_sprite.rotation, clampf(vel.x * 0.04, -0.35, 0.35), 0.25)


func _sample_butterfly_spiral(t: float) -> Vector2:
	# Smooth cubic Bezier spine from bottom-right -> upper-right -> NEW GAME button
	var target_btn: Vector2 = _new_game_button.global_position + _new_game_button.size * 0.5
	var p0: Vector2 = Vector2(1200.0, 745.0)
	var p1: Vector2 = Vector2(1140.0, 420.0)
	var p2: Vector2 = Vector2(960.0, 175.0)
	var p3: Vector2 = target_btn
	var u: float = 1.0 - t
	var spine: Vector2 = (u * u * u) * p0 + (3.0 * u * u * t) * p1 + (3.0 * u * t * t) * p2 + (t * t * t) * p3

	# Two large, continuous Gaussian-windowed spiral loops along the spine
	var d1: float = (t - 0.28) / 0.125
	var r1: float = 120.0 * exp(-d1 * d1)
	var a1: float = (t - 0.28) * TAU * 4.4

	var d2: float = (t - 0.68) / 0.13
	var r2: float = 135.0 * exp(-d2 * d2)
	var a2: float = (t - 0.68) * TAU * 4.0

	var offset: Vector2 = Vector2(cos(a1), sin(a1)) * r1 + Vector2(cos(a2), sin(a2)) * r2
	return spine + offset


func _reset_after_preview_flash() -> void:
	if _butterfly_path != null:
		_butterfly_path.visible = false
	if _flash_overlay != null:
		var fade_out: Tween = create_tween()
		fade_out.tween_property(_flash_overlay, "modulate:a", 0.0, 0.6)
		await fade_out.finished
		_flash_overlay.visible = false
	for button: Button in [_new_game_button, _settings_button, _exit_button]:
		button.disabled = false
	_intro_playing = false
	_new_game_button.grab_focus()


func _on_settings_pressed() -> void:
	if _intro_playing:
		return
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
	if _intro_playing:
		return
	get_tree().quit()
