class_name CampaignSoundtrack
extends Node

enum Cue { DESCENDING_MOTIF, RITUAL_BELL, THREE_NOTE_DESCENT, STALACTITE_PULSE }

const TRACKS: Array[AudioStreamMP3] = [
	preload("res://assets/music/the_descending_motif.mp3"),
	preload("res://assets/music/ritual_bell_strike.mp3"),
	preload("res://assets/music/three_note_descent.mp3"),
	preload("res://assets/music/stalactite_pulse.mp3"),
]
# Match perceived loudness while leaving room for combat sounds.
const TRACK_GAIN_DB: Array[float] = [-9.2, -11.2, -11.0, -10.5]
const FADE_DURATION: float = 0.85
const SILENT_DB: float = -60.0

var _players: Array[AudioStreamPlayer] = []
var _active: AudioStreamPlayer
var _transition: Tween


func _ready() -> void:
	name = &"CampaignSoundtrack"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for index: int in range(2):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "Channel%d" % (index + 1)
		add_child(player)
		_players.append(player)


func play_cue(cue: Cue) -> void:
	var track: AudioStreamMP3 = TRACKS[cue]
	if _active != null and _active.stream == track and _active.playing:
		return
	if _transition != null:
		_transition.kill()
	var previous: AudioStreamPlayer = _active
	_active = _players[1] if previous == _players[0] else _players[0]
	_active.stop()
	_active.stream = track
	_active.volume_db = SILENT_DB
	_active.play()

	_transition = create_tween().set_parallel(true).set_ignore_time_scale(true)
	_transition.tween_method(_set_linear_gain.bind(_active), 0.0,
		db_to_linear(TRACK_GAIN_DB[cue]), FADE_DURATION)
	if previous != null and previous.playing:
		_transition.tween_method(_set_linear_gain.bind(previous),
			db_to_linear(previous.volume_db), 0.0, FADE_DURATION)
		_transition.chain().tween_callback(previous.stop)


func stop_music(fade_duration: float = FADE_DURATION) -> void:
	if _transition != null:
		_transition.kill()
	if _active == null or not _active.playing:
		return
	var current: AudioStreamPlayer = _active
	_active = null
	if fade_duration <= 0.0:
		current.stop()
		return
	_transition = create_tween().set_ignore_time_scale(true)
	_transition.tween_method(_set_linear_gain.bind(current),
		db_to_linear(current.volume_db), 0.0, fade_duration)
	_transition.tween_callback(current.stop)


func _set_linear_gain(gain: float, player: AudioStreamPlayer) -> void:
	player.volume_db = maxf(SILENT_DB, linear_to_db(maxf(0.0001, gain)))
