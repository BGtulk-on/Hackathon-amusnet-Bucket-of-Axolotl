class_name Cutscene
extends Control
## Letterboxed story cutscene built from painted backdrops and the Eclipse body art.
## Plays one named sequence, then emits `finished`. Esc or Enter skips.
## Press F6 on cutscene.tscn to preview the sequence set in `sequence`.

signal finished

const SIZE: Vector2 = Vector2(1280, 720)
const BAR_HEIGHT: float = 78.0
const GALLERY: Texture2D = preload("res://assets/environments/backdrops/cave_gallery.webp")
const ABYSS: Texture2D = preload("res://assets/environments/backdrops/abyss_cavern.webp")
const SANCTUARY: Texture2D = preload("res://assets/environments/backdrops/eclipse_sanctuary.webp")
const PAINTED_SHOT: Shader = preload("res://presentation/cutscene/painted_shot.gdshader")
const BOSS: Texture2D = preload("res://assets/characters/boss/stretched arms/boss_body.png")
## The painted eye inside the 256x256 body art.
const BOSS_EYE: Vector2 = Vector2(134, 123)
const BOSS_SIZE: float = 600.0

## awakening (before the first Eclipse fight), trial_won or trial_lost (after it).
@export var sequence: StringName = &"awakening"

var _rig: Control
var _stage: Control
## Camera pan; clamped each frame so the zoomed backdrop never shows its edges.
var _pan: Vector2 = Vector2.ZERO
var _backdrop: TextureRect
var _boss: TextureRect
var _eye: TextureRect
var _shade: ColorRect
var _flash: ColorRect
var _top_bar: ColorRect
var _bottom_bar: ColorRect
var _caption: Label
var _title: Label
var _shake: float = 0.0
var _done: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	_run.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_finish()


func _process(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 18.0)
	_rig.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	var margin: Vector2 = (_stage.scale - Vector2.ONE).max(Vector2.ZERO) * SIZE * 0.5
	_stage.position = _pan.clamp(-margin, margin)


func _run() -> void:
	match sequence:
		&"trial_won":
			await _play_trial_won()
		&"trial_lost":
			await _play_trial_lost()
		_:
			await _play_awakening()
	_finish()


func _play_awakening() -> void:
	# The menu ends on a white flash, so the descent fades in out of white.
	_flash.color.a = 1.0
	_shade.color.a = 0.0
	_bars(true, 0.9)
	await _shot(GALLERY, Vector2(1.18, 1.18), Vector2(1.06, 1.06), Vector2(60, 20), Vector2(-40, -10),
		"Before the fall, the deep caves still remembered the light.", 5.2, _flash)
	await _shot(ABYSS, Vector2(1.08, 1.08), Vector2(1.2, 1.2), Vector2(-70, 0), Vector2(50, 30),
		"A small spirit followed that memory down, past the last of the old lanterns.", 5.2, _shade)
	_boss_rise(Vector2(0, 330), Vector2(0, 30), 5.0, Color(0.16, 0.13, 0.2))
	await _shot(SANCTUARY, Vector2(1.0, 1.0), Vector2(1.12, 1.12), Vector2(0, 30), Vector2(0, -10),
		"At the bottom of the world, something rooted in stone was waiting.", 5.4, _shade)
	await _eye_wakes()


func _play_trial_won() -> void:
	_bars(true, 0.6)
	_boss_rise(Vector2(0, 40), Vector2(0, 60), 4.8, Color(0.55, 0.5, 0.6))
	_eye_glow(1.0, 0.0)
	var fade: Tween = _tween()
	fade.tween_interval(1.0)
	fade.tween_property(_eye, "modulate:a", 0.0, 2.6).set_trans(Tween.TRANS_SINE)
	fade.parallel().tween_property(_boss, "modulate", Color(0.22, 0.2, 0.26), 2.6)
	await _shot(SANCTUARY, Vector2(1.14, 1.14), Vector2(1.04, 1.04), Vector2(0, -20), Vector2(0, 10),
		"The great eye closed. But stone has a long memory.", 4.8, _shade)
	_boss.hide()
	await _shot(GALLERY, Vector2(1.05, 1.05), Vector2(1.16, 1.16), Vector2(-30, 10), Vector2(30, -10),
		"Deeper in the cavern, a blessing altar began to glow.", 4.6, _shade)
	await _fade_out(_shade, 0.9)


