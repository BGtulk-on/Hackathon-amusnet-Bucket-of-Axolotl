extends Node2D

signal opening_trial_ended(won: bool)
signal victory

enum Difficulty { ECLIPSE, CATACLYSM }

const FLASHBACK_SHADER: Shader = preload("res://combat/arena/flashback.gdshader")
const BOSS_MUSIC: AudioStreamMP3 = preload("res://assets/music/boss.mp3")
const BOSS_MUSIC_DB: float = -8.0
const TRIAL_DIRECT_DAMAGE_SCALE: float = 0.5
const PRACTICE_PLAYER: Script = preload("res://combat/arena/practice_player.gd")
const PRACTICE_ENEMY: PackedScene = preload("res://combat/enemy/ash_crawler.tscn")
const BOSS_RESCUE_SCENE_PATH: String = "res://combat/arena/boss_rescue.tscn"
const COLLAPSE_WARNING: float = 1.20
const CaveRoof = preload("res://levels/level_3/cave_roof.gd")
const CEILING_Y: float = 30.0
const CEILING_CELL: int = 60
const CEILING_COLS: int = 32

@export var difficulty: Difficulty = Difficulty.CATACLYSM
@export var cinematic_intro: bool = true
@export var opening_trial: bool = false
@export var boss_scene: PackedScene
@export var player_scene: PackedScene = preload("res://core/player/player.tscn")
@export var boss_health: int = 48
@export var challenge_mode: bool = true
@export var has_spear: bool = false
@export var practice_enemy: bool = false
## Scene opened after defeating the boss when nothing is listening to `victory`.
@export_file("*.tscn") var victory_scene_path: String = ""
## The size the Layout node is authored at. It is scaled to fill the canvas: 1920x1080 in Eclipse
## and Cataclysm, 1280x720 in standard practice.
@export var layout_size: Vector2 = Vector2(1920, 1080)

var _boss: Eclipse
var _player: Node2D
var _enemy: Node2D
var _heart_hud: HeartHud
var _last_player_hp: int = -1
var _finished: bool = false
var _waiting_for_boss_trigger: bool = false
var _layout_scale: float = 1.0
# Layout units to canvas pixels (1.0 for a 1920x1080 layout in the challenge modes).
var _layout_fit: Vector2 = Vector2.ONE
var _previous_canvas: Vector2i
# Ledges, floor sections and lifts of this mode, in tree order; Cataclysm nulls broken ones.
var _island_bodies: Array[ArenaLedge] = []
var _floor_bodies: Array[FloorSection] = []
var _remaining_islands: Array[int] = []
var _remaining_floor: Array[int] = []
var _marked_island: int = -1
var _marked_floor: int = -1
var _collapse_timer: float = 4.0
var _collapse_warning: bool = false
var _lifts: Array[ChamberLift] = []
var _debris: Array[Rect2] = []
var _debris_time: float = 0.0
# Floor torn out by Eclipse's Tile Steal stays gone for the fight; each gap kills on entry.
var _pits: Array[Area2D] = []

# Terrain parent: Layout when the scene has one (authored in 1280x720 and scaled up in challenge
# modes), otherwise the arena itself (authored directly at the canvas size).
var _layout: Node2D
var _backdrop: TextureRect
var _camera: Camera2D
var _base_camera_zoom: Vector2 = Vector2.ONE
var _shake_strength: float = 0.0
var _shake_duration: float = 0.0
var _shake_time_left: float = 0.0
var _shake_last_usec: int = 0
var _boss_music_player: AudioStreamPlayer
var _boss_music_tween: Tween


