extends Node2D

const STONE: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/isolated_stone_block.png")


func _ready() -> void:
	name = &"BlessingAltar"
	CaveRoomEffects.keep_lit(self)
	var slot: Marker2D = Marker2D.new()
	slot.name = &"BuffSlot"
	slot.position = Vector2(0, -53)
	add_child(slot)
	var caption: Label = Label.new()
	caption.position = Vector2(-85, -90)
	caption.size = Vector2(170, 26)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.text = "Blessing altar"
	caption.add_theme_color_override(&"font_color", Color("#d5bc90"))
	caption.use_parent_material = true
	add_child(caption)


func _draw() -> void:
	var light: Vector2 = Vector2(0, -53)
	draw_circle(light, 37.0, Color("#e2bd77", 0.07), true, -1.0, true)
	draw_circle(light, 23.0, Color("#e2bd77", 0.10), true, -1.0, true)
	draw_arc(light, 15.0, 0.0, TAU, 30, Color("#d5bc90", 0.70), 1.6, true)
	draw_texture_rect(STONE, Rect2(-24, -35, 48, 35), false, Color("#a39682"))
