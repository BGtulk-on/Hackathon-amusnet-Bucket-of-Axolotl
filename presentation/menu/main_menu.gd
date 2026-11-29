class_name MainMenu
extends Control

signal new_game_requested
signal settings_requested
signal credits_requested
signal intro_flashback_finished

@export var settings_panel_scene: PackedScene
@export var credits_scene: PackedScene
@export_file("*.tscn") var next_scene_path: String = "res://narrative/cutscenes/boss_intro.tscn"
@export var butterfly_flight_seconds: float = 6.5

@onready var _new_game_button: Button = %NewGameButton
@onready var _settings_button: Button = %SettingsButton
@onready var _credits_button: Button = %CreditsButton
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
const _BARE_LEDGE_TEXTURE: Texture2D = preload("res://assets/ui/title_stone_dash_bare.png")
const _MUSHROOMS_TEXTURE: Texture2D = preload("res://assets/ui/title_stone_dash_mushrooms.png")
const _LEDGE_ART_SIZE: Vector2 = Vector2(1356.0, 318.0)
const _MUSHROOM_APPEAR_RADIUS: float = 115.0
const _LEDGE_MUSHROOM_REGIONS: Array[Rect2] = [
	Rect2(20, 104, 53, 50),
	Rect2(111, 71, 129, 70),
	Rect2(240, 96, 90, 44),
	Rect2(330, 21, 175, 112),
	Rect2(505, 21, 185, 109),
	Rect2(690, 26, 135, 109),
	Rect2(825, 25, 185, 110),
	Rect2(1010, 78, 172, 63),
	Rect2(1273, 88, 64, 63),
	Rect2(158, 174, 120, 51),
	Rect2(327, 193, 174, 104),
	Rect2(558, 190, 162, 104),
	Rect2(720, 193, 135, 79),
	Rect2(855, 189, 205, 111),
	Rect2(1060, 178, 160, 61),
]

var _settings_instance: Control = null
var _credits_instance: Control = null
var _intro_playing: bool = false
var _island_mushrooms: Array[Dictionary] = []
var _flight_curve: Curve2D = null
var _flash_butterfly_over: bool = false
var _back_butterfly_over: bool = false


func _ready() -> void:
	SettingsPanel.load_and_apply_audio()
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)
	_credits_button.pressed.connect(_on_credits_pressed)
	_exit_button.pressed.connect(_on_exit_pressed)

	for button: Button in [_new_game_button, _settings_button, _credits_button, _exit_button]:
		button.mouse_entered.connect(_on_button_mouse_entered.bind(button))

	_setup_title_hover(_flash_label, _flash_glow)
	_setup_title_hover(_back_label, _back_glow)

	if _butterfly_path != null:
		_butterfly_path.visible = false
	if _flash_overlay != null:
		_flash_overlay.visible = false

	_new_game_button.grab_focus()
	_setup_island_mushrooms()


func _get_title_islands() -> Array[TextureRect]:
	var islands: Array[TextureRect] = []
	for island_name: String in ["LeftLine", "MiddleLine", "RightLine"]:
		var island: TextureRect = get_node_or_null("Layout/TitleRow/" + island_name) as TextureRect
		if island != null:
			islands.append(island)
	return islands


func _setup_island_mushrooms() -> void:
	var islands: Array[TextureRect] = _get_title_islands()
	for island: TextureRect in islands:
		island.texture = _BARE_LEDGE_TEXTURE
	await get_tree().process_frame

	for island: TextureRect in islands:
		if not is_instance_valid(island):
			continue
		var art_scale: float = minf(island.size.x / _LEDGE_ART_SIZE.x, island.size.y / _LEDGE_ART_SIZE.y)
		var art_offset: Vector2 = (island.size - _LEDGE_ART_SIZE * art_scale) * 0.5
		var flipped: bool = island.flip_h

		for spot: Rect2 in _LEDGE_MUSHROOM_REGIONS:
			var hanging: bool = spot.position.y > 160.0
			var center_art: Vector2 = spot.get_center()
			var anchor_art: Vector2 = Vector2(center_art.x, spot.position.y if hanging else spot.end.y)
			if flipped:
				center_art.x = _LEDGE_ART_SIZE.x - center_art.x
				anchor_art.x = _LEDGE_ART_SIZE.x - anchor_art.x

			var holder: Node2D = Node2D.new()
			holder.position = art_offset + anchor_art * art_scale
			holder.modulate.a = 0.0
			holder.scale = Vector2(0.35, 0.35)
			island.add_child(holder)

			var sprite: Sprite2D = Sprite2D.new()
			sprite.texture = _MUSHROOMS_TEXTURE
			sprite.region_enabled = true
			sprite.region_rect = spot
			sprite.flip_h = flipped
			sprite.position = (center_art - anchor_art) * art_scale
			sprite.scale = Vector2.ONE * art_scale
			holder.add_child(sprite)

			_island_mushrooms.append({"node": holder, "shown": false})


