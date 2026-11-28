class_name BlessingMenu
extends CanvasLayer
## Vesper's blessing: shown over the white flash at the end of a level. The butterfly
## flies in and lays out two plain grey cards, then hovers above them; the white
## stays until the player picks one (arrows/A-D + Enter/Space/Jump, or the mouse).
## The choice is stored in Blessings and the level then moves on.
##   await BlessingMenu.ask(self, level_number)

signal chosen(id: int)

const BUTTERFLY_FRAMES: SpriteFrames = preload("res://presentation/menu/butterfly_frames.tres")
const _FONT_NAMES: PackedStringArray = ["Palatino Linotype", "Georgia", "Times New Roman", "serif"]
const _INK: Color = Color(0.22, 0.22, 0.23)
const _CARD: Color = Color(0.2, 0.2, 0.21, 0.96)
const _EDGE: Color = Color(0.62, 0.62, 0.62)
const _EDGE_LIT: Color = Color(0.93, 0.93, 0.93)
const _TEXT: Color = Color(0.85, 0.85, 0.85)

var level: int = 1

var _cards: Array[Button] = []
var _ids: Array[int] = []
var _ready_to_pick: bool = false
var _done: bool = false
var _root: Control
var _butterfly: AnimatedSprite2D
var _hover_center: Vector2
var _time: float = 0.0


## Shows the two blessings for `level` (1-4) and returns once one is chosen.
static func ask(parent: Node, level_number: int) -> void:
	if not Blessings.CHOICES.has(level_number):
		return
	var menu: BlessingMenu = BlessingMenu.new()
	menu.level = level_number
	parent.add_child(menu)
	await menu.chosen
	await menu.fade_away()


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	var font: SystemFont = SystemFont.new()
	font.font_names = _FONT_NAMES

	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	# A pale grey veil over the white, like old paper.
	var veil: ColorRect = ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.86, 0.86, 0.85, 0.0)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(veil)
	create_tween().tween_property(veil, "color:a", 0.6, 0.6)

	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 22)
	_root.add_child(column)

	var heading: VBoxContainer = VBoxContainer.new()
	heading.add_theme_constant_override(&"separation", 4)
	heading.modulate.a = 0.0
	column.add_child(heading)
	heading.add_child(_label("VESPER'S BLESSING", font, 34, _INK))
	heading.add_child(_label("—   ◆   —", font, 16, Color(_INK, 0.6)))
	heading.add_child(_label("choose what you carry", font, 18, Color(_INK, 0.7)))
	create_tween().tween_property(heading, "modulate:a", 1.0, 0.6).set_delay(0.2)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 48)
	column.add_child(row)
	for entry: Array in Blessings.CHOICES[level]:
		var card: Button = _make_card(String(entry[1]), String(entry[2]), font)
		card.pressed.connect(_pick.bind(int(entry[0])))
		card.focus_entered.connect(_on_card_focus.bind(card, true))
		card.focus_exited.connect(_on_card_focus.bind(card, false))
		card.mouse_entered.connect(_on_card_hovered.bind(card))
		card.modulate.a = 0.0
		card.disabled = true
		row.add_child(card)
		_cards.append(card)
		_ids.append(int(entry[0]))
	_cards[0].focus_neighbor_right = _cards[1].get_path()
	_cards[1].focus_neighbor_left = _cards[0].get_path()

	var hint: Label = _label("◂ ▸  choose     ·     enter  accept", font, 14, Color(_INK, 0.55))
	hint.modulate.a = 0.0
	column.add_child(hint)

	_butterfly = AnimatedSprite2D.new()
	_butterfly.sprite_frames = BUTTERFLY_FRAMES
	_butterfly.animation = &"fly"
	_butterfly.scale = Vector2.ONE * 0.3
	_butterfly.play(&"fly")
	add_child(_butterfly)
	_present.call_deferred(hint)


func _process(delta: float) -> void:
	_time += delta
	if _ready_to_pick and not _done:
		var target: Vector2 = _hover_center + Vector2(sin(_time * 1.7) * 14.0, sin(_time * 2.9) * 6.0)
		_butterfly.flip_h = target.x < _butterfly.position.x - 2.0
		_butterfly.position = _butterfly.position.lerp(target, minf(delta * 4.0, 1.0))


