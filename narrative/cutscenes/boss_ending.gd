extends Node2D
## Ending cutscene played after defeating Eclipse in Cataclysm:
## Eclipse unravels in its sanctuary and releases the stolen old light back into
## the Mystic Caves. Vesper glides down—her own light nearly spent from turning
## time back for Anima—shares a final farewell (data/dialogue/boss_ending.tres),
## and ascends into the returning glow. Ends on an epilogue card and opens the
## credits screen. Runs alone with F6. Esc skips. Emits finished.

signal finished

const HERO_POS: Vector2 = Vector2(360, 560)
const HERO_STEP_POS: Vector2 = Vector2(455, 560)
const BOSS_POS: Vector2 = Vector2(940, 560)
const VESPER_ENTER: Vector2 = Vector2(1340, 60)
const VESPER_BEND: Vector2 = Vector2(880, 170)
const VESPER_HOVER: Vector2 = Vector2(640, 395)
const TALK_FOCUS: Vector2 = Vector2(550, 415)
const TALK_ZOOM: Vector2 = Vector2(1.42, 1.42)
const DEFAULT_FOCUS: Vector2 = Vector2(640, 360)

const _CAVE_DARK: Color = Color(0.46, 0.41, 0.54)
const _CAVE_RESTORED: Color = Color(0.92, 0.90, 0.96)
const _CAVE_WARM: Color = Color(1.0, 0.96, 0.92)
const _FLOOR_ROW: int = 7
const _TOP_TILE: Vector2i = Vector2i(1, 0)
const _FILL_TILE: Vector2i = Vector2i(4, 0)

const HERO_BLADE_FRAMES: SpriteFrames = preload("res://core/player/player_frames_blade.tres")
const BOSS_NO_BLADE_FRAMES: SpriteFrames = preload("res://combat/boss/eclipse_frames_no_blade.tres")
const ENDING_MUSIC: AudioStreamMP3 = preload("res://assets/music/the_descending_motif.mp3")
const ENDING_MUSIC_DB: float = -10.0

@export var dialogue: DialogueData = preload("res://data/dialogue/boss_ending.tres")
## Opened when the cutscene ends and nothing is listening to `finished`.
@export_file("*.tscn") var next_scene_path: String = "res://presentation/ending/credits.tscn"

var _done: bool = false
var _time: float = 0.0
var _shake: float = 0.0
var _boss_tremble: float = 0.0
var _vesper_hovering: bool = false
var _vesper_fading: bool = false
var _hover_base: Vector2 = VESPER_HOVER
var _light_energy: float = 0.95
var _flash: WhiteFlash
var _music_player: AudioStreamPlayer

@onready var _camera: Camera2D = $Camera
@onready var _stage: Node2D = $Stage
@onready var _floor: TileMapLayer = $Stage/Floor
@onready var _cave_light: CanvasModulate = $Stage/CaveLight
@onready var _sanctuary_motes: CPUParticles2D = $Stage/SanctuaryMotes
@onready var _boss: Node2D = $Stage/Boss
@onready var _boss_body: AnimatedSprite2D = $Stage/Boss/Body
@onready var _eye_glow: Sprite2D = $Stage/Boss/EyeGlow
@onready var _eye_light: PointLight2D = $Stage/Boss/EyeLight
@onready var _light_release: CPUParticles2D = $Stage/LightRelease
@onready var _hero: Node2D = $Stage/Hero
@onready var _hero_sprite: AnimatedSprite2D = $Stage/Hero/Sprite
@onready var _vesper: Node2D = $Stage/Vesper
@onready var _vesper_sprite: AnimatedSprite2D = $Stage/Vesper/Sprite
@onready var _vesper_light: PointLight2D = $Stage/Vesper/Light
@onready var _vesper_glow: Sprite2D = $Stage/Vesper/Glow
@onready var _dialogue_box: DialogueBox = $DialogueBox
@onready var _bar_top: ColorRect = $Overlay/BarTop
@onready var _bar_bottom: ColorRect = $Overlay/BarBottom
@onready var _fade: ColorRect = $Overlay/Fade
@onready var _epilogue_line: Label = $Overlay/EpilogueLine
@onready var _epilogue_title: Label = $Overlay/EpilogueTitle