func _ready() -> void:
	if difficulty == Difficulty.CATACLYSM:
		challenge_mode = true
	_layout_scale = 1.5 if challenge_mode else 1.0
	if challenge_mode:
		_previous_canvas = get_window().content_scale_size
		get_window().content_scale_size = Vector2i(1920, 1080)
	var canvas: Vector2 = Vector2(1920, 1080) if challenge_mode else Vector2(1280, 720)
	_layout_fit = canvas / layout_size
	_layout = get_node_or_null("Layout") as Node2D
	if _layout != null:
		_layout.scale = _layout_fit
	else:
		_layout = self
	_backdrop = find_child("Backdrop", true, false) as TextureRect
	_setup_camera()
	_setup_backdrop()
	_setup_terrain()
	_setup_hud()
	_player = player_scene.instantiate() as Node2D if player_scene != null else PRACTICE_PLAYER.new()
	_player.position = _spawn_position()
	if _player is Player:
		_setup_ori(_player as Player)
	elif player_scene == null:
		_player.set(&"movement_scale", _layout_scale)
		_player.scale = Vector2.ONE * _layout_scale
	_player.connect(&"health_changed", _on_player_health)
	_player.connect(&"died", _on_player_died)
	add_child(_player)
	if _player is ArenaOri:
		var hp: Health = _player.get_node("Health")
		# The campaign carries the player's hearts from the levels into the final fight,
		# with a floor of 4 so a single 2-damage boss attack is never an instant kill.
		if not opening_trial and HeartHud.carried_health() > 0:
			hp.current = clampi(HeartHud.carried_health(), 4, hp.max_health)
		_on_player_health(hp.current, hp.max_health)

	_boss = boss_scene.instantiate() as Eclipse
	_place_boss()
	_boss.challenge_mode = challenge_mode
	_boss.cataclysm = difficulty == Difficulty.CATACLYSM
	_boss.can_steal_at = _can_steal_floor_at
	if opening_trial:
		_boss.direct_damage_scale = TRIAL_DIRECT_DAMAGE_SCALE
	_boss.start_automatically = false
	_boss.died.connect(_on_boss_died)
	_boss.phase_changed.connect(_on_phase_changed)
	_boss.floor_stolen.connect(_on_floor_stolen)
	_apply_consequences()
	add_child(_boss)
	if cinematic_intro:
		_waiting_for_boss_trigger = true
	else:
		_boss.start_intro()
	_setup_ceiling_spikes()

	if practice_enemy:
		_enemy = PRACTICE_ENEMY.instantiate() as Node2D
		_enemy.position = _layout_point(Vector2(1530, 900))
		add_child(_enemy)
	CaveRoomEffects.add_stage_overlay(self)


func _setup_ceiling_spikes() -> void:
	var occupied: Dictionary[Vector2i, bool] = {}
	for col: int in range(CEILING_COLS):
		occupied[Vector2i(col, 0)] = true
	var traps: Array[Vector3] = []
	var roof: CaveRoof = CaveRoof.new()
	roof.name = &"CaveRoof"
	roof.position = Vector2(0.0, CEILING_Y - float(CEILING_CELL))
	roof.z_index = -1
	roof.set_terrain(occupied, CEILING_CELL, CEILING_COLS, traps)
	_layout.add_child(roof)


func _setup_camera() -> void:
	_camera = find_child("PreviewCamera", true, false) as Camera2D
	if _camera == null:
		_camera = Camera2D.new()
		_camera.name = &"ArenaCamera"
		_camera.position = layout_size * 0.5
		_layout.add_child(_camera)
	_camera.ignore_rotation = false
	_camera.make_current()
	_base_camera_zoom = _camera.zoom
	_shake_last_usec = Time.get_ticks_usec()
	var events: Node = get_node_or_null("/root/Events")
	if events != null and events.has_signal(&"camera_shake_requested"):
		events.connect(&"camera_shake_requested", _on_camera_shake_requested)


func _on_camera_shake_requested(strength: float, duration: float) -> void:
	if strength <= 0.0 or duration <= 0.0:
		return
	var pixels: float = strength * 14.0 * _layout_scale if strength <= 1.0 else minf(strength * _layout_scale, 28.0 * _layout_scale)
	var remaining: float = _shake_strength * (_shake_time_left / maxf(_shake_duration, 0.001)) if _shake_time_left > 0.0 else 0.0
	_shake_strength = maxf(pixels, remaining)
	_shake_duration = maxf(duration, _shake_time_left)
	_shake_time_left = maxf(duration, _shake_time_left)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var real_delta: float = float(now - _shake_last_usec) / 1000000.0
	_shake_last_usec = now
	_update_camera_shake(real_delta)


