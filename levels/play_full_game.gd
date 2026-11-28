extends SceneTree
## Play Eclipse, the four rooms, and Cataclysm before GameFlow is integrated.
## Story cutscenes lead into the Eclipse prologue and out of it into Room 1.
## Run with godot --path . --script res://levels/play_full_game.gd.

const MENU: String = "res://presentation/menu/main_menu.tscn"
const ECLIPSE: String = "res://combat/arena/eclipse_prologue.tscn"
const CATACLYSM: String = "res://combat/arena/cataclysm.tscn"
const CUTSCENE: PackedScene = preload("res://presentation/cutscene/cutscene.tscn")
const BLESSING_ALTAR: Script = preload("res://levels/room_1/blessing_altar.gd")
const ROOMS: Array[String] = [
	"res://levels/room_1/room_1.tscn",
	"res://levels/level_2/level_2.tscn",
	"res://levels/level_3/level_3.tscn",
	"res://levels/parkour/parkour_level_4.tscn",
]

var _won_opening_trial: bool = false
var _soundtrack: CampaignSoundtrack
var _after_cutscene: String = ""


func _initialize() -> void:
	scene_changed.connect(_on_scene_changed)
	_start.call_deferred()


func _start() -> void:
	_soundtrack = CampaignSoundtrack.new()
	root.add_child(_soundtrack)
	_open_scene(MENU)


func _on_scene_changed() -> void:
	var path: String = current_scene.scene_file_path
	_soundtrack.play_cue(_cue_for_scene(path))
	if path == MENU:
		current_scene.connect(&"new_game_requested", _start_new_run, CONNECT_ONE_SHOT)
		# Let the menu's butterfly and white flash finish; the cutscene fades in from white.
		current_scene.connect(&"intro_flashback_finished",
			_play_cutscene.bind(&"awakening", ECLIPSE), CONNECT_ONE_SHOT)
	elif path == CUTSCENE.resource_path:
		current_scene.connect(&"finished", _queue_scene.bind(_after_cutscene), CONNECT_ONE_SHOT)
	elif path == ECLIPSE:
		CaveRoomEffects.add_stage_overlay(current_scene)
		current_scene.connect(&"opening_trial_ended", _on_opening_trial_ended, CONNECT_ONE_SHOT)
	elif path == CATACLYSM:
		CaveRoomEffects.add_stage_overlay(current_scene)
		current_scene.add_to_group(&"campaign_arena")
		for picker: Node in get_nodes_in_group(&"arena_difficulty_picker"):
			(picker as Control).hide()
	else:
		var index: int = ROOMS.find(path)
		if index >= 0:
			var next_path: String = ROOMS[index + 1] if index < ROOMS.size() - 1 else CATACLYSM
			var cleared_signal: StringName = &"goal_reached" if index == 0 else &"cleared"
			current_scene.connect(cleared_signal, _queue_scene.bind(next_path), CONNECT_ONE_SHOT)
			if index == 0 and _won_opening_trial:
				var altar: Node2D = BLESSING_ALTAR.new()
				altar.position = Vector2(268, 768)
				current_scene.add_child(altar)


func _cue_for_scene(path: String) -> CampaignSoundtrack.Cue:
	if path == ECLIPSE or path == CATACLYSM:
		return CampaignSoundtrack.Cue.RITUAL_BELL
	if path == ROOMS[1]:
		return CampaignSoundtrack.Cue.THREE_NOTE_DESCENT
	if path == ROOMS[2]:
		return CampaignSoundtrack.Cue.STALACTITE_PULSE
	return CampaignSoundtrack.Cue.DESCENDING_MOTIF


func _start_new_run() -> void:
	_won_opening_trial = false


func _on_opening_trial_ended(won: bool) -> void:
	_won_opening_trial = won
	_play_cutscene(&"trial_won" if won else &"trial_lost", ROOMS[0])


## Shows a story cutscene, then opens next_path when it finishes or is skipped.
func _play_cutscene(sequence: StringName, next_path: String) -> void:
	_after_cutscene = next_path
	_open_cutscene.call_deferred(sequence)


func _open_cutscene(sequence: StringName) -> void:
	var cutscene: Cutscene = CUTSCENE.instantiate() as Cutscene
	cutscene.sequence = sequence
	var result: Error = change_scene_to_node(cutscene)
	if result != OK:
		push_error("Could not open the %s cutscene (%s)" % [sequence, error_string(result)])
		_queue_scene(_after_cutscene)


func _queue_scene(path: String) -> void:
	_open_scene.call_deferred(path)


func _open_scene(path: String) -> void:
	var result: Error = change_scene_to_file(path)
	if result != OK:
		push_error("Could not open %s (%s)" % [path, error_string(result)])
		quit(result)