func _ready() -> void:
	_build_floor()
	_apply_blessing_visuals()
	_dialogue_box.line_started.connect(_on_line_started)
	_hero.position = HERO_POS
	_hero_sprite.play(&"idle")
	_boss.position = BOSS_POS
	_boss_body.play(&"idle")
	_cave_light.color = _CAVE_DARK
	_vesper.visible = false
	_vesper.position = VESPER_ENTER
	_sanctuary_motes.emitting = false
	_light_release.emitting = false
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_epilogue_line.modulate.a = 0.0
	_epilogue_title.modulate.a = 0.0
	_camera.position = DEFAULT_FOCUS
	_camera.zoom = Vector2.ONE
	_flash = WhiteFlash.new()
	add_child(_flash)
	_flash.cover()
	_start_music()
	_play.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	_shake = maxf(0.0, _shake - delta * 24.0)
	_stage.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	if _boss.visible:
		var jitter: Vector2 = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _boss_tremble
		# Always jitter around the fixed spot; accumulating the jitter made the rubble drift upward.
		_boss.position = BOSS_POS + jitter
	if _vesper_hovering:
		_vesper.position = _hover_base + Vector2(sin(_time * 1.5) * 9.0, sin(_time * 2.4) * 6.0)
		_vesper_sprite.rotation = sin(_time * 1.5) * 0.1
		var flicker: float = 0.72 + 0.28 * sin(_time * 7.5) if _vesper_fading else 0.9 + 0.1 * sin(_time * 3.0)
		_vesper_light.energy = _light_energy * flicker
		if not _done:
			_hero_sprite.flip_h = _vesper.position.x < _hero.position.x


func _unhandled_input(event: InputEvent) -> void:
	if not _done and event.is_action_pressed(&"ui_cancel") and not _dialogue_box.is_playing():
		get_viewport().set_input_as_handled()
		_finish()


func is_done() -> bool:
	return _done