func _update_camera_shake(delta: float) -> void:
	if _camera == null or not is_instance_valid(_camera):
		return
	if _shake_time_left > 0.0:
		_shake_time_left = maxf(_shake_time_left - delta, 0.0)
		var ratio: float = _shake_time_left / maxf(_shake_duration, 0.001)
		var amplitude: float = _shake_strength * pow(ratio, 1.25)
		var max_rot: float = clampf(amplitude * 0.00035, 0.0, 0.01)
		_camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amplitude
		_camera.rotation = randf_range(-1.0, 1.0) * max_rot
		var half_view: Vector2 = layout_size * 0.5
		var pad_x: float = amplitude + half_view.y * max_rot + 2.0
		var pad_y: float = amplitude + half_view.x * max_rot + 2.0
		var zoom_x: float = half_view.x / maxf(half_view.x - pad_x, 1.0)
		var zoom_y: float = half_view.y / maxf(half_view.y - pad_y, 1.0)
		_camera.zoom = _base_camera_zoom * maxf(zoom_x, zoom_y)
	elif _camera.offset != Vector2.ZERO or _camera.rotation != 0.0 or _camera.zoom != _base_camera_zoom:
		_camera.offset = Vector2.ZERO
		_camera.rotation = 0.0
		_camera.zoom = _base_camera_zoom


func _setup_backdrop() -> void:
	if _backdrop == null or _backdrop.texture == null:
		return
	var tint: Vector3 = Vector3(0.79, 0.83, 0.92)
	if difficulty == Difficulty.CATACLYSM:
		tint = Vector3(0.88, 0.76, 0.92)
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = CaveDressing.BACKDROP
	shader_material.set_shader_parameter(&"panorama", _backdrop.texture)
	shader_material.set_shader_parameter(&"tint", tint)
	_backdrop.material = shader_material


## Keeps the ledges and lifts that belong to this mode and collects what Cataclysm can break. Any
## of Ledges, Floor or the lifts may be missing; Cataclysm then has less (or nothing) to collapse.
func _setup_terrain() -> void:
	var mode: int = ArenaLedge.Mode.STANDARD
	if difficulty == Difficulty.CATACLYSM:
		mode = ArenaLedge.Mode.CATACLYSM
	elif challenge_mode:
		mode = ArenaLedge.Mode.ECLIPSE
	var ledges: Node = _layout.get_node_or_null("Ledges")
	if ledges != null:
		for child: Node in ledges.get_children():
			var ledge: ArenaLedge = child as ArenaLedge
			if ledge == null:
				continue
			if ledge.includes(mode):
				_island_bodies.append(ledge)
			else:
				_discard(ledge)
	# Orbs pass through jump-through platforms (they still break on solid stone).
	var platforms: Node = _layout.find_child("PlatformLayer", true, false)
	if platforms != null:
		platforms.add_to_group(&"one_way_terrain")
	var ground: Node = _layout.get_node_or_null("Floor")
	if ground != null:
		for child: Node in ground.get_children():
			if child is FloorSection:
				_floor_bodies.append(child as FloorSection)
	for child: Node in _layout.get_children():
		if child is ChamberLift:
			if challenge_mode:
				_lifts.append(child as ChamberLift)
			else:
				_discard(child)
	if difficulty != Difficulty.CATACLYSM:
		return
	for index: int in range(_island_bodies.size()):
		if _island_bodies[index].breakable:
			_remaining_islands.append(index)
	for index: int in range(_floor_bodies.size()):
		var section: FloorSection = _floor_bodies[index]
		# Any section can end up beside a gap, so every one shows its corner stones.
		section.left_cap = true
		section.right_cap = true
		if section.breakable:
			_remaining_floor.append(index)
	_remaining_floor.shuffle()
	_remaining_islands.shuffle()


## Returns true if TerrainLayer has at least one stealable solid floor tile around global_x.
func _can_steal_floor_at(global_x: float, half_width: float) -> bool:
	var terrain: TileMapLayer = _layout.find_child("TerrainLayer", true, false) as TileMapLayer
	if terrain == null or terrain.tile_set == null:
		return false
	var bounds: Rect2i = terrain.get_used_rect()
	var floor_y: float = _boss.global_position.y + 4.0
	var cell_width: float = terrain.tile_set.tile_size.x * absf(terrain.global_scale.x)
	var keep_out: float = 130.0 * absf(_boss.global_scale.x) + cell_width * 0.5
	var first: Vector2i = terrain.local_to_map(terrain.to_local(Vector2(global_x - half_width, floor_y)))
	var last: Vector2i = terrain.local_to_map(terrain.to_local(Vector2(global_x + half_width, floor_y)))
	for column: int in range(first.x, last.x + 1):
		if column <= bounds.position.x or column >= bounds.end.x - 1:
			continue
		var centre: Vector2 = terrain.to_global(terrain.map_to_local(Vector2i(column, first.y)))
		if absf(centre.x - _boss.global_position.x) < keep_out:
			continue
		if terrain.get_cell_source_id(Vector2i(column, first.y)) != -1:
			return true
	return false