func _play_trial_lost() -> void:
	_bars(true, 0.6)
	_backdrop.self_modulate = Color(0.62, 0.6, 0.72)
	await _shot(SANCTUARY, Vector2(1.2, 1.2), Vector2(1.08, 1.08), Vector2(0, 0), Vector2(0, -20),
		"The memory frayed at its edges. The bell kept ringing.", 4.8, _shade)
	_backdrop.self_modulate = Color.WHITE
	await _shot(GALLERY, Vector2(1.1, 1.1), Vector2(1.02, 1.02), Vector2(40, 0), Vector2(-20, 0),
		"The spirit woke alone in the cold gallery, carrying only an echo of the fight.", 4.8, _shade)
	await _fade_out(_shade, 0.9)


## One camera move over a backdrop: fade in, caption, hold, fade to black at the end.
func _shot(texture: Texture2D, zoom_from: Vector2, zoom_to: Vector2, pan_from: Vector2,
		pan_to: Vector2, text: String, seconds: float, reveal: ColorRect) -> void:
	if _done:
		return
	_backdrop.texture = texture
	# The abyss painting is much darker than the others; lift it to match.
	_backdrop.modulate = Color(1.35, 1.35, 1.42) if texture == ABYSS else Color.WHITE
	_stage.scale = zoom_from
	_pan = pan_from
	var camera: Tween = _tween()
	camera.tween_property(_stage, "scale", zoom_to, seconds).set_trans(Tween.TRANS_SINE)
	camera.parallel().tween_property(self, "_pan", pan_to, seconds).set_trans(Tween.TRANS_SINE)
	var fade_in: Tween = _tween()
	fade_in.tween_property(reveal, "color:a", 0.0, 1.0 if reveal == _flash else 0.8)
	_say(text, seconds)
	await _wait(seconds - 0.8)
	if _done:
		return
	await _fade_out(_shade, 0.8)


