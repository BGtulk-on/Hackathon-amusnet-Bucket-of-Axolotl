class_name WhiteFlash
extends CanvasLayer
## The mystical white flashback (presentation/menu/white_flashback.gdshader) as a
## reusable overlay: flash_in() spreads the white from a point until the screen is
## white, flash_out() fades it away again. Kept on top of everything (layer 100).

const SHADER: Shader = preload("res://presentation/menu/white_flashback.gdshader")
const FLASH_SFX: AudioStreamMP3 = preload("res://assets/music/audiomass-output.mp3")
const FLASH_SFX_DB: float = -4.0

var _cover: ColorRect
var _material: ShaderMaterial


## Plays the flashback sound on SceneTree.root so it survives scene changes and doesn't overlap.
static func play_sfx(tree: SceneTree) -> void:
	if tree == null or tree.root == null:
		return
	var existing: AudioStreamPlayer = tree.root.get_node_or_null(^"WhiteFlashSfx") as AudioStreamPlayer
	if existing != null and existing.playing:
		return
	var player: AudioStreamPlayer = existing
	if player == null:
		player = AudioStreamPlayer.new()
		player.name = &"WhiteFlashSfx"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		var stream: AudioStreamMP3 = FLASH_SFX.duplicate() as AudioStreamMP3
		stream.loop = false
		player.stream = stream
		player.volume_db = FLASH_SFX_DB
		player.finished.connect(player.queue_free)
		tree.root.add_child(player)
	player.play()


func _init() -> void:
	layer = 100
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter(&"progress", 0.0)
	_cover = ColorRect.new()
	_cover.name = &"Flash"
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.material = _material
	_cover.visible = false
	add_child(_cover)


func _ready() -> void:
	_fit()
	get_viewport().size_changed.connect(_fit)


## True while the screen is (partly) covered.
func is_covering() -> bool:
	return _cover.visible


## Spreads the white out from origin (in screen pixels) until it fills the screen.
func flash_in(origin: Vector2 = Vector2(640, 360), seconds: float = 1.1) -> void:
	WhiteFlash.play_sfx(get_tree())
	var size: Vector2 = get_viewport().get_visible_rect().size
	_material.set_shader_parameter(&"origin_uv", origin / size)
	_material.set_shader_parameter(&"progress", 0.0)
	_cover.modulate.a = 1.0
	_cover.visible = true
	var tween: Tween = create_tween()
	tween.tween_property(_material, ^"shader_parameter/progress", 1.0, seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween.finished


## Covers the screen in white at once (for scenes that start inside a flash).
func cover() -> void:
	_material.set_shader_parameter(&"progress", 1.0)
	_cover.modulate.a = 1.0
	_cover.visible = true


## Fades the white away.
func flash_out(seconds: float = 0.9) -> void:
	if not _cover.visible:
		return
	var tween: Tween = create_tween()
	tween.tween_property(_cover, ^"modulate:a", 0.0, seconds).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_cover.visible = false
	_material.set_shader_parameter(&"progress", 0.0)


func _fit() -> void:
	_cover.position = Vector2.ZERO
	_cover.size = get_viewport().get_visible_rect().size