## Tears the floor out of the TerrainLayer around global_x, all the way down, and leaves a pit
## that kills on entry. The side walls and the ground under Eclipse are never taken.
func _on_floor_stolen(global_x: float, half_width: float) -> void:
	var terrain: TileMapLayer = _layout.find_child("TerrainLayer", true, false) as TileMapLayer
	if terrain == null or terrain.tile_set == null:
		return
	var bounds: Rect2i = terrain.get_used_rect()
	var floor_y: float = _boss.global_position.y + 4.0
	var cell_width: float = terrain.tile_set.tile_size.x * absf(terrain.global_scale.x)
	var keep_out: float = 130.0 * absf(_boss.global_scale.x) + cell_width * 0.5
	var first: Vector2i = terrain.local_to_map(terrain.to_local(Vector2(global_x - half_width, floor_y)))
	var last: Vector2i = terrain.local_to_map(terrain.to_local(Vector2(global_x + half_width, floor_y)))
	var removed: Array[Vector2i] = []
	var removed_tiles: Array[Dictionary] = []
	for column: int in range(first.x, last.x + 1):
		if column <= bounds.position.x or column >= bounds.end.x - 1:
			continue
		var centre: Vector2 = terrain.to_global(terrain.map_to_local(Vector2i(column, first.y)))
		if absf(centre.x - _boss.global_position.x) < keep_out:
			continue
		for row: int in range(first.y, bounds.end.y):
			var cell: Vector2i = Vector2i(column, row)
			var source_id: int = terrain.get_cell_source_id(cell)
			if source_id != -1:
				removed_tiles.append({
					"cell": cell,
					"source_id": source_id,
					"atlas": terrain.get_cell_atlas_coords(cell),
				})
				terrain.erase_cell(cell)
				removed.append(cell)
	if removed.is_empty():
		return
	TerrainTiles.retile_around(terrain, removed, bounds)
	_drag_stolen_floor(terrain, removed_tiles)
	var left: float = INF
	var right: float = -INF
	for cell: Vector2i in removed:
		var centre: Vector2 = terrain.to_global(terrain.map_to_local(cell))
		left = minf(left, centre.x - cell_width * 0.5)
		right = maxf(right, centre.x + cell_width * 0.5)
	_add_pit(left, right, floor_y)
	CombatBurst.spawn(self, to_local(Vector2((left + right) * 0.5, floor_y)), Color("#dc9774"),
		(right - left) * 0.6, 0.88, true)


## Visually drags the torn-out floor tiles downward in sync with Eclipse's StealHand.
func _drag_stolen_floor(terrain: TileMapLayer, tiles: Array[Dictionary]) -> void:
	if terrain.tile_set == null or tiles.is_empty():
		return
	var chunk: Node2D = Node2D.new()
	chunk.name = &"StolenFloorChunk"
	chunk.z_index = 1
	var tile_size: Vector2i = terrain.tile_set.tile_size
	for entry: Dictionary in tiles:
		var source: TileSetAtlasSource = terrain.tile_set.get_source(int(entry["source_id"])) as TileSetAtlasSource
		if source == null or source.texture == null:
			continue
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = source.texture
		sprite.region_enabled = true
		var atlas: Vector2i = entry["atlas"] as Vector2i
		sprite.region_rect = Rect2(Vector2(atlas * tile_size), Vector2(tile_size))
		sprite.scale = terrain.global_scale
		sprite.position = to_local(terrain.to_global(terrain.map_to_local(entry["cell"] as Vector2i)))
		chunk.add_child(sprite)
	add_child(chunk)
	var drag_distance: float = Eclipse.STEAL_DRAG_DISTANCE * absf(_boss.global_scale.y)
	var tween: Tween = chunk.create_tween()
	tween.tween_property(chunk, "position:y", drag_distance, 0.45) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(chunk.queue_free)