func _reveal_island_mushroom(entry: Dictionary) -> void:
	entry["shown"] = true
	var holder: Node2D = entry["node"] as Node2D
	if not is_instance_valid(holder):
		return
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(holder, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(holder, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _check_island_mushrooms(butterfly_pos: Vector2) -> void:
	for entry: Dictionary in _island_mushrooms:
		if entry["shown"]:
			continue
		var holder: Node2D = entry["node"] as Node2D
		if is_instance_valid(holder) and holder.global_position.distance_to(butterfly_pos) <= _MUSHROOM_APPEAR_RADIUS:
			_reveal_island_mushroom(entry)


func _build_butterfly_flight() -> void:
	var target_btn: Vector2 = _new_game_button.global_position + _new_game_button.size * 0.5
	# Chain of 5 tangent-continuous (G1) pure circular arcs: [radius, sweep_degrees]
	# Positive sweep = clockwise, negative sweep = counter-clockwise (screen coords).
	var arcs: Array[Vector2] = [
		Vector2(546.58, 42.0),
		Vector2(210.0, -133.41),
		Vector2(222.89, 89.24),
		Vector2(120.34, -190.91),
		Vector2(392.58, -56.68),
	]

	var sampled: Array[Vector2] = []
	var pos: Vector2 = Vector2(1235.0, 690.0)
	var heading: float = deg_to_rad(-132.45)
	for arc: Vector2 in arcs:
		var radius: float = arc.x
		var sweep: float = deg_to_rad(arc.y)
		var normal: Vector2 = Vector2(-sin(heading), cos(heading)) if sweep > 0.0 else Vector2(sin(heading), -cos(heading))
		var center: Vector2 = pos + normal * radius
		var theta0: float = atan2(pos.y - center.y, pos.x - center.x)
		var steps: int = maxi(24, int(absf(sweep) * radius / 6.0))
		for step: int in range(steps):
			var theta: float = theta0 + sweep * (float(step) / float(steps))
			sampled.append(center + Vector2(cos(theta), sin(theta)) * radius)
		var theta_end: float = theta0 + sweep
		pos = center + Vector2(cos(theta_end), sin(theta_end)) * radius
		heading += sweep
	sampled.append(pos)

	# Align the endpoint seamlessly to the exact NEW GAME button center
	var end_delta: Vector2 = target_btn - sampled[-1]
	_flight_curve = Curve2D.new()
	_flight_curve.bake_interval = 2.0
	var count: int = sampled.size()
	for i: int in range(count):
		var u: float = float(i) / float(count - 1)
		_flight_curve.add_point(sampled[i] + end_delta * (u * u))


func _setup_title_hover(label: Label, glow: TextureRect) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	glow.modulate.a = 0.0
	label.mouse_entered.connect(_on_title_mouse_hover.bind(label, glow, true))
	label.mouse_exited.connect(_on_title_mouse_hover.bind(label, glow, false))


func _on_title_mouse_hover(label: Label, glow: TextureRect, hovered: bool) -> void:
	if _intro_playing:
		return
	_on_title_hover_changed(label, glow, hovered)


func _on_title_hover_changed(label: Label, glow: TextureRect, hovered: bool) -> void:
	var target_alpha: float = 1.0 if hovered else 0.0
	var target_color: Color = _TITLE_HOVER_COLOR if hovered else _TITLE_IDLE_COLOR
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(glow, "modulate:a", target_alpha, 0.18).set_trans(Tween.TRANS_SINE)
	tween.tween_property(label, "theme_override_colors/font_color", target_color, 0.18).set_trans(Tween.TRANS_SINE)


func _update_butterfly_title_glow(butterfly_pos: Vector2) -> void:
	var back_over: bool = _is_butterfly_over_title(_back_label, butterfly_pos)
	if back_over != _back_butterfly_over:
		_back_butterfly_over = back_over
		_on_title_hover_changed(_back_label, _back_glow, back_over)

	var flash_over: bool = _is_butterfly_over_title(_flash_label, butterfly_pos)
	if flash_over != _flash_butterfly_over:
		_flash_butterfly_over = flash_over
		_on_title_hover_changed(_flash_label, _flash_glow, flash_over)


func _is_butterfly_over_title(label: Label, butterfly_pos: Vector2) -> bool:
	if label == null:
		return false
	var rect: Rect2 = label.get_global_rect().grow_individual(8.0, 95.0, 8.0, 95.0)
	return rect.has_point(butterfly_pos)


func _clear_butterfly_title_glow() -> void:
	if _back_butterfly_over:
		_back_butterfly_over = false
		_on_title_hover_changed(_back_label, _back_glow, false)
	if _flash_butterfly_over:
		_flash_butterfly_over = false
		_on_title_hover_changed(_flash_label, _flash_glow, false)


func _on_button_mouse_entered(button: Button) -> void:
	if _intro_playing:
		return
	button.grab_focus()


func _on_new_game_pressed() -> void:
	if _intro_playing:
		return
	_intro_playing = true
	new_game_requested.emit()

	for button: Button in [_new_game_button, _settings_button, _credits_button, _exit_button]:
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
	_build_butterfly_flight()
	if _butterfly_path != null and _butterfly_follower != null:
		_butterfly_path.visible = true
		_butterfly_follower.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_set_butterfly_flight_t(0.0)
		if _butterfly_sprite != null:
			_butterfly_sprite.play(&"fly")

		var fade_in: Tween = create_tween()
		fade_in.tween_property(_butterfly_follower, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)

		# Evenly paced flight over all three title islands to NEW GAME
		var fly_tween: Tween = create_tween()
		fly_tween.tween_method(_set_butterfly_flight_t, 0.0, 1.0, butterfly_flight_seconds) \
			.set_trans(Tween.TRANS_LINEAR)
		await fly_tween.finished
		_clear_butterfly_title_glow()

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
		WhiteFlash.play_sfx(get_tree())

		var flash_tween: Tween = create_tween()
		flash_tween.tween_property(mat, "shader_parameter/progress", 1.0, 0.9) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await flash_tween.finished
		await get_tree().create_timer(0.35).timeout


func _set_butterfly_flight_t(t: float) -> void:
	if _butterfly_follower == null or _flight_curve == null:
		return
	var total_length: float = _flight_curve.get_baked_length()
	var pos: Vector2 = _flight_curve.sample_baked(t * total_length)
	var next_pos: Vector2 = _flight_curve.sample_baked(minf(t + 0.005, 1.0) * total_length)
	_butterfly_follower.global_position = pos
	_check_island_mushrooms(pos)
	_update_butterfly_title_glow(pos)
	var vel: Vector2 = next_pos - pos
	if vel.length_squared() > 0.001 and _butterfly_sprite != null:
		_butterfly_sprite.rotation = lerpf(_butterfly_sprite.rotation, clampf(vel.x * 0.03, -0.28, 0.28), 0.10)


func _reset_after_preview_flash() -> void:
	if _butterfly_path != null:
		_butterfly_path.visible = false
	if _flash_overlay != null:
		var fade_out: Tween = create_tween()
		fade_out.tween_property(_flash_overlay, "modulate:a", 0.0, 0.6)
		await fade_out.finished
		_flash_overlay.visible = false
	for button: Button in [_new_game_button, _settings_button, _credits_button, _exit_button]:
		button.disabled = false
	for entry: Dictionary in _island_mushrooms:
		entry["shown"] = false
		var holder: Node2D = entry["node"] as Node2D
		if is_instance_valid(holder):
			holder.modulate.a = 0.0
			holder.scale = Vector2(0.35, 0.35)
	_intro_playing = false
	_new_game_button.grab_focus()


func _on_settings_pressed() -> void:
	if _intro_playing:
		return
	settings_requested.emit()
	if _credits_instance != null:
		_credits_instance.visible = false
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


func _on_credits_pressed() -> void:
	if _intro_playing:
		return
	credits_requested.emit()
	if _settings_instance != null:
		_settings_instance.visible = false
	if credits_scene == null:
		print("[MainMenu] Credits pressed (no credits_scene assigned yet).")
		return

	if _credits_instance == null:
		var instance: Node = credits_scene.instantiate()
		if instance is Control:
			_credits_instance = instance as Control
			if _credits_instance.has_signal("closed"):
				_credits_instance.connect("closed", _on_credits_closed)
			_settings_container.add_child(_credits_instance)
	else:
		_credits_instance.visible = not _credits_instance.visible


func _on_credits_closed() -> void:
	_credits_button.grab_focus()


func _on_exit_pressed() -> void:
	if _intro_playing:
		return
	get_tree().quit()