func _eye_wakes() -> void:
	if _done:
		return
	_caption.text = ""
	_backdrop.texture = SANCTUARY
	# Push in on the eye, holding it in the upper third above the title.
	_stage.scale = Vector2(1.45, 1.45)
	_pan = Vector2(0, -70)
	_boss.position = _boss_home() + Vector2(0, 30)
	_boss.modulate = Color(0.2, 0.17, 0.24)
	var reveal: Tween = _tween()
	reveal.tween_property(_shade, "color:a", 0.0, 0.7)
	reveal.parallel().tween_property(_stage, "scale", Vector2(1.6, 1.6), 3.6).set_trans(Tween.TRANS_SINE)
	await _wait(0.9)
	if _done:
		return
	# The eye opens in two pulses, each with a tremor.
	_eye_glow(0.0, 0.55)
	_shake = 6.0
	await _wait(0.8)
	if _done:
		return
	_eye_glow(0.55, 1.0)
	var light: Tween = _tween()
	light.tween_property(_boss, "modulate", Color(0.75, 0.68, 0.78), 0.5)
	_shake = 14.0
	_title.modulate.a = 0.0
	_title.show()
	var title: Tween = _tween()
	title.tween_property(_title, "modulate:a", 1.0, 0.5)
	await _wait(1.9)
	if _done:
		return
	var flash: Tween = _tween()
	flash.tween_property(_flash, "color:a", 1.0, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await flash.finished


func _boss_rise(from: Vector2, to: Vector2, seconds: float, tint: Color) -> void:
	_boss.show()
	_boss.modulate = tint
	_boss.position = _boss_home() + from
	var rise: Tween = _tween()
	rise.tween_property(_boss, "position", _boss_home() + to, seconds) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Places the eye at x centre, y 330, so the rubble base meets the bottom letterbox bar.
func _boss_home() -> Vector2:
	return Vector2(SIZE.x * 0.5, 330.0) - BOSS_EYE / 256.0 * BOSS_SIZE


func _eye_glow(from: float, to: float) -> void:
	_eye.modulate.a = from
	var glow: Tween = _tween()
	glow.tween_property(_eye, "modulate:a", to, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _say(text: String, seconds: float) -> void:
	_caption.text = text
	_caption.modulate.a = 0.0
	var words: Tween = _tween()
	words.tween_interval(0.55)
	words.tween_property(_caption, "modulate:a", 1.0, 0.7)
	words.tween_interval(maxf(seconds - 2.6, 0.5))
	words.tween_property(_caption, "modulate:a", 0.0, 0.6)


func _bars(show_bars: bool, seconds: float) -> void:
	var height: float = BAR_HEIGHT if show_bars else 0.0
	var bars: Tween = _tween()
	bars.tween_property(_top_bar, "size:y", height, seconds).set_trans(Tween.TRANS_SINE)
	bars.parallel().tween_property(_bottom_bar, "size:y", height, seconds).set_trans(Tween.TRANS_SINE)
	bars.parallel().tween_property(_bottom_bar, "position:y", SIZE.y - height, seconds) \
		.set_trans(Tween.TRANS_SINE)


func _fade_out(cover: ColorRect, seconds: float) -> void:
	var fade: Tween = _tween()
	fade.tween_property(cover, "color:a", 1.0, seconds).set_trans(Tween.TRANS_SINE)
	await fade.finished


## A pause bound to this node: if the scene is freed mid-cutscene the wait just ends.
func _wait(seconds: float) -> void:
	var pause: Tween = _tween()
	pause.tween_interval(maxf(seconds, 0.01))
	await pause.finished


func _tween() -> Tween:
	return create_tween().set_ignore_time_scale(true)


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()


func _build() -> void:
	var black: ColorRect = _rect(self, Color.BLACK)
	black.size = SIZE
	_rig = Control.new()
	_rig.size = SIZE
	_rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rig)
	_stage = Control.new()
	_stage.size = SIZE
	_stage.pivot_offset = SIZE * 0.5
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rig.add_child(_stage)
	_backdrop = TextureRect.new()
	_backdrop.size = SIZE
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var painted_shot: ShaderMaterial = ShaderMaterial.new()
	painted_shot.shader = PAINTED_SHOT
	_backdrop.material = painted_shot
	_stage.add_child(_backdrop)
	_boss = TextureRect.new()
	_boss.texture = BOSS
	_boss.size = Vector2.ONE * BOSS_SIZE
	_boss.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boss.hide()
	_stage.add_child(_boss)
	_eye = TextureRect.new()
	_eye.texture = _radial(Color("#ff2b3d"))
	var glow_size: float = 150.0
	_eye.size = Vector2.ONE * glow_size
	_eye.position = BOSS_EYE / 256.0 * BOSS_SIZE - Vector2.ONE * glow_size * 0.5
	_eye.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_eye.material = additive
	_eye.modulate.a = 0.0
	_boss.add_child(_eye)
	_shade = _rect(self, Color(0, 0, 0, 1))
	_top_bar = _rect(self, Color.BLACK)
	_top_bar.size = Vector2(SIZE.x, 0)
	_bottom_bar = _rect(self, Color.BLACK)
	_bottom_bar.position = Vector2(0, SIZE.y)
	_bottom_bar.size = Vector2(SIZE.x, 0)
	_caption = _label(28, Vector2(140, SIZE.y - BAR_HEIGHT - 96), Vector2(1000, 86))
	_title = _label(86, Vector2(0, 470), Vector2(SIZE.x, 120))
	_title.text = "E C L I P S E"
	_title.add_theme_color_override(&"font_color", Color("#f3dede"))
	_title.hide()
	var hint: Label = _label(15, Vector2(SIZE.x - 260, SIZE.y - 46), Vector2(230, 30))
	hint.text = "Esc · skip"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate.a = 0.45
	_flash = _rect(self, Color(1, 1, 1, 0))


func _rect(parent: Control, color: Color) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.color = color
	rect.size = SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


func _label(font_size: int, at: Vector2, size_px: Vector2) -> Label:
	var label: Label = Label.new()
	var font: SystemFont = SystemFont.new()
	font.font_names = PackedStringArray(["Palatino Linotype", "Georgia", "Times New Roman", "serif"])
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", Color("#e9e2f0"))
	label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.75))
	label.add_theme_constant_override(&"outline_size", 7)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = at
	label.size = size_px
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _radial(color: Color) -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, color)
	gradient.set_color(1, Color(color, 0.0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = gradient
	return texture