## A kill zone filling the gap below the floor line, so entering the gap kills instantly.
func _add_pit(left: float, right: float, floor_y: float) -> void:
	var pit: Area2D = Area2D.new()
	pit.name = &"StolenFloorPit"
	pit.collision_layer = 0
	pit.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	# The zone starts just below the floor line, so standing on the edge is still safe.
	var top: float = floor_y + 20.0 * _layout_fit.y
	var bottom: float = top + 600.0 * _layout_fit.y
	box.size = Vector2(maxf(right - left - 2.0, 4.0), bottom - top)
	shape.shape = box
	pit.add_child(shape)
	pit.position = to_local(Vector2((left + right) * 0.5, (top + bottom) * 0.5))
	pit.body_entered.connect(_on_pit_entered)
	add_child(pit)
	_pits.append(pit)


func _on_pit_entered(body: Node2D) -> void:
	if body == _player and not _finished and _player.has_method(&"force_death"):
		_player.call(&"force_death")


func _discard(node: Node) -> void:
	node.get_parent().remove_child(node)
	node.queue_free()


## The lift standing on section, if it is still there.
func _lift_on(section: FloorSection) -> ChamberLift:
	for lift: ChamberLift in _lifts:
		if is_instance_valid(lift) and lift.get_node_or_null(lift.floor_section) == section:
			return lift
	return null


## Where the player starts: a PlayerSpawn or SpawnPoint marker, else the classic left flank.
func _spawn_position() -> Vector2:
	for marker_name: String in ["PlayerSpawn", "SpawnPoint"]:
		var marker: Node2D = find_child(marker_name, true, false) as Node2D
		if marker != null:
			return to_local(marker.global_position)
	return _layout_point(Vector2(279, 870))


## Puts the boss at a BossAnchor marker, or where an Eclipse was placed in the editor. A placed
## Eclipse only marks position and scale: it is replaced by the boss this arena configures.
func _place_boss() -> void:
	_boss.position = _layout_point(Vector2(960, 930))
	_boss.scale = Vector2.ONE * _layout_scale
	var anchor: Node2D = find_child("BossAnchor", true, false) as Node2D
	if anchor != null:
		_boss.position = to_local(anchor.global_position)
	var parents: Array[Node] = [self]
	if _layout != self:
		parents.append(_layout)
	for parent: Node in parents:
		for child: Node in parent.get_children():
			if child is Eclipse and child != _boss:
				var placed: Eclipse = child as Eclipse
				_boss.position = to_local(placed.global_position)
				_boss.scale = placed.global_scale
				_discard(placed)


## A point in layout units (layout_size space), in arena space.
func _layout_point(point: Vector2) -> Vector2:
	return to_local(_layout.to_global(point)) if _layout != self else point * _layout_fit


func _setup_ori(ori: Player) -> void:
	ori.set_script(ArenaOri)
	ori.scale = Vector2.ONE * _layout_scale
	ori.collision_mask |= 4
	ori.speed = 285.0 * _layout_scale
	ori.jump_velocity = -585.0 * _layout_scale
	ori.gravity = 1050.0 * _layout_scale
	ori.max_fall_speed *= _layout_scale
	ori.dash_speed *= _layout_scale
	ori.pogo_velocity *= _layout_scale
	ori.dash_invulnerable = true
	ori.player_light_enabled = false
	var hp: Health = ori.get_node("Health")
	# Three hearts, or as many as the run's blessings give.
	hp.max_health = 6 if opening_trial else Blessings.max_hearts() * 2
	var interaction: InputEventKey = InputEventKey.new()
	interaction.physical_keycode = KEY_G
	if not InputMap.has_action(&"interact"):
		InputMap.add_action(&"interact")
	if not InputMap.action_has_event(&"interact", interaction):
		InputMap.action_add_event(&"interact", interaction)


func _player_center() -> Vector2:
	if _player is ArenaOri:
		return (_player as ArenaOri).combat_center()
	return _player.global_position


func _exit_tree() -> void:
	if challenge_mode:
		get_window().content_scale_size = _previous_canvas


