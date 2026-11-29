class_name CreditsScreen
extends Control

signal closed
signal finished

## Edit these entries to fill in your team's credits.
const GAME_TITLE: String = "FLASH-BACK"
const SUBTITLE: String = "Choose your blessing."
const FOOTER_TEXT: String = "THANK YOU FOR PLAYING"

const CREDITS_SECTIONS: Array[Dictionary] = [
	{
		"role": "TEAM",
		"names": [
			"BUCKET OF AXOLOTL",
			"Yovo Mihov",
			"Nikola Vasev",
			"Mihail Ninov",
			"Yavor Dochev",
			"Zdravko Anev",
		],
	},
	{
		"role": "LEAD & ARCHITECTURE",
		"names": [
			"Full Team",
		],
	},
	{
		"role": "COMBAT & BOSS",
		"names": [
			"Full Team",
		],
	},
	{
		"role": "LEVEL & ENVIRONMENT",
		"names": [
			"Full Team",
		],
	},
	{
		"role": "NARRATIVE & DIALOGUE",
		"names": [
			"Nikola Vasev",
			"Mihail Ninov",
		],
	},
	{
		"role": "ART",
		"names": [
			"Yovo Mihov",
		],
	},
	{
		"role": "UI, AUDIO & VFX",
		"names": [
			"Full Team",
		],
	},
	{
		"role": "MUSIC & SOUND",
		"names": [
			"Yovo Mihov",
			"Yavor Dochev",
			"Zdravko Anev",
			"Mihail Ninov",
		],
	},
	{
		"role": "Speedrun record holder - 2.26m",
		"names": [
			"Nikola Vasev",
		],
	},
]

@export var auto_scroll: bool = true
@export var scroll_speed: float = 34.0
@export var scroll_start_delay: float = 0.8
## Opened when pressing Back as a standalone scene and nothing is listening to `finished`.
@export_file("*.tscn") var next_scene_path: String = "res://presentation/menu/main_menu.tscn"

@onready var _flash_label: Label = %FlashLabel
@onready var _dash_label: Label = %DashLabel
@onready var _back_label: Label = %BackLabel
@onready var _flash_glow: TextureRect = %FlashGlow
@onready var _back_glow: TextureRect = %BackGlow
@onready var _subtitle_label: Label = %SubtitleLabel
@onready var _scroll_container: ScrollContainer = %ScrollContainer
@onready var _entries_box: VBoxContainer = %EntriesBox
@onready var _back_button: Button = %BackButton

const _ROLE_COLOR: Color = Color(0.62, 0.62, 0.67, 1.0)
const _NAME_COLOR: Color = Color(0.95, 0.95, 0.97, 1.0)
const _FOOTER_COLOR: Color = Color(0.75, 0.75, 0.80, 0.9)
## Same hover glow as the main menu's "Flash" and "Back" title words.
const _TITLE_IDLE_COLOR: Color = Color(0.04, 0.04, 0.05, 1.0)
const _TITLE_HOVER_COLOR: Color = Color(1.0, 1.0, 1.0, 1.0)
const _CREDITS_MUSIC: AudioStreamMP3 = preload("res://assets/music/the_descending_motif.mp3")
const _CREDITS_MUSIC_DB: float = -10.0
## Seconds after the last manual scroll before the credits start rolling again.
const _RESUME_DELAY: float = 2.5

var _scroll_elapsed: float = 0.0
var _scroll_pos: float = 0.0
var _manual_override: bool = false
var _idle_time: float = 0.0
var _closing: bool = false
var _music_player: AudioStreamPlayer


func _ready() -> void:
	var title_parts: PackedStringArray = GAME_TITLE.split("-", false, 1)
	if title_parts.size() == 2:
		_flash_label.text = title_parts[0]
		_back_label.text = title_parts[1]
	_dash_label.visible = title_parts.size() == 2
	_setup_title_hover(_flash_label, _flash_glow)
	_setup_title_hover(_back_label, _back_glow)
	_subtitle_label.text = SUBTITLE
	_subtitle_label.visible = not SUBTITLE.is_empty()
	_populate_credits()

	_back_button.pressed.connect(_on_back_pressed)
	_back_button.mouse_entered.connect(_on_back_mouse_entered)
	visibility_changed.connect(_on_visibility_changed)

	reset_scroll()
	_back_button.grab_focus()
	_start_standalone_music()


func _start_standalone_music() -> void:
	if get_parent() != get_tree().root:
		return
	if get_node_or_null(^"/root/CampaignSoundtrack") != null:
		return
	_music_player = AudioStreamPlayer.new()
	_music_player.name = &"CreditsMusic"
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	var stream: AudioStreamMP3 = _CREDITS_MUSIC.duplicate() as AudioStreamMP3
	stream.loop = true
	_music_player.stream = stream
	_music_player.volume_db = -40.0
	add_child(_music_player)
	_music_player.play()
	create_tween().set_ignore_time_scale(true).tween_property(_music_player, ^"volume_db", _CREDITS_MUSIC_DB, 1.2)


