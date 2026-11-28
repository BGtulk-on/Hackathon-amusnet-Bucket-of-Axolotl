class_name HeartHud
extends CanvasLayer

const HEART_BASE: Texture2D = preload("res://assets/ui/heart/heart.png")
const HEART_FRAMES: Array[Texture2D] = [
	preload("res://assets/ui/heart/heart_beat_1.png"),
	preload("res://assets/ui/heart/heart_beat_2.png"),
	preload("res://assets/ui/heart/heart_beat_3.png"),
	preload("res://assets/ui/heart/heart_beat_4.png"),
	preload("res://assets/ui/heart/heart_beat_5.png"),
	preload("res://assets/ui/heart/heart_beat_6.png"),
	preload("res://assets/ui/heart/heart_beat_7.png"),
	preload("res://assets/ui/heart/heart_beat_8.png"),
]

## The heart art is 256x256 with wide transparent padding; this crop keeps every beat frame.
const ART_REGION: Rect2 = Rect2(48.0, 42.0, 164.0, 164.0)
const HALO_SCALE: float = 1.22
const HALO_SHADER: String = """
shader_type canvas_item;
void fragment() {
	COLOR = vec4(1.0, 0.9, 0.8, texture(TEXTURE, UV).a * 0.6);
}
"""

const HEARTS: int = 3

@export var heart_count: int = HEARTS
@export var heart_size: Vector2 = Vector2(24.0, 24.0)

## Health is carried from level to level for the whole run (2 points per heart).
## -1 means no run has started (a scene run alone with F6 starts at full health).
static var _carried_hp: int = -1
## The level the player is in, and the health they entered it with: dying and
## retrying the same level restores that, not full health.
static var _level_path: String = ""
static var _entry_hp: int = -1

var _slots: Array[Dictionary] = []
var _frames: Array[Texture2D] = []
var _last_hp: int = -1
var _anim_time: float = 0.0


## Adds the heart HUD and gives the player the run's carried health.
## Pass new_run = true in the first level of the campaign to start at full hearts
## (it also clears the run's blessings). hearts < 0 means the run's current count
## (3, changed by blessings).
static func attach(parent: Node, player: Node, hearts: int = -1, new_run: bool = false) -> HeartHud:
	if new_run:
		_carried_hp = -1
		_level_path = ""
		Blessings.reset()
	if hearts < 0:
		hearts = Blessings.max_hearts()
	var hud: HeartHud = HeartHud.new()
	hud.heart_count = hearts
	parent.add_child(hud)
	var health: Health = player.get_node_or_null(^"Health") as Health if player != null else null
	if health == null:
		return hud
	health.max_health = hearts * 2
	var path: String = parent.scene_file_path
	if path != _level_path or _entry_hp <= 0:
		_level_path = path
		_entry_hp = _carried_hp if _carried_hp > 0 else health.max_health
	health.reset()
	health.current = mini(_entry_hp, health.max_health)
	_carried_hp = health.current
	health.changed.connect(_remember)
	hud.update_hearts(health.current, health.max_health)
	return hud


## Health the run carries into the next fight, or -1 if no run is going.
static func carried_health() -> int:
	return _carried_hp


## A blessing adds (or takes) whole hearts: the carried health changes with it, so the
## next level starts with them. Never drops below half a heart.
static func change_carried_hearts(hearts: int) -> void:
	if _carried_hp < 0:
		_carried_hp = Blessings.max_hearts() * 2
		return
	_carried_hp = maxi(1, _carried_hp + hearts * 2)


static func _remember(current: int, _maximum: int) -> void:
	if current > 0:
		_carried_hp = current


func _ready() -> void:
	layer = 5
	_build_slots()
	var events: Node = get_node_or_null("/root/Events")
	if events != null and events.has_signal(&"player_health_changed"):
		events.connect(&"player_health_changed", update_hearts)


static func _cropped(tex: Texture2D) -> Texture2D:
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = ART_REGION
	return atlas


func _build_slots() -> void:
	_slots.clear()
	_frames.clear()
	for frame: Texture2D in HEART_FRAMES:
		_frames.append(_cropped(frame))
	var base: Texture2D = _cropped(HEART_BASE)
	var halo_shader: Shader = Shader.new()
	halo_shader.code = HALO_SHADER
	var halo_mat: ShaderMaterial = ShaderMaterial.new()
	halo_mat.shader = halo_shader

	var row: HBoxContainer = HBoxContainer.new()
	row.position = Vector2(17.0, 17.0)
	row.add_theme_constant_override(&"separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

	for _i: int in range(heart_count):
		var slot: Control = Control.new()
		slot.custom_minimum_size = heart_size
		slot.size = heart_size
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE

		# Light halo: the black outline of the art vanishes on dark levels without it.
		var halo: TextureRect = TextureRect.new()
		halo.texture = base
		halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		halo.size = heart_size * HALO_SCALE
		halo.position = -heart_size * (HALO_SCALE - 1.0) * 0.5
		halo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		halo.material = halo_mat
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(halo)

		var empty: TextureRect = TextureRect.new()
		empty.texture = base
		empty.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		empty.size = heart_size
		empty.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		empty.modulate = Color(0.38, 0.33, 0.42, 1.0)
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(empty)

		var fill_clip: Control = Control.new()
		fill_clip.clip_contents = true
		fill_clip.size = heart_size
		fill_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(fill_clip)

		var fill: TextureRect = TextureRect.new()
		fill.texture = _frames[0]
		fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fill.size = heart_size
		fill.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fill_clip.add_child(fill)

		row.add_child(slot)
		_slots.append({
			"slot": slot,
			"clip": fill_clip,
			"fill": fill,
			"last_slot_hp": 2,
		})


func _process(delta: float) -> void:
	if _slots.is_empty():
		return
	_anim_time += delta
	var frame_idx: int = int(_anim_time * 8.0) % _frames.size()
	var tex: Texture2D = _frames[frame_idx]
	for entry: Dictionary in _slots:
		var fill: TextureRect = entry["fill"] as TextureRect
		if fill != null:
			fill.texture = tex


func update_hearts(current_hp: int, _max_hp: int) -> void:
	var took_damage: bool = _last_hp >= 0 and current_hp < _last_hp
	_last_hp = current_hp
	for i: int in range(_slots.size()):
		var entry: Dictionary = _slots[i]
		var slot_hp: int = clampi(current_hp - i * 2, 0, 2)
		var prev_slot_hp: int = int(entry["last_slot_hp"])
		entry["last_slot_hp"] = slot_hp

		var clip: Control = entry["clip"] as Control
		var fill: TextureRect = entry["fill"] as TextureRect
		var slot: Control = entry["slot"] as Control
		if slot_hp >= 2:
			clip.visible = true
			clip.size.x = heart_size.x
		elif slot_hp == 1:
			clip.visible = true
			clip.size.x = heart_size.x * 0.5
		else:
			clip.visible = false

		if took_damage and slot_hp < prev_slot_hp and slot != null:
			fill.modulate = Color(1.8, 0.55, 0.65, 1.0)
			slot.position.y = -4.0
			var tween: Tween = create_tween().set_parallel(true)
			tween.tween_property(fill, "modulate", Color.WHITE, 0.24).set_trans(Tween.TRANS_SINE)
			tween.tween_property(slot, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