func _unhandled_input(event: InputEvent) -> void:
	var interact: bool = event.is_action_pressed(&"interact")
	if _finished and (interact or event.is_action_pressed(&"jump")):
		if opening_trial or _boss.current_health > 0 or is_in_group(&"campaign_arena"):
			return
		if get_tree().current_scene == self:
			get_tree().reload_current_scene()
		return
	if _finished or not challenge_mode or not interact:
		return
	for lift: ChamberLift in _lifts:
		if is_instance_valid(lift) and lift.can_board(_player_center()):
			lift.depart()
			get_viewport().set_input_as_handled()
			return


func _apply_consequences() -> void:
	if difficulty == Difficulty.CATACLYSM and not opening_trial:
		# The final fight counts in larger units: 1000 health, an ordinary hit 50 (more
		# or less with blessings), a reflected orb 25x its old damage.
		_boss.configure(has_spear, Blessings.BOSS_HEALTH)
		_boss.hit_damage = 1
		_boss.direct_damage_scale = Blessings.boss_hit()
		_boss.damage_unit = roundi(Blessings.BASE_HIT / 2.0)
		_boss.set_weapon_stolen(Blessings.has(Blessings.Id.BOSS_WEAPON))
		var powers: BlessingPowers = BlessingPowers.new()
		powers.setup(self, _boss, _player)
		add_child(powers)
		return
	_boss.configure(has_spear, boss_health)


func _physics_process(delta: float) -> void:
	if _waiting_for_boss_trigger:
		if _player_reached_boss_trigger():
			_waiting_for_boss_trigger = false
			_boss.start_intro()
	if not _finished and not _waiting_for_boss_trigger:
		if _player.position.y > _layout_point(Vector2(0, 1011)).y:
			_player.call(&"force_death")
			return
	if difficulty != Difficulty.CATACLYSM:
		return
	delta *= Blessings.world_time_scale  # Stillness slows the collapse too
	if _debris_time > 0.0:
		_debris_time = maxf(0.0, _debris_time - delta)
		queue_redraw()
	if _finished or _waiting_for_boss_trigger:
		return
	_collapse_timer -= delta
	if _collapse_timer > 0.0:
		return
	if _collapse_warning:
		_break_marked_terrain()
	elif not _remaining_islands.is_empty():
		_warn_terrain_break()


func _warn_terrain_break() -> void:
	_marked_island = _remaining_islands.pop_back()
	if not _remaining_floor.is_empty():
		_marked_floor = _remaining_floor.pop_back()
		var lift: ChamberLift = _lift_on(_floor_bodies[_marked_floor])
		if lift != null:
			lift.modulate = Color(1.45, 0.63, 0.57)
	_collapse_warning = true
	_collapse_timer = COLLAPSE_WARNING
	queue_redraw()


func _break_marked_terrain() -> void:
	var ledge: ArenaLedge = _island_bodies[_marked_island]
	_debris.assign([ledge.get_rect()])
	_debris_time = 0.64
	ledge.queue_free()
	_island_bodies[_marked_island] = null
	if _marked_floor >= 0:
		var section: FloorSection = _floor_bodies[_marked_floor]
		_debris.append(section.get_rect())
		var lift: ChamberLift = _lift_on(section)
		if lift != null:
			_debris.append(Rect2(lift.position - Vector2(32, 0), Vector2(64, 13)))
			_lifts[_lifts.find(lift)] = null
			lift.queue_free()
		section.queue_free()
		_floor_bodies[_marked_floor] = null
	for debris: Rect2 in _debris:
		var lip: Vector2 = _layout_point(Vector2(debris.get_center().x, debris.position.y))
		CombatBurst.spawn(self, to_global(lip), Color("#dc9774"),
			debris.size.x * 0.55 * _layout_fit.x, 0.88, true)
	# Narrow survivors tucked under the broken ledge are drawn from now on.
	for survivor: ArenaLedge in _island_bodies:
		if is_instance_valid(survivor):
			survivor.queue_redraw()
	_marked_island = -1
	_marked_floor = -1
	_collapse_warning = false
	_collapse_timer = 3.9 if _boss.is_desperate() else 5.3
	queue_redraw()


