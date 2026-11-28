class_name AshCrawler
extends CharacterBody2D

signal died

enum CrawlerState { PATROL, WINDUP, LUNGE, RECOVER, DEFEATED }

@export_range(1, 20) var max_health: int = 2
@export var patrol_radius: float = 114.0

var _health: int
var _state: CrawlerState = CrawlerState.PATROL
var _home_x: float
var _facing: float = -1.0
var _remaining: float = 0.0
var _landed_hit: bool = false
var _flash: float = 0.0


func _ready() -> void:
	_health = max_health
	_home_x = global_position.x


func take_damage(amount: int) -> void:
	if amount <= 0 or _state == CrawlerState.DEFEATED:
		return
	_health = maxi(0, _health - amount)
	_flash = 0.15
	if _health == 0:
		_state = CrawlerState.DEFEATED
		$CollisionShape2D.set_deferred(&"disabled", true)
		$ShellHurtbox.set_deferred(&"monitorable", false)
		died.emit()
		queue_redraw()
		return
	_begin(CrawlerState.RECOVER, 0.55)


func _physics_process(delta: float) -> void:
	if _state == CrawlerState.DEFEATED:
		return
	_remaining = maxf(0.0, _remaining - delta)
	_flash = maxf(0.0, _flash - delta)
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	var offset: Vector2 = player.global_position - global_position if player != null else Vector2.INF
	velocity = Vector2(0.0, minf(velocity.y + 1050.0 * delta, 760.0))
	match _state:
		CrawlerState.PATROL:
			if is_on_floor() and absf(offset.x) < 126.0 and absf(offset.y) < 32.0:
				_facing = -1.0 if offset.x < 0.0 else 1.0
				_begin(CrawlerState.WINDUP, 0.52)
			else:
				if (global_position.x - _home_x) * _facing >= patrol_radius or is_on_wall():
					_facing *= -1.0
				if is_on_floor() and not _has_floor_ahead():
					_facing *= -1.0
				velocity.x = 72.0 * _facing
		CrawlerState.WINDUP:
			if _remaining <= 0.0:
				_landed_hit = false
				_begin(CrawlerState.LUNGE, 0.25)
		CrawlerState.LUNGE:
			if not is_on_floor() or _has_floor_ahead():
				velocity.x = 366.0 * _facing
			if not _landed_hit and absf(offset.x) < 32.0 and absf(offset.y) < 27.0:
				_landed_hit = true
				player.call(&"take_damage", 1)
			if _remaining <= 0.0:
				_begin(CrawlerState.RECOVER, 0.76)
		CrawlerState.RECOVER:
			if _remaining <= 0.0:
				_begin(CrawlerState.PATROL, 0.0)
	move_and_slide()
	queue_redraw()


func _has_floor_ahead() -> bool:
	var foot: Vector2 = global_position + Vector2(_facing * 23.0, 6.0)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		foot, foot + Vector2(0, 18), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _begin(next: CrawlerState, duration: float) -> void:
	_state = next
	_remaining = duration


func _draw() -> void:
	if _state == CrawlerState.DEFEATED:
		draw_rect(Rect2(-19, 5, 38, 7), Color("#514055"))
		return
	var shell: Color = Color("#b97a60")
	if _flash > 0.0:
		shell = Color("#ffdbad")
	if _state == CrawlerState.WINDUP:
		var warning_start: Vector2 = Vector2(_facing * 21.0, 9.0)
		var warning_end: Vector2 = Vector2(_facing * 119.0, 9.0)
		draw_dashed_line(warning_start, warning_end, Color("#ffb76b"), 3.0, 10.0, true, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-23, 9), Vector2(-10, -12), Vector2(9, -12), Vector2(23, 9),
	]), shell)
	draw_circle(Vector2(_facing * 12.0, 0), 4.0, Color("#342238"), true, -1.0, true)
