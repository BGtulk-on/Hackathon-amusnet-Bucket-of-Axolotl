class_name CaveRoomEffects
extends RefCounted

const STAGE_OVERLAY: PackedScene = preload("res://presentation/environment/stage_overlay.tscn")
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"jump", &"dash", &"attack", &"attack_down"]
const LABELS: Array[String] = ["Left", "Right", "Jump", "Dash", "Strike", "Down Slash"]
const ARROW_GLYPHS: Dictionary[int, String] = {
	KEY_UP: "↑",
	KEY_LEFT: "←",
	KEY_RIGHT: "→",
}


static func add_ambient_light(room: Node2D) -> void:
	var darkness: CanvasModulate = CanvasModulate.new()
	darkness.name = &"DarknessModulate"
	darkness.color = Color("#525367")
	room.add_child(darkness)


static func add_stage_overlay(stage: Node) -> void:
	if stage.get_node_or_null(^"StageOverlay") != null:
		return
	stage.add_child(STAGE_OVERLAY.instantiate())


static func keep_lit(item: CanvasItem) -> void:
	var emissive: CanvasItemMaterial = CanvasItemMaterial.new()
	emissive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	item.material = emissive


static func bindings(action: StringName) -> String:
	var keys: PackedStringArray = []
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key: InputEventKey = event as InputEventKey
			var code: int = key.keycode if key.keycode != 0 else key.physical_keycode
			keys.append(ARROW_GLYPHS.get(code, OS.get_keycode_string(code)))
	return " / ".join(keys) if not keys.is_empty() else String(action)


static func add_controls(parent: CanvasLayer) -> void:
	var center: CenterContainer = CenterContainer.new()
	center.position = Vector2(0, 657)
	center.size = Vector2(1280, 42)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 17)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(row)
	var stone: StyleBoxFlat = StyleBoxFlat.new()
	stone.bg_color = Color("#191b23")
	stone.border_color = Color("#686974")
	stone.set_border_width_all(1)
	stone.set_corner_radius_all(3)
	stone.content_margin_left = 7.0
	stone.content_margin_right = 7.0
	stone.content_margin_top = 3.0
	stone.content_margin_bottom = 3.0
	for index: int in range(ACTIONS.size()):
		var pair: HBoxContainer = HBoxContainer.new()
		pair.add_theme_constant_override(&"separation", 6)
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pair)
		var key: Label = Label.new()
		key.text = bindings(ACTIONS[index])
		key.add_theme_stylebox_override(&"normal", stone)
		key.add_theme_font_size_override(&"font_size", 12)
		pair.add_child(key)
		var title: Label = Label.new()
		title.text = LABELS[index]
		title.add_theme_font_size_override(&"font_size", 13)
		pair.add_child(title)