func _player_reached_boss_trigger() -> bool:
	if not is_instance_valid(_player) or not is_instance_valid(_boss):
		return true
	var spawn_x: float = _spawn_position().x
	var player_x: float = _player.global_position.x
	var boss_x: float = _boss.global_position.x
	return absf(player_x - boss_x) <= 560.0 * _layout_fit.x or player_x >= spawn_x + 110.0 * _layout_fit.x


func _play_defeat_memory() -> void:
	if _heart_hud != null:
		_heart_hud.hide()
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = &"DefeatMemory"
	layer.layer = 10
	add_child(layer)

	var recollection: ColorRect = _add_screen_rect(layer)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = FLASHBACK_SHADER
	material.set_shader_parameter(&"progress", 0.60)
	recollection.material = material
	var flash: ColorRect = _add_screen_rect(layer)
	flash.color = Color("#f7f8ff")
	WhiteFlash.play_sfx(get_tree())

	var tween: Tween = layer.create_tween().set_ignore_time_scale(true)
	tween.tween_property(flash, "color:a", 0.0, 0.36)
	tween.parallel().tween_method(
		func(progress: float) -> void: material.set_shader_parameter(&"progress", progress),
		0.60, 0.16, 1.30)
	tween.tween_callback(func() -> void: flash.color = Color(0.0, 0.0, 0.0, 0.0))
	tween.tween_property(flash, "color:a", 1.0, 0.26)
	await tween.finished
	opening_trial_ended.emit(false)


func _add_screen_rect(layer: CanvasLayer) -> ColorRect:
	var overlay: ColorRect = ColorRect.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return overlay


func _setup_hud() -> void:
	_heart_hud = HeartHud.new()
	_heart_hud.heart_size = Vector2(24.0, 24.0) * _layout_scale
	add_child(_heart_hud)


func _on_player_health(current: int, maximum: int) -> void:
	if _last_player_hp >= 0 and current < _last_player_hp:
		CombatBurst.spawn(self, _player.global_position, Color("#e6a2ac"), 39.0 * _layout_scale, 0.36)
	_last_player_hp = current
	if _heart_hud != null:
		_heart_hud.update_hearts(current, maximum)


## A stagger flashes at the crown as hit feedback.
func _on_phase_changed(phase: int) -> void:
	if _finished:
		return
	if phase == Eclipse.Phase.INTRO:
		_start_boss_music()
	elif phase == Eclipse.Phase.STAGGERED:
		CombatBurst.spawn(self, _boss.crown_position(), Color("#ffd591"), 94.0 * _layout_scale, 0.72)


func _start_boss_music() -> void:
	if _boss_music_player != null and _boss_music_player.playing:
		return
	var soundtrack: Node = get_node_or_null("/root/CampaignSoundtrack")
	if soundtrack != null and soundtrack.has_method(&"stop_music"):
		soundtrack.call(&"stop_music", 0.5)
	if _boss_music_player == null:
		_boss_music_player = AudioStreamPlayer.new()
		_boss_music_player.name = &"BossMusic"
		_boss_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
		var stream: AudioStreamMP3 = BOSS_MUSIC.duplicate() as AudioStreamMP3
		stream.loop = true
		_boss_music_player.stream = stream
		add_child(_boss_music_player)
	if _boss_music_tween != null and _boss_music_tween.is_valid():
		_boss_music_tween.kill()
	_boss_music_player.volume_db = -40.0
	_boss_music_player.play()
	_boss_music_tween = create_tween().set_ignore_time_scale(true)
	_boss_music_tween.tween_property(_boss_music_player, "volume_db", BOSS_MUSIC_DB, 0.4)


func _stop_boss_music(fade_duration: float = 1.0) -> void:
	if _boss_music_player == null or not _boss_music_player.playing:
		return
	if _boss_music_tween != null and _boss_music_tween.is_valid():
		_boss_music_tween.kill()
	_boss_music_tween = create_tween().set_ignore_time_scale(true)
	_boss_music_tween.tween_property(_boss_music_player, "volume_db", -60.0, fade_duration)
	_boss_music_tween.tween_callback(_boss_music_player.stop)


func _on_player_died() -> void:
	if _finished:
		return
	_finished = true
	_stop_boss_music(0.8)
	_boss.stop_attacks()
	if opening_trial:
		_play_defeat_memory.call_deferred()
		return
	LevelDeath.flash_to_rescue(self, _player, BOSS_RESCUE_SCENE_PATH)


