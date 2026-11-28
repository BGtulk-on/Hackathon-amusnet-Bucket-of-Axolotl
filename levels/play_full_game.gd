extends SceneTree
## Play Eclipse, the three rooms, and Cataclysm before GameFlow is integrated.
## Run with godot --path . --script res://levels/play_full_game.gd.

const MENU: String = "res://presentation/menu/main_menu.tscn"
const ECLIPSE: String = "res://combat/arena/arena.tscn"
const CATACLYSM: String = "res://combat/arena/cataclysm.tscn"
const ROOMS: Array[String] = [
	"res://levels/room_1/room_1.tscn",
	"res://levels/level_2/level_2.tscn",
	"res://levels/level_3/level_3.tscn",
]


func _initialize() -> void:
	scene_changed.connect(_on_scene_changed)
	_start.call_deferred()


func _start() -> void:
	root.get_node("Events").connect(&"boss_defeated", _on_boss_defeated)
	_open_scene(MENU)


func _on_scene_changed() -> void:
	var path: String = current_scene.scene_file_path
	if path == MENU:
		current_scene.connect(&"new_game_requested", _queue_scene.bind(ECLIPSE), CONNECT_ONE_SHOT)
	elif path == ECLIPSE or path == CATACLYSM:
		current_scene.add_to_group(&"campaign_arena")
		for picker: Node in get_nodes_in_group(&"arena_difficulty_picker"):
			(picker as Control).hide()
	else:
		var index: int = ROOMS.find(path)
		if index >= 0:
			var next_path: String = ROOMS[index + 1] if index < ROOMS.size() - 1 else CATACLYSM
			var cleared_signal: StringName = &"goal_reached" if index == 0 else &"cleared"
			current_scene.connect(cleared_signal, _queue_scene.bind(next_path), CONNECT_ONE_SHOT)


func _on_boss_defeated() -> void:
	if current_scene == null or current_scene.scene_file_path != ECLIPSE:
		return
	var completed: Node = current_scene
	await create_timer(1.0).timeout
	if is_instance_valid(completed) and current_scene == completed:
		_queue_scene(ROOMS[0])


func _queue_scene(path: String) -> void:
	_open_scene.call_deferred(path)


func _open_scene(path: String) -> void:
	var result: Error = change_scene_to_file(path)
	if result != OK:
		push_error("Could not open %s (%s)" % [path, error_string(result)])
		quit(result)