func _setup_title_hover(label: Label, glow: TextureRect) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	glow.modulate.a = 0.0
	label.mouse_entered.connect(_on_title_hover_changed.bind(label, glow, true))
	label.mouse_exited.connect(_on_title_hover_changed.bind(label, glow, false))


func _on_title_hover_changed(label: Label, glow: TextureRect, hovered: bool) -> void:
	var target_alpha: float = 1.0 if hovered else 0.0
	var target_color: Color = _TITLE_HOVER_COLOR if hovered else _TITLE_IDLE_COLOR
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(glow, "modulate:a", target_alpha, 0.18).set_trans(Tween.TRANS_SINE)
	tween.tween_property(label, "theme_override_colors/font_color", target_color, 0.18).set_trans(Tween.TRANS_SINE)


func reset_scroll() -> void:
	_closing = false
	_scroll_elapsed = 0.0
	_scroll_pos = 0.0
	_idle_time = 0.0
	_manual_override = false
	if _scroll_container != null:
		_scroll_container.scroll_vertical = 0


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not auto_scroll:
		return
	var vbar: VScrollBar = _scroll_container.get_v_scroll_bar()
	if vbar == null:
		return
	var max_scroll: float = maxf(0.0, vbar.max_value - vbar.page)
	# The player scrolled by hand (wheel, drag, keys): follow them, then resume rolling.
	if _scroll_container.scroll_vertical != int(roundf(_scroll_pos)):
		_scroll_pos = float(_scroll_container.scroll_vertical)
		_manual_override = true
		_idle_time = 0.0
		return
	if _manual_override:
		_idle_time += delta
		if _idle_time < _RESUME_DELAY:
			return
		_manual_override = false
	_scroll_elapsed += delta
	if _scroll_elapsed < scroll_start_delay or max_scroll <= 0.0:
		return
	if _scroll_pos < max_scroll:
		_scroll_pos = minf(_scroll_pos + scroll_speed * delta, max_scroll)
		_scroll_container.scroll_vertical = int(roundf(_scroll_pos))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_manual_override = true
			_idle_time = 0.0
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("up"):
		_manual_override = true
		_idle_time = 0.0
		_scroll_container.scroll_vertical = maxi(0, _scroll_container.scroll_vertical - 48)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("down"):
		_manual_override = true
		_idle_time = 0.0
		_scroll_container.scroll_vertical += 48
		get_viewport().set_input_as_handled()


func _populate_credits() -> void:
	for child: Node in _entries_box.get_children():
		child.queue_free()

	for section: Dictionary in CREDITS_SECTIONS:
		var block: VBoxContainer = VBoxContainer.new()
		block.alignment = BoxContainer.ALIGNMENT_CENTER
		block.add_theme_constant_override("separation", 6)

		var role_text: String = str(section.get("role", ""))
		if not role_text.is_empty():
			var role_label: Label = Label.new()
			role_label.text = role_text
			role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			role_label.add_theme_color_override("font_color", _ROLE_COLOR)
			role_label.add_theme_font_size_override("font_size", 18)
			block.add_child(role_label)

		var names: Array = section.get("names", []) as Array
		for raw_name: Variant in names:
			var name_label: Label = Label.new()
			name_label.text = str(raw_name)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_label.add_theme_color_override("font_color", _NAME_COLOR)
			name_label.add_theme_font_size_override("font_size", 26)
			block.add_child(name_label)

		_entries_box.add_child(block)

	if not FOOTER_TEXT.is_empty():
		var spacer: Control = Control.new()
		spacer.custom_minimum_size = Vector2(0.0, 24.0)
		_entries_box.add_child(spacer)

		var footer_label: Label = Label.new()
		footer_label.text = FOOTER_TEXT
		footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		footer_label.add_theme_color_override("font_color", _FOOTER_COLOR)
		footer_label.add_theme_font_size_override("font_size", 22)
		_entries_box.add_child(footer_label)


func _on_visibility_changed() -> void:
	if visible:
		reset_scroll()
		if _back_button != null:
			_back_button.grab_focus()


func _on_back_mouse_entered() -> void:
	_back_button.grab_focus()


func _on_back_pressed() -> void:
	if _closing:
		return
	_closing = true
	var is_overlay: bool = get_parent() != get_tree().root
	if is_overlay:
		visible = false
	closed.emit()
	finished.emit()
	if not is_overlay and finished.get_connections().is_empty() and not next_scene_path.is_empty():
		get_tree().change_scene_to_file.call_deferred(next_scene_path)