func _on_boss_died() -> void:
	if _finished:
		return
	_finished = true
	_stop_boss_music(1.2)
	if is_instance_valid(_enemy):
		_enemy.queue_free()
	_player.call(&"set_controls_enabled", false)
	CombatBurst.spawn(self, _boss.crown_position(), Color("#f4cf9b"), 148.0 * _layout_scale, 1.24)
	CombatBurst.spawn(self, _boss.global_position - Vector2(0, 55 * _layout_scale),
		Color("#a786ab"), 138.0 * _layout_scale, 1.08, true)
	if opening_trial:
		await get_tree().create_timer(1.7, true, false, true).timeout
		opening_trial_ended.emit(true)
		return
	var flow: Node = get_node_or_null("/root/GameFlow")
	if flow != null and flow.get("current_step") != null:
		flow.call_deferred(&"advance")
		return
	await get_tree().create_timer(1.85, true, false, true).timeout
	if not is_inside_tree():
		return
	victory.emit()
	if not is_in_group(&"campaign_arena") and victory.get_connections().is_empty():
		if not victory_scene_path.is_empty():
			var flash: WhiteFlash = WhiteFlash.new()
			add_child(flash)
			var origin: Vector2 = get_viewport().get_canvas_transform() * _boss.crown_position()
			await flash.flash_in(origin, 1.3)
			if is_inside_tree():
				get_tree().change_scene_to_file(victory_scene_path)
		else:
			_show_victory_banner()


func _show_victory_banner() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = &"VictoryBanner"
	layer.layer = 10
	add_child(layer)
	var label: Label = Label.new()
	label.text = "ECLIPSE DEFEATED\nPress Jump or G to retry"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 36)
	label.add_theme_color_override(&"font_color", Color("#f4cf9b"))
	label.add_theme_color_override(&"font_outline_color", Color("#120d18"))
	label.add_theme_constant_override(&"outline_size", 8)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(label)


func _draw() -> void:
	# Terrain rects are in layout units.
	draw_set_transform(Vector2.ZERO, 0.0, _layout_fit)
	if difficulty == Difficulty.CATACLYSM:
		# Smooth dark chasm gradient beneath the floor line so stolen-floor gaps fade into the abyss.
		var chasm: PackedVector2Array = PackedVector2Array([
			Vector2(60, 926), Vector2(1860, 926),
			Vector2(1860, 1080), Vector2(60, 1080),
		])
		var top_fade: Color = Color(0.04, 0.03, 0.07, 0.0)
		var bottom_abyss: Color = Color(0.02, 0.015, 0.04, 0.96)
		draw_polygon(chasm, PackedColorArray([top_fade, top_fade, bottom_abyss, bottom_abyss]))
	if _debris_time > 0.0:
		_draw_debris()
	if _collapse_warning:
		_draw_break_warning(_island_bodies[_marked_island].get_rect())
		if _marked_floor >= 0:
			_draw_break_warning(_floor_bodies[_marked_floor].get_rect())


func _draw_debris() -> void:
	var progress: float = 1.0 - _debris_time / 0.64
	for rect: Rect2 in _debris:
		for index: int in range(14):
			var point: Vector2 = Vector2(rect.position.x + (float(index) + 0.5) * rect.size.x / 14.0,
				rect.position.y)
			point += Vector2(float(index - 7) * 4.0 * progress,
				progress * progress * (90.0 + index * 6.0) - sin(progress * PI) * (9 + index % 5 * 5))
			var color: Color = Color("#ffa477").lerp(Color("#533346"), progress)
			draw_circle(point, 2.0 + index % 4, Color(color, 1.0 - progress), true, -1.0, true)


func _draw_break_warning(rect: Rect2) -> void:
	var bounds: Rect2 = Rect2(rect.position - Vector2(0, 25), Vector2(rect.size.x, 25))
	draw_rect(bounds, Color("#ff573d", 0.22))
	draw_rect(bounds, Color("#ff926d"), false, 2.0)
	for index: int in range(1, 7):
		var x: float = rect.position.x + rect.size.x * float(index) / 7.0
		draw_line(Vector2(x - 5, rect.position.y - 21), Vector2(x + 5, rect.position.y - 5),
			Color("#ffc28b"), 2.0, true)
