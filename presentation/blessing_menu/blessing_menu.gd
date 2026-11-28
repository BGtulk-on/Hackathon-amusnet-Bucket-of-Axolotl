class_name BlessingMenu
extends CanvasLayer
## Vesper's blessing: shown over the white flash at the end of a level. The white
## stays until the player picks one of the two cards (arrows + Enter/Space/Jump, or
## the mouse); the choice is stored in Blessings and the level then moves on.
##   await BlessingMenu.ask(self, level_number)

signal chosen(id: int)

const _FONT_NAMES: PackedStringArray = ["Palatino Linotype", "Georgia", "Times New Roman", "serif"]
const _INK: Color = Color(0.13, 0.08, 0.2)
const _CARD: Color = Color(0.07, 0.05, 0.11, 0.94)
const _GLOW: Color = Color(0.78, 0.52, 1.0)

var level: int = 1

var _cards: Array[Button] = []
var _ids: Array[int] = []
var _done: bool = false
var _root: Control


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
	_root.modulate.a = 0.0
	add_child(_root)
	# The flash behind is white; a soft lilac mist keeps the cards readable.
	var mist: ColorRect = ColorRect.new()
	mist.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mist.color = Color(0.93, 0.9, 0.98, 0.55)
	mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(mist)

	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 26)
	_root.add_child(column)

	column.add_child(_label("Vesper's Blessing", font, 46, _INK))
	column.add_child(_label("Choose what you carry", font, 20, Color(_INK, 0.7)))

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 40)
	column.add_child(row)
	for entry: Array in Blessings.CHOICES[level]:
		var card: Button = _make_card(entry[1], entry[2], font)
		card.pressed.connect(_pick.bind(int(entry[0])))
		card.focus_entered.connect(_on_card_focus.bind(card, true))
		card.focus_exited.connect(_on_card_focus.bind(card, false))
		card.mouse_entered.connect(card.grab_focus)
		row.add_child(card)
		_cards.append(card)
		_ids.append(int(entry[0]))
	_cards[0].focus_neighbor_right = _cards[1].get_path()
	_cards[1].focus_neighbor_left = _cards[0].get_path()

	column.add_child(_label("Arrows to choose  ·  Enter or Space to accept", font, 15, Color(_INK, 0.55)))
	var appear: Tween = create_tween()
	appear.tween_property(_root, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	_cards[0].grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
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


## Fades the menu out (the flash behind it carries on).
func fade_away() -> void:
	var fade: Tween = create_tween()
	fade.tween_property(_root, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	await fade.finished
	queue_free()


func _pick(id: int) -> void:
	if _done:
		return
	_done = true
	for card: Button in _cards:
		card.disabled = true
	Blessings.choose(id as Blessings.Id)
	var picked: Button = _cards[_ids.find(id)]
	var pulse: Tween = create_tween()
	pulse.tween_property(picked, "scale", Vector2.ONE * 1.06, 0.12).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(picked, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE)
	await pulse.finished
	chosen.emit(id)


func _make_card(title: String, text: String, font: Font) -> Button:
	var card: Button = Button.new()
	card.custom_minimum_size = Vector2(330, 210)
	card.focus_mode = Control.FOCUS_ALL
	card.pivot_offset = Vector2(165, 105)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = _CARD
		box.set_corner_radius_all(10)
		box.set_border_width_all(2)
		box.border_color = Color(_GLOW, 0.35)
		box.shadow_color = Color(_GLOW, 0.0)
		box.shadow_size = 0
		if state in [&"hover", &"focus"]:
			box.border_color = Color(_GLOW, 0.95)
			box.shadow_color = Color(_GLOW, 0.45)
			box.shadow_size = 14
		box.set_content_margin_all(22.0)
		card.add_theme_stylebox_override(state, box)
	var inner: VBoxContainer = VBoxContainer.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 22
	inner.offset_right = -22
	inner.offset_top = 20
	inner.offset_bottom = -20
	inner.add_theme_constant_override(&"separation", 12)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(inner)
	var title_label: Label = _label(title, font, 28, Color(0.95, 0.86, 1.0))
	inner.add_child(title_label)
	var line: ColorRect = ColorRect.new()
	line.custom_minimum_size = Vector2(0, 1)
	line.color = Color(_GLOW, 0.45)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(line)
	var body: Label = _label(text, font, 17, Color(0.86, 0.82, 0.92))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(286, 0)
	inner.add_child(body)
	return card


func _on_card_focus(card: Button, focused: bool) -> void:
	create_tween().tween_property(card, "scale", Vector2.ONE * (1.04 if focused else 1.0), 0.15) \
		.set_trans(Tween.TRANS_SINE)


func _label(text: String, font: Font, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
