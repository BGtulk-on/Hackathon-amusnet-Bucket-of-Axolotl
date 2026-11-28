extends SceneTree
## Standalone playtest entry point while the main GameFlow is being integrated.
## Run with godot --path . --script res://levels/level_2/play_level_2.gd.

const LEVEL_PATH: String = "res://levels/level_2/level_2.tscn"
const BOSS_PATH: String = "res://combat/arena/arena.tscn"


func _initialize() -> void:
	scene_changed.connect(_on_scene_changed)
	_open_scene.call_deferred(LEVEL_PATH)


func _on_scene_changed() -> void:
	if current_scene.scene_file_path == LEVEL_PATH:
		current_scene.connect(&"cleared", _on_level_cleared, CONNECT_ONE_SHOT)


func _on_level_cleared() -> void:
	_open_scene.call_deferred(BOSS_PATH)


func _open_scene(path: String) -> void:
	var result: Error = change_scene_to_file(path)
	if result != OK:
		push_error("Could not open %s (%s)" % [path, error_string(result)])
		quit(result)
