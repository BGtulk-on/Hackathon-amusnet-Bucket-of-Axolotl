class_name GuideButterfly
extends Node2D
## A glowing butterfly that shows the way through a level. It flies along a route a
## little ahead of the player and lands on every GlowMushroom on the way, which
## lights it for good, so the path behind it stays marked. When the player respawns
## it returns to the start of the route.
## The route is a Node2D whose children, in order, are Marker2D waypoints (flown
## through) and GlowMushroom stops (landed on). Distances are in the butterfly's
## own (local) units, so it works inside a scaled World node. Placeholder art.

## Holds the waypoints and mushrooms, in route order.
@export var route: Node2D
## How far ahead of the player, measured along the route, the butterfly flies.
@export var lead_distance: float = 380.0
@export var fly_speed: float = 460.0
## How long it sits on a mushroom while lighting it.
@export var land_time: float = 0.45
## How far from the route the player can be and still count as following it.
@export var follow_radius: float = 520.0
## Height of the player's middle above its feet, in screen pixels.
@export var player_body_height: float = 20.0

## How far back and ahead of the last known spot the player is looked for, so a
## part of the route that passes close to another is not mistaken for it.
const _SEARCH_BACK: float = 500.0
const _SEARCH_AHEAD: float = 700.0

var _points: PackedVector2Array = PackedVector2Array()
## Distance along the route at each point (global units).
var _distances: PackedFloat32Array = PackedFloat32Array()
var _stops: Array[GlowMushroom] = []
var _stop_distances: PackedFloat32Array = PackedFloat32Array()
var _next_stop: int = 0
var _distance: float = 0.0
var _player_distance: float = 0.0
var _land_timer: float = 0.0
var _time: float = 0.0
var _flap: float = 0.0
var _scale: float = 1.0
var _player: Node2D

@onready var _visual: Node2D = $Visual
@onready var _wing_left: Node2D = $Visual/WingLeft
@onready var _wing_right: Node2D = $Visual/WingRight


func _ready() -> void:
	_scale = absf(global_scale.x)
	_build_route()
	Events.player_respawned.connect(_on_player_respawned)
	if not _points.is_empty():
		global_position = _points[0]


func _process(delta: float) -> void:
	if _points.size() < 2:
		return
	_time += delta
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
	if _player != null:
		_track_player()
	while _next_stop < _stops.size() and _stops[_next_stop].is_lit():
		_next_stop += 1
	var target: float = minf(_player_distance + lead_distance * _scale, _distances[-1])
	var landed: bool = false
	var landing_point: Vector2 = Vector2.ZERO
	if _next_stop < _stops.size() and target >= _stop_distances[_next_stop]:
		target = _stop_distances[_next_stop]
		if absf(_distance - target) < 2.0 * _scale:
			landed = true
			landing_point = _stops[_next_stop].get_landing_point()
			_land_timer += delta
			if _land_timer >= land_time:
				_stops[_next_stop].light_up()
				_next_stop += 1
				_land_timer = 0.0
	var gap: float = absf(target - _distance)
	_distance = move_toward(_distance, target, (fly_speed * _scale + gap * 3.0) * delta)
	var previous: Vector2 = global_position
	var hover: float = 0.0 if landed else clampf(1.0 - gap / (120.0 * _scale), 0.0, 1.0)
	var wobble: Vector2 = Vector2(sin(_time * 1.7) * 14.0, sin(_time * 2.9) * 9.0) * _scale
	global_position = landing_point if landed else _point_at(_distance) + wobble * hover
	_animate(delta, global_position - previous, landed)


## Distance along the route that the player has reached, in global units.
func get_player_progress() -> float:
	return _player_distance


## Number of mushrooms lit so far.
func get_lit_count() -> int:
	var count: int = 0
	for stop: GlowMushroom in _stops:
		if stop.is_lit():
			count += 1
	return count


func _build_route() -> void:
	if route == null:
		push_warning("GuideButterfly has no route.")
		return
	for child: Node in route.get_children():
		var point: Vector2
		if child is GlowMushroom:
			point = (child as GlowMushroom).get_landing_point()
		elif child is Node2D:
			point = (child as Node2D).global_position
		else:
			continue
		var distance: float = 0.0
		if not _points.is_empty():
			distance = _distances[-1] + _points[-1].distance_to(point)
		_points.append(point)
		_distances.append(distance)
		if child is GlowMushroom:
			_stops.append(child as GlowMushroom)
			_stop_distances.append(distance)


func _point_at(distance: float) -> Vector2:
	for i: int in range(1, _points.size()):
		if distance <= _distances[i]:
			var span: float = _distances[i] - _distances[i - 1]
			var t: float = 0.0 if span <= 0.0 else (distance - _distances[i - 1]) / span
			return _points[i - 1].lerp(_points[i], t)
	return _points[-1]


func _track_player() -> void:
	var body: Vector2 = _player.global_position + Vector2(0.0, -player_body_height)
	var low: float = _player_distance - _SEARCH_BACK * _scale
	var high: float = _player_distance + _SEARCH_AHEAD * _scale
	var best_distance: float = _player_distance
	var best_gap: float = INF
	for i: int in range(1, _points.size()):
		var d0: float = _distances[i - 1]
		var d1: float = _distances[i]
		if d1 < low or d0 > high or d1 <= d0:
			continue
		var a: Vector2 = _points[i - 1]
		var ab: Vector2 = _points[i] - a
		var t: float = clampf((body - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var along: float = clampf(lerpf(d0, d1, t), low, high)
		var gap: float = body.distance_squared_to(_point_at(along))
		if gap < best_gap:
			best_gap = gap
			best_distance = along
	var radius: float = follow_radius * _scale
	if best_gap <= radius * radius:
		_player_distance = best_distance


func _animate(delta: float, moved: Vector2, landed: bool) -> void:
	_flap += delta * (4.0 if landed else 15.0)
	var open: float = 0.3 + 0.7 * absf(cos(_flap))
	_wing_left.scale.x = open
	_wing_right.scale.x = open
	var speed_x: float = 0.0 if delta <= 0.0 else moved.x / delta / _scale
	var tilt: float = 0.0 if landed else clampf(speed_x * 0.0007, -0.35, 0.35)
	_visual.rotation = lerpf(_visual.rotation, tilt, minf(delta * 8.0, 1.0))


func _on_player_respawned() -> void:
	_player_distance = 0.0
	_distance = 0.0
	_land_timer = 0.0
	_next_stop = 0
	if not _points.is_empty():
		global_position = _points[0]
	modulate.a = 0.0
	create_tween().tween_property(self, ^"modulate:a", 1.0, 0.5)
