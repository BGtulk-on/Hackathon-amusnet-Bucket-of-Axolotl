class_name LevelMusic
extends Node
## Plays a level's music track with a fade-in on start, crossfade looping at the
## end of the track, and a fade-out when the player wins or dies.

const SILENT_DB: float = -60.0
const FADE_START_DB: float = -40.0

var target_db: float = -8.0
var fade_in_seconds: float = 1.0
var loop_fade_seconds: float = 1.5

var _track_length: float = 0.0
var _players: Array[AudioStreamPlayer] = []
var _active_index: int = -1
var _tween: Tween
var _stopping: bool = false


static func play_for(parent: Node, track: AudioStreamMP3, music_name: StringName = &"LevelMusic",
		volume_db: float = -8.0, fade_in: float = 1.0, loop_fade: float = 1.5) -> LevelMusic:
	var controller: LevelMusic = LevelMusic.new()
	controller.name = music_name
	controller.target_db = volume_db
	controller.fade_in_seconds = fade_in
	controller.loop_fade_seconds = loop_fade
	parent.add_child(controller)
	controller.start(track)
	return controller


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for index: int in range(2):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "Channel%d" % (index + 1)
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.finished.connect(_on_player_finished.bind(index))
		add_child(player)
		_players.append(player)


func start(track: AudioStreamMP3) -> void:
	if track == null:
		return
	var soundtrack: Node = get_node_or_null("/root/CampaignSoundtrack")
	if soundtrack != null and soundtrack.has_method(&"stop_music"):
		soundtrack.call(&"stop_music", 0.5)
	_stopping = false
	for player: AudioStreamPlayer in _players:
		player.stop()
		var stream: AudioStreamMP3 = track.duplicate() as AudioStreamMP3
		stream.loop = false
		player.stream = stream
	_track_length = _players[0].stream.get_length()
	_active_index = 0
	var active: AudioStreamPlayer = _players[_active_index]
	active.volume_db = FADE_START_DB
	active.play(0.0)
	_kill_tween()
	_tween = create_tween().set_ignore_time_scale(true)
	_tween.tween_property(active, "volume_db", target_db, fade_in_seconds)


func stop_music(fade_duration: float = 1.0) -> void:
	_stopping = true
	_kill_tween()
	var playing: Array[AudioStreamPlayer] = []
	for player: AudioStreamPlayer in _players:
		if player.playing:
			playing.append(player)
	if playing.is_empty():
		return
	if fade_duration <= 0.0:
		for player: AudioStreamPlayer in playing:
			player.stop()
		return
	_tween = create_tween().set_parallel(true).set_ignore_time_scale(true)
	for player: AudioStreamPlayer in playing:
		_tween.tween_property(player, "volume_db", SILENT_DB, fade_duration)
	_tween.chain().tween_callback(func() -> void:
		for player: AudioStreamPlayer in playing:
			player.stop()
	)


func _process(_delta: float) -> void:
	if _stopping or _active_index < 0 or _track_length <= 0.0:
		return
	var active: AudioStreamPlayer = _players[_active_index]
	if not active.playing:
		return
	var fade: float = minf(loop_fade_seconds, _track_length * 0.25)
	if fade > 0.0 and active.get_playback_position() >= _track_length - fade:
		_crossfade_to_loop(fade)


func _crossfade_to_loop(fade: float) -> void:
	var previous: AudioStreamPlayer = _players[_active_index]
	_active_index = 1 - _active_index
	var next_player: AudioStreamPlayer = _players[_active_index]
	_kill_tween()
	next_player.stop()
	next_player.volume_db = FADE_START_DB
	next_player.play(0.0)
	_tween = create_tween().set_parallel(true).set_ignore_time_scale(true)
	_tween.tween_property(next_player, "volume_db", target_db, fade)
	_tween.tween_property(previous, "volume_db", SILENT_DB, fade)
	_tween.chain().tween_callback(previous.stop)


func _on_player_finished(index: int) -> void:
	if _stopping or index != _active_index:
		return
	_active_index = 1 - _active_index
	var next_player: AudioStreamPlayer = _players[_active_index]
	_kill_tween()
	next_player.volume_db = FADE_START_DB
	next_player.play(0.0)
	_tween = create_tween().set_ignore_time_scale(true)
	_tween.tween_property(next_player, "volume_db", target_db, fade_in_seconds)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
