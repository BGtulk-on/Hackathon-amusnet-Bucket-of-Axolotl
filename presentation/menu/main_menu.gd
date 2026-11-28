class_name MainMenu
extends Control

signal new_game_requested
signal settings_requested
signal intro_flashback_finished

@export var settings_panel_scene: PackedScene
@export_file("*.tscn") var next_scene_path: String = "res://narrative/cutscenes/boss_intro.tscn"
@export var butterfly_flight_seconds: float = 8.0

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
## The title ledges without their painted mushrooms: glow mushrooms grow there instead,
## hidden until the New Game butterfly flies past and lights them.
const _BARE_LEDGE: Texture2D = preload("res://assets/ui/title_stone_dash_bare.png")
const _GUBA_GLOW: Texture2D = preload("res://assets/environments/gubi_glow/guba_glow.png")
const _LEDGE_ART_SIZE: Vector2 = Vector2(1356, 318)
## Where the painted mushrooms were in the ledge art: [min_x, min_y, max_x, max_y].
## Those above the stone stand on it; those below hang from it.
const _LEDGE_MUSHROOMS: Array[Rect2] = [
	Rect2(31, 115, 30, 33), Rect2(126, 85, 38, 47), Rect2(160, 102, 23, 27),
	Rect2(168, 176, 19, 19), Rect2(197, 184, 30, 29), Rect2(287, 109, 23, 24),
	Rect2(363, 43, 68, 81), Rect2(369, 199, 35, 41), Rect2(391, 205, 58, 71),
	Rect2(424, 73, 38, 53), Rect2(545, 43, 62, 80), Rect2(576, 200, 56, 73),
	Rect2(603, 69, 40, 50), Rect2(639, 195, 43, 62), Rect2(721, 48, 83, 79),
	Rect2(781, 199, 40, 52), Rect2(789, 105, 25, 23), Rect2(844, 48, 60, 80),
	Rect2(900, 48, 60, 80), Rect2(896, 197, 40, 54), Rect2(933, 197, 62, 80),
	Rect2(1057, 94, 45, 40), Rect2(1107, 115, 19, 16), Rect2(1154, 182, 35, 43),
	Rect2(1289, 105, 35, 39),
]
const _LIGHT_RADIUS: float = 48.0

var _settings_instance: Control = null
var _intro_playing: bool = false
var _title_mushrooms: Array[Dictionary] = []
var _flight: Curve2D


func _ready() -> void:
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
	for line: TextureRect in _ledges():
		line.texture = _BARE_LEDGE
	# The ledges get their final size from the layout on the first frame.
	await get_tree().process_frame
	for line: TextureRect in _ledges():
		_grow_title_mushrooms(line)


func _ledges() -> Array[TextureRect]:
	var lines: Array[TextureRect] = []
	for line_name: String in ["LeftLine", "MiddleLine", "RightLine"]:
		var line: TextureRect = get_node_or_null("Layout/TitleRow/" + line_name) as TextureRect
		if line != null:
			lines.append(line)
	return lines


## Hidden glow mushrooms where the ledge art had its painted ones.
func _grow_title_mushrooms(line: TextureRect) -> void:
	var art_scale: float = minf(line.size.x / _LEDGE_ART_SIZE.x, line.size.y / _LEDGE_ART_SIZE.y)
	var art_offset: Vector2 = (line.size - _LEDGE_ART_SIZE * art_scale) * 0.5
	var glow_gradient: Gradient = Gradient.new()
	glow_gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	glow_gradient.colors = PackedColorArray([
		Color(1.0, 0.86, 1.0, 0.9), Color(0.82, 0.54, 1.0, 0.4), Color(0.52, 0.26, 0.88, 0.0),
	])
	var glow_texture: GradientTexture2D = GradientTexture2D.new()
	glow_texture.gradient = glow_gradient
	glow_texture.width = 64
	glow_texture.height = 64
	glow_texture.fill = GradientTexture2D.FILL_RADIAL
	glow_texture.fill_from = Vector2(0.5, 0.5)
	glow_texture.fill_to = Vector2(1.0, 0.5)
	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for spot: Rect2 in _LEDGE_MUSHROOMS:
		var hanging: bool = spot.position.y > 160.0
		var base_x: float = spot.get_center().x
		if line.flip_h:
			base_x = _LEDGE_ART_SIZE.x - base_x
		var base: Vector2 = Vector2(base_x, spot.position.y if hanging else spot.end.y)
		var height: float = spot.size.y * art_scale * 1.1
		var holder: Node2D = Node2D.new()
		holder.position = art_offset + base * art_scale
		holder.rotation = PI if hanging else 0.0
		holder.modulate.a = 0.0
		line.add_child(holder)
		var aura: Sprite2D = Sprite2D.new()
		aura.texture = glow_texture
		aura.position = Vector2(0.0, -height * 0.5)
		aura.scale = Vector2.ONE * height * 2.2 / 64.0
		aura.material = additive
		holder.add_child(aura)
		var mushroom: Sprite2D = Sprite2D.new()
		mushroom.texture = _GUBA_GLOW
		mushroom.offset = Vector2(0.0, -_GUBA_GLOW.get_height() * 0.36)
		mushroom.scale = Vector2.ONE * height / _GUBA_GLOW.get_height()
		mushroom.flip_h = int(base_x) % 2 == 0
		holder.add_child(mushroom)
		var spores: CPUParticles2D = ButterflyTrail.make_spores()
		spores.position = Vector2(0.0, -height * 0.6)
		spores.amount = 3
		spores.scale_amount_min = 0.12
		spores.scale_amount_max = 0.25
		spores.emission_sphere_radius = maxf(height * 0.3, 1.5)
		holder.add_child(spores)
		_title_mushrooms.append({"node": holder, "spores": spores, "lit": false})


