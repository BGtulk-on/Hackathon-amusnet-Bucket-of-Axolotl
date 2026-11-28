class_name WallArm
extends Node2D
## A painted arm reaching out of a wall. When it can see the player (in range, in front
## of it, nothing solid between) it winds up and throws a purple ball at them every
## fire_interval seconds. A ball hit costs 1 health (half a heart); balls break on
## walls and can be slashed. Place it on the wall face; +X points away from the wall
## (scale.x = -1 for an arm on a right-hand wall).

const _ART: String = "res://assets/characters/pipalo_ground_levels/"
const _BOLT: PackedScene = preload("res://levels/obstacles/bolt.tscn")
## Throw frame on which the ball leaves the hand.
const _RELEASE_FRAME: int = 5
## Hand position in the 192x160 frames, relative to the frame's left-middle.
const _HAND: Vector2 = Vector2(112.0, -6.0)

static var _arm_frames: SpriteFrames
static var _ball_frames: SpriteFrames

@export var sight_range: float = 460.0
@export var fire_interval: float = 2.0
## Extra wait before the first throw, to stagger arms that see the player together.
@export var first_shot_delay: float = 0.0
@export var ball_speed: float = 250.0
@export var art_scale: float = 0.36
## While false the arm only idles (for example until the level's guide has finished).
@export var armed: bool = true

var _cooldown: float = 0.0
var _glow_time: float = 0.0
var _sprite: AnimatedSprite2D
var _halo: AnimatedSprite2D
var _glow: PointLight2D
var _player: Node2D
var _target: Vector2


func _ready() -> void:
	_cooldown = first_shot_delay
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = _get_arm_frames()
	_sprite.centered = false
	_sprite.offset = Vector2(0.0, -80.0)
	_sprite.scale = Vector2.ONE * art_scale
	_sprite.modulate = Color(0.78, 0.72, 0.78)
	CaveRoomEffects.keep_lit(_sprite)
	_sprite.play(&"idle")
	_sprite.frame = randi() % 8
	_sprite.frame_changed.connect(_on_frame_changed)
	_sprite.animation_finished.connect(_sprite.play.bind(&"idle"))
	_add_halo()
	add_child(_sprite)
	_add_glow()


## The arm glows a little: a slightly larger red copy of its silhouette, added on top
## of whatever is behind it, that follows the arm's animation.
func _add_halo() -> void:
	_halo = AnimatedSprite2D.new()
	_halo.sprite_frames = _sprite.sprite_frames
	_halo.centered = false
	_halo.offset = _sprite.offset
	_halo.scale = _sprite.scale * 1.08
	# Grow evenly around the arm, not only towards its tip.
	_halo.position = Vector2(-192.0 * art_scale * 0.04, 0.0)
	_halo.modulate = Color(1.0, 0.25, 0.4, 0.45)
	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_halo.material = additive
	add_child(_halo)


## A soft red light on the wall around the arm.
func _add_glow() -> void:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 0.45, 0.5, 1.0), Color(0.7, 0.15, 0.3, 0.35), Color(0.0, 0.0, 0.0, 0.0),
	])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	_glow = PointLight2D.new()
	_glow.texture = texture
	_glow.texture_scale = 0.9
	_glow.position = Vector2(22.0, 0.0)
	_glow.color = Color(0.95, 0.3, 0.4)
	_glow.energy = 0.8
	_glow.texture_scale = 1.2
	_glow.range_z_max = 0
	add_child(_glow)
	_glow_time = randf() * TAU


func _process(_delta: float) -> void:
	# Keep the halo on the same frame as the arm.
	if _halo.animation != _sprite.animation:
		_halo.animation = _sprite.animation
	_halo.frame = _sprite.frame


func _physics_process(delta: float) -> void:
	_glow_time += delta
	var pulse: float = sin(_glow_time * 1.6)
	_glow.energy = 0.8 + pulse * 0.2
	_halo.modulate.a = 0.45 + pulse * 0.12
	if not armed:
		return
	_cooldown -= delta
	if _cooldown > 0.0 or _sprite.animation == &"throw":
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
	if _player == null or not _can_see_player():
		return
	_target = _player.global_position + Vector2(0.0, -20.0)
	_cooldown = fire_interval
	_sprite.play(&"throw")


func _hand_position() -> Vector2:
	return to_global(_HAND * art_scale)


func _can_see_player() -> bool:
	if _player.has_method(&"is_dead") and bool(_player.call(&"is_dead")):
		return false
	var eye: Vector2 = _hand_position()
	var body: Vector2 = _player.global_position + Vector2(0.0, -20.0)
	if eye.distance_to(body) > sight_range:
		return false
	if (body - eye).dot(global_transform.x) <= 0.0:
		return false
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(eye, body, 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _on_frame_changed() -> void:
	if _sprite.animation == &"throw" and _sprite.frame == _RELEASE_FRAME:
		_throw()


func _throw() -> void:
	var start: Vector2 = _hand_position()
	var ball: Bolt = _BOLT.instantiate() as Bolt
	ball.velocity = (_target - start).normalized() * ball_speed
	for placeholder: StringName in [&"Glow", &"Core"]:
		ball.get_node(NodePath(placeholder)).visible = false
	var art: AnimatedSprite2D = AnimatedSprite2D.new()
	art.sprite_frames = _get_ball_frames()
	art.scale = Vector2.ONE * 0.3
	CaveRoomEffects.keep_lit(art)
	art.play(&"spin")
	ball.add_child(art)
	get_parent().add_child(ball)
	ball.global_position = start


static func _get_arm_frames() -> SpriteFrames:
	if _arm_frames == null:
		_arm_frames = SpriteFrames.new()
		_add_animation(_arm_frames, &"idle", _ART + "wall_arm/idle/wall_arm_idle_%d.png", 8, 8.0, true)
		_add_animation(_arm_frames, &"throw", _ART + "wall_arm/throw/wall_arm_throw_%d.png", 10, 16.0, false)
		_arm_frames.remove_animation(&"default")
	return _arm_frames


static func _get_ball_frames() -> SpriteFrames:
	if _ball_frames == null:
		_ball_frames = SpriteFrames.new()
		_add_animation(_ball_frames, &"spin", _ART + "purple_ball_%d.png", 19, 18.0, true)
		_ball_frames.remove_animation(&"default")
	return _ball_frames


static func _add_animation(frames: SpriteFrames, anim: StringName, pattern: String,
		count: int, fps: float, loop: bool) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, loop)
	for index: int in range(1, count + 1):
		frames.add_frame(anim, load(pattern % index) as Texture2D)
