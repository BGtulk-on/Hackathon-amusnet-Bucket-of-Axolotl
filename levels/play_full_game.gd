extends SceneTree
## Play the whole game before GameFlow is integrated:
## menu -> Eclipse kills the hero (boss intro) -> Vesper explains and sends him back
## in time (meeting) -> the four rooms -> Cataclysm. A white flashback plays between
## the cutscenes and after every room.
## Run with godot --path . --script res://levels/play_full_game.gd.

const MENU: String = "res://presentation/menu/main_menu.tscn"
const BOSS_INTRO: String = "res://narrative/cutscenes/boss_intro.tscn"
const MEETING: String = "res://narrative/cutscenes/butterfly_meeting.tscn"
## The playable Eclipse prologue; not part of this run any more (see BOSS_INTRO).
const ECLIPSE: String = "res://combat/arena/eclipse_prologue.tscn"
const CATACLYSM: String = "res://combat/arena/cataclysm.tscn"
const BOSS_ENDING: String = "res://narrative/cutscenes/boss_ending.tscn"
const CREDITS: String = "res://presentation/ending/credits.tscn"
const BLESSING_ALTAR: Script = preload("res://levels/room_1/blessing_altar.gd")
const ROOMS: Array[String] = [
	"res://levels/room_1/room_1.tscn",
	"res://levels/level_2/level_2.tscn",
	"res://levels/level_3/level_3.tscn",
	"res://levels/room_4/parkour_level_4.tscn",
]

var _won_opening_trial: bool = false
var _soundtrack: CampaignSoundtrack
var _flash: WhiteFlash


func _initialize() -> void:
	scene_changed.connect(_on_scene_changed)
	_start.call_deferred()


func _start() -> void:
	_soundtrack = CampaignSoundtrack.new()
	root.add_child(_soundtrack)
	_flash = WhiteFlash.new()
	root.add_child(_flash)
	_open_scene(MENU)


func _on_scene_changed() -> void:
	var path: String = current_scene.scene_file_path
	if path == ROOMS[1] or path == ROOMS[2] or path == ROOMS[3]:
		_soundtrack.stop_music(0.5)
	else:
		_soundtrack.play_cue(_cue_for_scene(path))
	if _flash.is_covering():
		_flash.flash_out()
	if path == MENU:
		# The menu opens BOSS_INTRO itself (its next_scene_path) after its white flash.
		current_scene.connect(&"new_game_requested", _start_new_run, CONNECT_ONE_SHOT)
	elif path == BOSS_INTRO:
		current_scene.connect(&"finished", _queue_scene.bind(MEETING), CONNECT_ONE_SHOT)
	elif path == MEETING:
		current_scene.connect(&"finished", _enter_white.bind(ROOMS[0]), CONNECT_ONE_SHOT)
	elif path == ECLIPSE:
		CaveRoomEffects.add_stage_overlay(current_scene)
		current_scene.connect(&"opening_trial_ended", _on_opening_trial_ended, CONNECT_ONE_SHOT)
	elif path == CATACLYSM:
		CaveRoomEffects.add_stage_overlay(current_scene)
		current_scene.add_to_group(&"campaign_arena")
		current_scene.connect(&"victory", _flash_to.bind(BOSS_ENDING), CONNECT_ONE_SHOT)
		for picker: Node in get_nodes_in_group(&"arena_difficulty_picker"):
			(picker as Control).hide()
	elif path == BOSS_ENDING:
		current_scene.connect(&"finished", _queue_scene.bind(CREDITS), CONNECT_ONE_SHOT)
	elif path == CREDITS:
		current_scene.connect(&"finished", _flash_to.bind(MENU), CONNECT_ONE_SHOT)
	else:
		var index: int = ROOMS.find(path)
		if index >= 0:
			var next_path: String = ROOMS[index + 1] if index < ROOMS.size() - 1 else CATACLYSM
			var cleared_signal: StringName = &"goal_reached" if index == 0 else &"cleared"
			current_scene.connect(cleared_signal, _flash_to.bind(next_path), CONNECT_ONE_SHOT)
			if index == 0 and _won_opening_trial:
				var altar: Node2D = BLESSING_ALTAR.new()
				altar.position = Vector2(268, 768)
				current_scene.add_child(altar)


func _cue_for_scene(path: String) -> CampaignSoundtrack.Cue:
	if path == ECLIPSE or path == CATACLYSM or path == BOSS_INTRO:
		return CampaignSoundtrack.Cue.RITUAL_BELL
	# Room 1 uses the shared theme; Levels 2, 3 and 4 play their own tracks.
	return CampaignSoundtrack.Cue.DESCENDING_MOTIF


func _start_new_run() -> void:
	_won_opening_trial = false
	Blessings.reset()


func _on_opening_trial_ended(won: bool) -> void:
	_won_opening_trial = won
	_flash_to(ROOMS[0])


## White flashback after a room: the white spreads, the next scene loads under it,
## then the white fades away (in _on_scene_changed).
func _flash_to(path: String) -> void:
	await _flash.flash_in()
	_queue_scene(path)


## For cutscenes that already end in white: keep the screen white while loading.
func _enter_white(path: String) -> void:
	_flash.cover()
	_queue_scene(path)


func _queue_scene(path: String) -> void:
	_open_scene.call_deferred(path)


func _open_scene(path: String) -> void:
	var result: Error = change_scene_to_file(path)
	if result != OK:
		push_error("Could not open %s (%s)" % [path, error_string(result)])
		quit(result)