func _play() -> void:
	# Letterbox bars slide in as the white flash clears over Eclipse's hall.
	var bars: Tween = create_tween().set_parallel()
	bars.tween_property(_bar_top, ^"position:y", 0.0, 1.0).from(-50.0)
	bars.tween_property(_bar_bottom, ^"position:y", 670.0, 1.0).from(720.0)
	await _flash.flash_out(1.4)
	if _done:
		return

	# Act 1: Eclipse shudders, its red eye dies, and the stolen light pours free.
	_boss_tremble = 4.5
	_shake = 5.0
	_light_release.position = BOSS_POS + Vector2(0.0, -210.0)
	_light_release.emitting = true
	var eye_die: Tween = create_tween().set_parallel()
	eye_die.tween_property(_eye_glow, ^"scale", Vector2.ONE * 2.2, 0.45).set_trans(Tween.TRANS_EXPO)
	eye_die.tween_property(_eye_light, ^"energy", 2.0, 0.45)
	eye_die.chain().tween_property(_eye_glow, ^"modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	eye_die.parallel().tween_property(_eye_light, ^"energy", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	await _wait(0.75)
	if _done:
		return

	_boss_tremble = 8.5
	_shake = 10.0
	_boss_body.speed_scale = 0.7
	_boss_body.play_backwards(&"emerge")
	var restore: Tween = create_tween().set_parallel()
	restore.tween_property(_cave_light, ^"color", _CAVE_RESTORED, 2.2).set_trans(Tween.TRANS_SINE)
	_sanctuary_motes.emitting = true
	await _boss_body.animation_finished
	if _done:
		return
	_boss_tremble = 0.0
	var clear_hole: Tween = create_tween()
	clear_hole.tween_property(_boss_body, ^"modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	await clear_hole.finished
	if _done:
		return
	_boss.visible = false
	_light_release.emitting = false
	await _wait(0.85)
	if _done:
		return

	# Act 2: Vesper glides down into the quiet, lit hall.
	_vesper.position = VESPER_ENTER
	_vesper.visible = true
	_vesper.modulate.a = 0.0
	create_tween().tween_property(_vesper, ^"modulate:a", 1.0, 0.6)
	var arrive: Tween = create_tween()
	arrive.tween_method(_fly_in, 0.0, 1.0, 2.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await arrive.finished
	if _done:
		return
	_vesper_hovering = true
	_hover_base = VESPER_HOVER

	# Close in on Anima and Vesper as they speak.
	var zoom_in: Tween = create_tween().set_parallel()
	zoom_in.tween_property(_camera, ^"position", TALK_FOCUS, 1.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	zoom_in.tween_property(_camera, ^"zoom", TALK_ZOOM, 1.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _wait(0.8)
	if _done:
		return
	await _dialogue_box.play(dialogue)
	if _done:
		return

	# Act 3: Vesper ascends into the returning light; Anima watches and steps into the morning.
	_vesper_hovering = false
	_vesper_fading = false
	var zoom_out: Tween = create_tween().set_parallel()
	zoom_out.tween_property(_camera, ^"position", DEFAULT_FOCUS, 2.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	zoom_out.tween_property(_camera, ^"zoom", Vector2.ONE, 2.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	zoom_out.tween_property(_cave_light, ^"color", _CAVE_WARM, 2.0).set_trans(Tween.TRANS_SINE)

	var ascend: Tween = create_tween().set_parallel()
	ascend.tween_property(_vesper, ^"position", Vector2(760.0, -70.0), 2.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	ascend.tween_property(_vesper_glow, ^"scale", Vector2.ONE * 2.6, 1.4) \
		.set_trans(Tween.TRANS_SINE)
	ascend.tween_property(_vesper_light, ^"energy", 2.2, 1.4)
	ascend.tween_property(_vesper, ^"modulate:a", 0.0, 2.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await _wait(1.5)
	if _done:
		return

	# Anima walks calmly toward the light as the white flashback blooms one last time.
	_hero_sprite.flip_h = false
	_hero_sprite.play(&"run")
	create_tween().tween_property(_hero, ^"position:x", _hero.position.x + 160.0, 2.2) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _wait(1.1)
	if _done:
		return

	await _flash.flash_in(Vector2(700.0, 140.0), 1.4)
	if _done:
		return

	# Epilogue title card over dark silence before the credits.
	_fade.color = Color(0.0, 0.0, 0.0, 1.0)
	await _flash.flash_out(1.0)
	if _done:
		return
	var card: Tween = create_tween()
	card.tween_property(_epilogue_line, ^"modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	card.tween_interval(0.5)
	card.tween_property(_epilogue_title, ^"modulate:a", 1.0, 1.0).set_trans(Tween.TRANS_SINE)
	card.tween_interval(2.6)
	card.tween_property(_epilogue_line, ^"modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	card.parallel().tween_property(_epilogue_title, ^"modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	await card.finished
	if _done:
		return
	await _wait(0.4)
	_finish()


func _on_line_started(_index: int, line: DialogueLine) -> void:
	match line.cue:
		&"sigh":
			var settle: Tween = create_tween()
			settle.tween_property(_hero_sprite, ^"scale", Vector2(0.42, 0.38), 0.25).set_trans(Tween.TRANS_SINE)
			settle.tween_property(_hero_sprite, ^"scale", Vector2(0.4, 0.4), 0.3).set_trans(Tween.TRANS_SINE)
		&"glow":
			var glow: Tween = create_tween().set_parallel()
			glow.tween_property(self, ^"_light_energy", 1.7, 0.45)
			glow.tween_property(_vesper_glow, ^"scale", Vector2.ONE * 1.9, 0.45)
			glow.chain().tween_property(self, ^"_light_energy", 0.95, 0.8)
			glow.tween_property(_vesper_glow, ^"scale", Vector2.ONE * 1.3, 0.8)
		&"step":
			_vesper_fading = true
			_hero_sprite.flip_h = false
			_hero_sprite.play(&"run")
			var step_tween: Tween = create_tween()
			step_tween.tween_property(_hero, ^"position:x", HERO_STEP_POS.x, 0.65).set_trans(Tween.TRANS_SINE)
			step_tween.tween_callback(func() -> void:
				if is_instance_valid(_hero_sprite):
					_hero_sprite.play(&"idle")
			)
		&"dim":
			_vesper_fading = true
			var dim: Tween = create_tween().set_parallel()
			dim.tween_property(self, ^"_light_energy", 0.55, 0.6)
			dim.tween_property(_vesper_sprite, ^"modulate:a", 0.58, 0.7)
		&"rise":
			_vesper_fading = false
			var lift: Tween = create_tween().set_parallel()
			lift.tween_property(self, ^"_hover_base", VESPER_HOVER + Vector2(20.0, -45.0), 1.3) \
				.set_trans(Tween.TRANS_SINE)
			lift.tween_property(_vesper_sprite, ^"modulate:a", 0.92, 0.9)
			lift.tween_property(self, ^"_light_energy", 1.45, 0.9)
		&"ascend":
			var warm: Tween = create_tween().set_parallel()
			warm.tween_property(self, ^"_hover_base", VESPER_HOVER + Vector2(45.0, -85.0), 1.4) \
				.set_trans(Tween.TRANS_SINE)
			warm.tween_property(_vesper_glow, ^"scale", Vector2.ONE * 2.1, 1.2)


func _fly_in(t: float) -> void:
	var a: Vector2 = VESPER_ENTER.lerp(VESPER_BEND, t)
	var b: Vector2 = VESPER_BEND.lerp(VESPER_HOVER, t)
	_vesper.position = a.lerp(b, t)


func _apply_blessing_visuals() -> void:
	if Blessings.has(Blessings.Id.BOSS_WEAPON):
		_hero_sprite.sprite_frames = HERO_BLADE_FRAMES
		_boss_body.sprite_frames = BOSS_NO_BLADE_FRAMES


func _start_music() -> void:
	# When play_full_game.gd is running, CampaignSoundtrack manages the music.
	if get_node_or_null(^"/root/CampaignSoundtrack") != null:
		return
	_music_player = AudioStreamPlayer.new()
	_music_player.name = &"EndingMusic"
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	var stream: AudioStreamMP3 = ENDING_MUSIC.duplicate() as AudioStreamMP3
	stream.loop = true
	_music_player.stream = stream
	_music_player.volume_db = -40.0
	add_child(_music_player)
	_music_player.play()
	create_tween().set_ignore_time_scale(true).tween_property(_music_player, ^"volume_db", ENDING_MUSIC_DB, 1.4)


func _finish() -> void:
	if _done:
		return
	_done = true
	if _music_player != null and is_instance_valid(_music_player):
		_music_player.stop()
	finished.emit()
	var flow: Node = get_node_or_null(^"/root/GameFlow")
	if flow != null and flow.has_method(&"advance") and flow.get("current_step") != null:
		flow.call(&"advance")
	elif finished.get_connections().is_empty() and not next_scene_path.is_empty():
		get_tree().change_scene_to_file.call_deferred(next_scene_path)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _build_floor() -> void:
	for x: int in range(-1, 17):
		_floor.set_cell(Vector2i(x, _FLOOR_ROW), 0, _TOP_TILE)
		for y: int in range(_FLOOR_ROW + 1, _FLOOR_ROW + 3):
			_floor.set_cell(Vector2i(x, y), 0, _FILL_TILE)