## The butterfly flies in along the row and each card appears as she passes it, then
## she settles above them and the cards can be chosen.
func _present(hint: Label) -> void:
	await get_tree().process_frame
	var size: Vector2 = get_viewport().get_visible_rect().size
	var first: Rect2 = _cards[0].get_global_rect()
	var second: Rect2 = _cards[1].get_global_rect()
	var row_y: float = first.position.y - 24.0
	_hover_center = Vector2((first.get_center().x + second.get_center().x) * 0.5, row_y - 40.0)
	_butterfly.position = Vector2(-60.0, row_y + 60.0)
	var path: Array[Vector2] = [
		Vector2(first.get_center().x, row_y), Vector2(second.get_center().x, row_y), _hover_center,
	]
	for index: int in range(path.size()):
		var target: Vector2 = path[index]
		_butterfly.flip_h = target.x < _butterfly.position.x
		var flight: Tween = create_tween()
		var seconds: float = 0.85 if index == 0 else 0.6
		flight.tween_property(_butterfly, "position", target, seconds) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await flight.finished
		if index < _cards.size():
			_lay_card(_cards[index])
	_butterfly.flip_h = false
	create_tween().tween_property(hint, "modulate:a", 1.0, 0.4)
	for card: Button in _cards:
		card.disabled = false
	_ready_to_pick = true
	_cards[0].grab_focus()


func _lay_card(card: Button) -> void:
	card.scale = Vector2.ONE * 0.92
	var lay: Tween = create_tween().set_parallel(true)
	lay.tween_property(card, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	lay.tween_property(card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _unhandled_input(event: InputEvent) -> void:
	if _done or not _ready_to_pick:
		return
	# The game's own keys work too: left/right to move, jump or attack to accept.
	var focused: int = maxi(_cards.find(get_viewport().gui_get_focus_owner()), 0)
	if event.is_action_pressed(&"move_left"):
		_cards[0].grab_focus()
	elif event.is_action_pressed(&"move_right"):
		_cards[1].grab_focus()
	elif event.is_action_pressed(&"jump") or event.is_action_pressed(&"attack"):
		_pick(_ids[focused])
	else:
		return
	get_viewport().set_input_as_handled()


## Fades the menu out; the butterfly flies off (the flash behind carries on).
func fade_away() -> void:
	var fade: Tween = create_tween().set_parallel(true)
	fade.tween_property(_root, "modulate:a", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	fade.tween_property(_butterfly, "position", _butterfly.position + Vector2(220.0, -260.0), 0.5) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	fade.tween_property(_butterfly, "modulate:a", 0.0, 0.5)
	await fade.finished
	queue_free()


func _pick(id: int) -> void:
	if _done or not _ready_to_pick:
		return
	_done = true
	for card: Button in _cards:
		card.disabled = true
	Blessings.choose(id as Blessings.Id)
	var picked: Button = _cards[_ids.find(id)]
	var other: Button = _cards[1 - _ids.find(id)]
	var settle: Tween = create_tween().set_parallel(true)
	settle.tween_property(other, "modulate:a", 0.25, 0.25)
	settle.tween_property(_butterfly, "position", picked.get_global_rect().get_center() - Vector2(0, picked.size.y * 0.5 + 18.0), 0.35) \
		.set_trans(Tween.TRANS_SINE)
	await settle.finished
	await get_tree().create_timer(0.25).timeout
	chosen.emit(id)


func _make_card(title: String, text: String, font: Font) -> Button:
	var card: Button = Button.new()
	card.custom_minimum_size = Vector2(300, 200)
	card.focus_mode = Control.FOCUS_ALL
	card.pivot_offset = Vector2(150, 100)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = _CARD
		box.set_corner_radius_all(0)
		box.set_border_width_all(2)
		box.border_color = _EDGE_LIT if state in [&"hover", &"focus"] else _EDGE
		box.set_content_margin_all(18.0)
		card.add_theme_stylebox_override(state, box)
	# An inner rule a few pixels in: the old double-line frame.
	var inner_frame: Panel = Panel.new()
	inner_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner_frame.offset_left = 6
	inner_frame.offset_top = 6
	inner_frame.offset_right = -6
	inner_frame.offset_bottom = -6
	inner_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rule: StyleBoxFlat = StyleBoxFlat.new()
	rule.draw_center = false
	rule.set_border_width_all(1)
	rule.border_color = Color(_EDGE, 0.5)
	inner_frame.add_theme_stylebox_override(&"panel", rule)
	card.add_child(inner_frame)

	var inner: VBoxContainer = VBoxContainer.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 22
	inner.offset_right = -22
	inner.offset_top = 20
	inner.offset_bottom = -20
	inner.add_theme_constant_override(&"separation", 10)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(inner)
	inner.add_child(_label(title.to_upper(), font, 22, _EDGE_LIT))
	inner.add_child(_label("~", font, 16, Color(_EDGE, 0.8)))
	var body: Label = _label(text, font, 16, _TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(256, 0)
	inner.add_child(body)
	return card


func _on_card_hovered(card: Button) -> void:
	if _ready_to_pick and not _done:
		card.grab_focus()


func _on_card_focus(card: Button, focused: bool) -> void:
	create_tween().tween_property(card, "scale", Vector2.ONE * (1.03 if focused else 1.0), 0.12) \
		.set_trans(Tween.TRANS_SINE)
	if focused and _ready_to_pick and not _done:
		# The butterfly drifts over the card in focus.
		_hover_center.x = card.get_global_rect().get_center().x


func _label(text: String, font: Font, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