func _light_title_mushroom(entry: Dictionary) -> void:
	entry["lit"] = true
	var holder: Node2D = entry["node"] as Node2D
	(entry["spores"] as CPUParticles2D).emitting = true
	var target_scale: Vector2 = holder.scale
	holder.scale = target_scale * 0.55
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(holder, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property(holder, "scale", target_scale, 0.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The New Game flight: up the right side, along the three title ledges (right to
## left, weaving through their mushrooms), then down to NEW GAME.
func _build_flight() -> void:
	var lines: Array[TextureRect] = _ledges()
	var points: Array[Vector2] = [Vector2(1200.0, 745.0), Vector2(1185.0, 520.0)]
	var sweep: float = 1.0
	for index: int in range(lines.size() - 1, -1, -1):
		var ledge: Rect2 = lines[index].get_global_rect()
		var y: float = ledge.get_center().y
		points.append(Vector2(ledge.end.x + 18.0, y - 40.0))
		for step: int in range(5):
			var x: float = lerpf(ledge.end.x, ledge.position.x, float(step) / 4.0)
			points.append(Vector2(x, y + sweep * ledge.size.y * 0.3))
			sweep = -sweep
		points.append(Vector2(ledge.position.x - 18.0, y - 40.0))
	var target: Vector2 = _new_game_button.global_position + _new_game_button.size * 0.5
	points.append(Vector2(points[-1].x - 30.0, target.y - 60.0))
	points.append(target)
	_flight = Curve2D.new()
	for index: int in range(points.size()):
		var tangent: Vector2 = Vector2.ZERO
		if index > 0 and index < points.size() - 1:
			tangent = (points[index + 1] - points[index - 1]) * 0.25
		_flight.add_point(points[index], -tangent, tangent)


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
	_build_flight()
	if _butterfly_path != null and _butterfly_follower != null:
		_butterfly_path.visible = true
		_butterfly_follower.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_set_butterfly_flight_t(0.0)
		if _butterfly_sprite != null:
			_butterfly_sprite.play(&"fly")

		var fade_in: Tween = create_tween()
		fade_in.tween_property(_butterfly_follower, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)

		var fly_tween: Tween = create_tween()
		fly_tween.tween_method(_set_butterfly_flight_t, 0.0, 1.0, butterfly_flight_seconds) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await fly_tween.finished
		for entry: Dictionary in _title_mushrooms:
			if not entry["lit"]:
				_light_title_mushroom(entry)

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
	var length: float = _flight.get_baked_length()
	var pos: Vector2 = _flight.sample_baked(t * length)
	var next_pos: Vector2 = _flight.sample_baked(minf(t + 0.005, 1.0) * length)
	_butterfly_follower.global_position = pos
	for entry: Dictionary in _title_mushrooms:
		if not entry["lit"] and (entry["node"] as Node2D).global_position.distance_to(pos) < _LIGHT_RADIUS:
			_light_title_mushroom(entry)
	var vel: Vector2 = next_pos - pos
	if vel.length_squared() > 0.001 and _butterfly_sprite != null:
		_butterfly_sprite.rotation = lerpf(_butterfly_sprite.rotation, clampf(vel.x * 0.04, -0.35, 0.35), 0.25)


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
