extends SceneTree
## Play the available rooms and Eclipse in sequence before GameFlow is integrated.
## Run with godot --path . --script res://levels/play_full_game.gd.

const SCENES: Array[String] = [
	"res://presentation/menu/main_menu.tscn",
	"res://levels/room_1/room_1.tscn",
	"res://levels/level_2/level_2.tscn",
	"res://levels/level_3/level_3.tscn",
	"res://combat/arena/arena.tscn",
]
const ADVANCE_SIGNALS: Array[StringName] = [
	&"new_game_requested", &"goal_reached", &"cleared", &"cleared",
]


func _initialize() -> void:
	scene_changed.connect(_on_scene_changed)
	_open_scene.call_deferred(SCENES[0])


func _on_scene_changed() -> void:
	var index: int = SCENES.find(current_scene.scene_file_path)
	if index >= 0 and index < ADVANCE_SIGNALS.size():
		current_scene.connect(ADVANCE_SIGNALS[index],
			_queue_scene.bind(SCENES[index + 1]), CONNECT_ONE_SHOT)


func _queue_scene(path: String) -> void:
	_open_scene.call_deferred(path)


func _open_scene(path: String) -> void:
	var result: Error = change_scene_to_file(path)
	if result != OK:
		push_error("Could not open %s (%s)" % [path, error_string(result)])
		quit(result)
