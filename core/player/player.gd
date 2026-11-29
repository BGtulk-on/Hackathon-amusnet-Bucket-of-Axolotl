class_name Player
extends CharacterBody2D
## Ori. Movement and combat live here and in the states under StateMachine.
##
## Art swap: everything visual is under Visual. Gameplay code only flips Visual with
## facing, tints it (set_light_warm, hurt blink) and, if Visual contains an
## AnimatedSprite2D, plays animations named after the states (idle, run, jump, fall,
## attack_side, attack_up, attack_down, dash). The art is Visual/Sprite, using
## player_frames.tres (sprites in assets/characters/main). Attack effects spawn from
## EarsAnchor, which sits outside Visual.
##
## Controls (keyboard): attack (Z or E) slashes forward on the ground; in the air it slashes
## to the side of the held left/right key, or upwards when neither is held.
## attack_down (C or R) is the down slash, only while airborne (after a jump or while
## falling). dash (X or F) dashes forward or toward the held left/right key.

signal died
signal health_changed(current: int, maximum: int)
## A swing started. kind is &"side", &"up" or &"down".
signal attacked(kind: StringName)
## A swing connected with something (damage or pogo).
signal attack_connected(kind: StringName)
## The down slash bounced Ori upwards.
signal pogoed
## A dash started.
signal dashed

const WIND_SLASH_SCENE: PackedScene = preload("res://core/player/effects/wind_slash.tscn")
const BLADE_FRAMES: SpriteFrames = preload("res://core/player/player_frames_blade.tres")
const KIND_SIDE: StringName = &"side"
const KIND_UP: StringName = &"up"
const KIND_DOWN: StringName = &"down"
const ANIM_ATTACK_SIDE: StringName = &"attack_side"
const ANIM_ATTACK_UP: StringName = &"attack_up"
const ANIM_ATTACK_DOWN: StringName = &"attack_down"
const ANIM_DASH: StringName = &"dash"
const ANIM_HURT: StringName = &"hurt"
const ANIM_DIE: StringName = &"die"
const ANIM_TURN: StringName = &"turn"

@export_group("Movement")
@export var speed: float = 320.0
@export var jump_velocity: float = -660.0
## Gravity while rising.
@export var gravity: float = 1650.0
## Gravity multiplier while falling (heavier fall, snappier arc).
@export var fall_gravity_multiplier: float = 1.6
@export var max_fall_speed: float = 900.0
## Releasing jump early multiplies upward speed by this (variable jump height).
@export_range(0.0, 1.0) var jump_cut_multiplier: float = 1.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12

@export_group("Wall, Inertia & Pogo")
@export var wall_slide_speed: float = 85.0
@export var wall_jump_horizontal_speed: float = 460.0
@export var wall_jump_vertical_velocity: float = -660.0
@export var wall_kick_duration: float = 0.18
## Grace period after leaving a wall during which a wall jump still triggers (e.g. pressing away + jump together).
@export var wall_coyote_time: float = 0.16
## Extra horizontal distance past the body collider that still counts for wall jumps.
@export var wall_jump_reach: float = 12.0
@export var stop_deceleration: float = 1250.0
@export var air_stop_deceleration: float = 950.0
@export var pogo_bounce_velocity: float = -580.0
@export var pogo_ground_ray_length: float = 44.0
@export var player_light_enabled: bool = true

@export_group("Combat")
@export var attack_damage: int = 1
@export var attack_startup: float = 0.05
@export var attack_active: float = 0.10
@export var attack_recovery: float = 0.15
## Minimum time between the starts of two swings.
@export var attack_cooldown: float = 0.35
## An attack pressed this long before the cooldown ends still comes out.
@export var attack_buffer_time: float = 0.10
## Horizontal speed multiplier while swinging on the ground.
@export_range(0.0, 1.0) var ground_attack_speed_multiplier: float = 0.3
## Push back when the side slash hits something.
@export var recoil_speed: float = 120.0
@export var recoil_time: float = 0.08
## Upward velocity of a pogo bounce, also used as the down slash's recoil (negative = up).
@export var pogo_velocity: float = -420.0
## Real seconds of freeze on hit (Events.hit_stop_requested).
@export var hit_stop_duration: float = 0.06
@export_range(0.0, 1.0) var hit_shake_strength: float = 0.25
@export var hit_shake_duration: float = 0.12
## Fade-out of the wind crescent after its sweep.
@export var slash_fade_time: float = 0.12
## Side crescent, relative to EarsAnchor, facing right. Angles: 0 forward, 90 down, -90 up.
@export var side_slash_offset: Vector2 = Vector2(12, 34)
@export var side_slash_radius: float = 78.0
@export var side_slash_thickness: float = 34.0
@export var side_slash_arc_start_deg: float = -110.0
@export var side_slash_arc_end_deg: float = 22.0
## Up slash: the side crescent turned until the middle of its arc points this way
## (-90 = straight up). Uses the side hitbox.
@export var up_slash_angle_deg: float = -90.0
## Down crescent (a U under Ori), relative to EarsAnchor. Arc runs from behind to in front.
## The default puts the centre of the U at Ori's feet.
@export var down_slash_offset: Vector2 = Vector2(0, 72)
## Full width of the U.
@export var down_slash_width: float = 128.0
@export var down_slash_thickness: float = 32.0
@export var down_slash_arc_start_deg: float = 200.0
@export var down_slash_arc_end_deg: float = -20.0
## The down slash bounces Ori up (pogo_velocity) off anything it damages, like recoil.
## When false, it only bounces off pogo targets (below).
@export var down_hit_bounces: bool = true
## Hurtboxes/areas whose node or owner is in one of these groups are pogo targets.
## Any Hitbox with pogo_able = true is one too.
@export var pogo_groups: Array[StringName] = [&"boss", &"projectile"]

@export_group("Dash")
@export var dash_speed: float = 780.0
@export var dash_time: float = 0.30
## Time from the start of one dash until the next is allowed.
@export var dash_cooldown: float = 0.45
## Dashes per airtime. Landing or a pogo gives them back.
@export var air_dashes: int = 1
## A dash pressed this long before it is allowed still comes out.
@export var dash_buffer_time: float = 0.10
## When true, hits are ignored during the dash.
@export var dash_invulnerable: bool = false
## False with the Boss Weapon blessing: the down attack (attack_down, C) is gone.
@export var down_attack_enabled: bool = true
## Seconds between the fading copies of Visual left behind while dashing (0 = none).
@export var dash_afterimage_interval: float = 0.035
@export var dash_afterimage_fade: float = 0.2
@export var dash_afterimage_color: Color = Color(0.75, 0.9, 1.0, 0.55)

@export_group("Hurt")
## Knockback when hurt: x away from facing, y up.
@export var hurt_knockback: Vector2 = Vector2(220, -260)
## Seconds the horizontal knockback overrides movement input.
@export var hurt_stun_time: float = 0.2
@export var hurt_blink_interval: float = 0.06
## Hits are ignored this long after respawning (also stops a hazard Ori died in from
## landing one more hit in the physics frame after the teleport).
@export var respawn_invulnerable_time: float = 0.5

@export_group("Art")
## Set false if the painted art is drawn facing left.
@export var art_faces_right: bool = true
@export var cool_tint: Color = Color(1, 1, 1, 1)
@export var warm_tint: Color = Color(1.0, 0.86, 0.68, 1)
@export var down_attack_sprite_scale: float = 1.4
## Seconds the previous pose fades out when switching animations (0 = off).
@export_range(0.0, 0.25) var anim_blend_fade: float = 0.075
@export_range(0.0, 1.0) var anim_blend_alpha: float = 0.52
## Subtle squash/stretch on jump, land and turn to smooth pose changes.
@export var squash_stretch_enabled: bool = true
## Seconds the turn filler animation plays when flipping left/right (0 = off).
@export_range(0.0, 0.25) var turn_anim_duration: float = 0.12

## 1 = right, -1 = left.
var facing: float = 1.0
## Releasing jump cuts the rise only while this is true (set by jumps, cleared after the cut).
var jump_cut_enabled: bool = false

var _controls_enabled: bool = true
var _dead: bool = false
var _last_wall_normal_x: float = 0.0
var _wall_coyote_left: float = 0.0
var _wall_coyote_normal_x: float = 0.0
var _inertia_vx: float = 0.0
var _last_step_msec: int = 0
var _coyote_left: float = 0.0
var _jump_buffer_left: float = 0.0
var _attack_buffer_left: float = 0.0
var _attack_cooldown_left: float = 0.0
## Which button the buffered attack came from: attack (false) or attack_down (true).
var _attack_request_down: bool = false
var _dash_buffer_left: float = 0.0
var _dash_cooldown_left: float = 0.0
var _air_dashes_left: int = 0
var _dash_direction: float = 1.0
var _afterimage_left: float = 0.0
## Horizontal push that overrides input for a moment (hit recoil, hurt knockback).
var _push_left: float = 0.0
var _push_velocity_x: float = 0.0
var _hurt_anim_left: float = 0.0
var _current_kind: StringName = &""
var _pogo_done: bool = false
var _tint: Color = Color.WHITE
var _sprite: AnimatedSprite2D
var _base_sprite_scale: Vector2 = Vector2.ONE
var _blend_ghost: Sprite2D
var _blend_tween: Tween
var _squash_tween: Tween
var _visual_scale_mod: Vector2 = Vector2.ONE
var _applied_facing: float = 1.0
var _was_on_floor: bool = true
var _turn_anim_left: float = 0.0

@onready var _visual: Node2D = $Visual
@onready var _ears_anchor: Marker2D = $EarsAnchor
@onready var _side_hitbox: Hitbox = $EarsAnchor/SideHitbox
@onready var _down_hitbox: Hitbox = $EarsAnchor/DownHitbox
@onready var _side_shape: CollisionPolygon2D = $EarsAnchor/SideHitbox/CollisionPolygon2D
@onready var _down_shape: CollisionPolygon2D = $EarsAnchor/DownHitbox/CollisionPolygon2D
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _health: Health = $Health
@onready var _state_machine: StateMachine = $StateMachine
@onready var _attack_animator: AnimationPlayer = $AttackAnimator
@onready var _swing_sfx: AudioStreamPlayer2D = $SwingSfx
@onready var _hit_sfx: AudioStreamPlayer2D = $HitSfx
@onready var _dash_sfx: AudioStreamPlayer2D = get_node_or_null(^"DashSfx") as AudioStreamPlayer2D
@onready var _footstep_sfx: AudioStreamPlayer2D = get_node_or_null(^"FootstepSfx") as AudioStreamPlayer2D


func _ready() -> void:
	add_to_group(&"player")
	_match_physics_to_display()
	_tint = cool_tint
	_sprite = _find_sprite()
	if _sprite != null:
		_base_sprite_scale = _sprite.scale
		_sprite.frame_changed.connect(_on_sprite_frame_changed)
		_setup_blend_ghost()
	_applied_facing = facing
	_side_hitbox.hit_landed.connect(_on_hit_landed.bind(KIND_SIDE))
	_down_hitbox.hit_landed.connect(_on_hit_landed.bind(KIND_DOWN))
	_down_hitbox.area_touched.connect(_on_down_area_touched)
	_hurtbox.hurt.connect(_on_hurt)
	_health.changed.connect(_on_health_changed)
	_health.died.connect(_on_health_died)
	set_attack_damage(attack_damage)
	_apply_blessings()
	_side_shape.disabled = true
	_down_shape.disabled = true
	_apply_facing()
	if player_light_enabled:
		_attach_player_light()


func _physics_process(delta: float) -> void:
	# Runs before the StateMachine (parent before child), so states see fresh timers.
	if _dead:
		apply_gravity(delta)
		velocity.x = move_toward(velocity.x, 0.0, speed * 4.0 * delta)
		move_and_slide()
		return
	_coyote_left = coyote_time if is_on_floor() else _coyote_left - delta
	if is_on_floor():
		if not _was_on_floor:
			_trigger_squash(Vector2(1.13, 0.87), 0.10)
		_air_dashes_left = air_dashes
		_last_wall_normal_x = 0.0
		_wall_coyote_left = 0.0
		_wall_coyote_normal_x = 0.0
	elif is_on_wall_only():
		var wall_nx: float = signf(get_wall_normal().x)
		if not is_zero_approx(wall_nx):
			_wall_coyote_left = wall_coyote_time
			_wall_coyote_normal_x = wall_nx
	else:
		_wall_coyote_left = maxf(_wall_coyote_left - delta, 0.0)
	_was_on_floor = is_on_floor()
	_jump_buffer_left -= delta
	_attack_buffer_left -= delta
	_attack_cooldown_left -= delta
	_dash_buffer_left -= delta
	_dash_cooldown_left -= delta
	_push_left -= delta
	_hurt_anim_left = maxf(_hurt_anim_left - delta, 0.0)
	if _turn_anim_left > 0.0:
		_turn_anim_left = maxf(_turn_anim_left - delta, 0.0)
		if _turn_anim_left <= 0.0 and _sprite != null and _sprite.animation == ANIM_TURN:
			var next_anim: StringName = &"idle"
			if not is_on_floor():
				next_anim = &"jump" if velocity.y < 0.0 else &"fall"
			elif absf(velocity.x) > 12.0:
				next_anim = &"run"
			play_visual(next_anim)
	if _controls_enabled:
		if Input.is_action_just_pressed(&"jump"):
			_jump_buffer_left = jump_buffer_time
		if Input.is_action_just_pressed(&"attack"):
			_attack_buffer_left = attack_buffer_time
			_attack_request_down = false
		if down_attack_enabled and Input.is_action_just_pressed(&"attack_down"):
			_attack_buffer_left = attack_buffer_time
			_attack_request_down = true
		if Input.is_action_just_pressed(&"dash"):
			_dash_buffer_left = dash_buffer_time


func _on_sprite_frame_changed() -> void:
	if _sprite == null or not is_on_floor() or _sprite.animation != &"run":
		return
	if _sprite.frame == 0 or _sprite.frame == 6:
		_play_footstep()


func _play_footstep() -> void:
	if _footstep_sfx == null or _footstep_sfx.stream == null:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_step_msec < 140:
		return
	_last_step_msec = now
	_footstep_sfx.pitch_scale = randf_range(0.95, 1.05)
	_footstep_sfx.play()


## Vesper's blessings that change Ori in every level (see Blessings): longer reach,
## no harm while dashing, and no down attack with the Boss Weapon.
func _apply_blessings() -> void:
	var reach: float = Blessings.reach_scale()
	if reach != 1.0:
		_side_hitbox.scale = Vector2.ONE * reach
		_down_hitbox.scale = Vector2.ONE * reach
		side_slash_radius *= reach
		side_slash_thickness *= reach
		side_slash_offset *= reach
	if Blessings.has(Blessings.Id.IMMORTAL_FLASH):
		dash_invulnerable = true
	var has_boss_weapon: bool = Blessings.has(Blessings.Id.BOSS_WEAPON)
	down_attack_enabled = not has_boss_weapon
	if has_boss_weapon and _sprite != null:
		var current_anim: StringName = _sprite.animation
		var was_playing: bool = _sprite.is_playing()
		_sprite.sprite_frames = BLADE_FRAMES
		if was_playing and _sprite.sprite_frames.has_animation(current_anim):
			_sprite.play(current_anim)


## Movement and cameras update in _physics_process. At 60 ticks on a 74/144 Hz screen,
## some frames get no tick and motion judders, so tick once per displayed frame instead.
static func _match_physics_to_display() -> void:
	var screen: int = DisplayServer.window_get_current_screen()
	var hz: float = DisplayServer.screen_get_refresh_rate(screen)
	if hz < 50.0:
		return
	Engine.physics_ticks_per_second = clampi(roundi(hz), 60, 240)
	# On hybrid-GPU laptops vsync can fail and the game renders ~2x the refresh rate,
	# so every other frame repeats the last physics state. Cap to one frame per tick.
	Engine.max_fps = Engine.physics_ticks_per_second


func _process(_delta: float) -> void:
	var alpha := 1.0
	if _hurtbox.is_invulnerable() and not _dead:
		var blink := int(Time.get_ticks_msec() / (hurt_blink_interval * 1000.0)) % 2 == 0
		alpha = 0.35 if blink else 1.0
	_visual.modulate = Color(_tint.r, _tint.g, _tint.b, alpha)


# --- Public API (docs/integration_contract.md) ---------------------------------

func take_damage(amount: int) -> void:
	if _dead:
		return
	_hurtbox.take_hit(amount)


func set_attack_damage(amount: int) -> void:
	attack_damage = maxi(amount, 0)
	if _side_hitbox != null:
		_side_hitbox.damage = attack_damage
		_down_hitbox.damage = attack_damage


func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	if not enabled:
		_jump_buffer_left = 0.0
		_attack_buffer_left = 0.0
		_dash_buffer_left = 0.0


func respawn_at(spawn_position: Vector2) -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	_dead = false
	_health.reset()
	_hurtbox.clear_invulnerability()
	_hurtbox.make_invulnerable(respawn_invulnerable_time)
	_push_left = 0.0
	_hurt_anim_left = 0.0
	_last_wall_normal_x = 0.0
	_wall_coyote_left = 0.0
	_wall_coyote_normal_x = 0.0
	_state_machine.set_physics_process(true)
	_state_machine.transition_to(&"Idle")
	reset_physics_interpolation()
	Events.player_respawned.emit()


func force_death() -> void:
	if _dead:
		return
	_health.kill()


func set_light_warm(on: bool) -> void:
	_tint = warm_tint if on else cool_tint


# --- Helpers for states --------------------------------------------------------

func is_dead() -> bool:
	return _dead


func get_move_axis() -> float:
	if not _controls_enabled:
		return 0.0
	return Input.get_axis(&"move_left", &"move_right")


func is_down_held() -> bool:
	return _controls_enabled and Input.is_action_pressed(&"down")


func is_jump_held() -> bool:
	return _controls_enabled and Input.is_action_pressed(&"jump")


func apply_gravity(delta: float) -> void:
	var g := gravity * (fall_gravity_multiplier if velocity.y > 0.0 else 1.0)
	velocity.y = minf(velocity.y + g * delta, max_fall_speed)
	if is_on_wall_only() and velocity.y > wall_slide_speed:
		velocity.y = wall_slide_speed


## Variable jump height: cut the rise once when jump is no longer held.
func apply_jump_cut() -> void:
	if jump_cut_enabled and velocity.y < 0.0 and not is_jump_held():
		velocity.y *= jump_cut_multiplier
		jump_cut_enabled = false


func apply_horizontal(multiplier: float = 1.0) -> void:
	if _push_left > 0.0:
		velocity.x = _push_velocity_x
		_inertia_vx = 0.0
		return
	var axis := get_move_axis()
	if not is_zero_approx(axis):
		velocity.x = axis * speed * multiplier
		_inertia_vx = velocity.x
		if _sprite != null:
			_sprite.speed_scale = 1.0
		return

	if not is_on_wall() and absf(_inertia_vx) > 12.0:
		var decel: float = stop_deceleration if is_on_floor() else air_stop_deceleration
		_inertia_vx = move_toward(_inertia_vx, 0.0, decel * get_physics_process_delta_time())
		velocity.x = _inertia_vx
		if is_on_floor():
			play_visual(&"run")
			if _sprite != null:
				_sprite.speed_scale = clampf(absf(_inertia_vx) / speed, 0.35, 1.0)
		elif _sprite != null:
			_sprite.speed_scale = 1.0
	else:
		if not is_zero_approx(_inertia_vx):
			_inertia_vx = 0.0
			if _sprite != null:
				_sprite.speed_scale = 1.0
			if is_on_floor():
				play_visual(&"idle")
		velocity.x = 0.0


func update_facing() -> void:
	if is_on_wall_only():
		var wall_dir := -signf(get_wall_normal().x)
		if not is_zero_approx(wall_dir):
			facing = wall_dir
			_apply_facing()
		return
	var axis := get_move_axis()
	if absf(axis) > 0.1:
		facing = signf(axis)
		_apply_facing()


## Starts a buffered jump if allowed (ground/coyote or alternate wall jump).
func try_jump() -> bool:
	if _jump_buffer_left <= 0.0:
		return false
	if _coyote_left > 0.0:
		_jump_buffer_left = 0.0
		_coyote_left = 0.0
		velocity.y = jump_velocity
		jump_cut_enabled = true
		_trigger_squash(Vector2(0.88, 1.13), 0.12)
		play_visual(&"jump")
		return true
	var wall_normal_x: float = _find_wall_jump_normal_x()
	if not is_zero_approx(wall_normal_x):
		_jump_buffer_left = 0.0
		_wall_coyote_left = 0.0
		_wall_coyote_normal_x = 0.0
		_last_wall_normal_x = wall_normal_x
		velocity.y = wall_jump_vertical_velocity
		_push_velocity_x = wall_normal_x * wall_jump_horizontal_speed
		velocity.x = _push_velocity_x
		_push_left = wall_kick_duration
		facing = signf(wall_normal_x)
		_apply_facing()
		jump_cut_enabled = false
		_trigger_squash(Vector2(0.88, 1.13), 0.12)
		play_visual(&"jump")
		return true
	return false


func _can_wall_jump_from(normal_x: float) -> bool:
	return not is_zero_approx(normal_x) and not is_equal_approx(normal_x, _last_wall_normal_x)


func _find_wall_jump_normal_x() -> float:
	if is_on_floor():
		return 0.0
	if is_on_wall_only():
		var nx: float = signf(get_wall_normal().x)
		if _can_wall_jump_from(nx):
			return nx
	if _wall_coyote_left > 0.0 and _can_wall_jump_from(_wall_coyote_normal_x):
		return _wall_coyote_normal_x
	var ray_len: float = 14.0 + wall_jump_reach
	var can_right: bool = _has_wall_in_dir(1.0, ray_len) and _can_wall_jump_from(-1.0)
	var can_left: bool = _has_wall_in_dir(-1.0, ray_len) and _can_wall_jump_from(1.0)
	if can_right and can_left:
		var axis: float = get_move_axis()
		if axis < -0.1:
			return -1.0
		if axis > 0.1:
			return 1.0
		return -facing if not is_zero_approx(facing) else -1.0
	if can_right:
		return -1.0
	if can_left:
		return 1.0
	return 0.0


func _has_wall_in_dir(dir: float, distance: float) -> bool:
	var space := get_world_2d().direct_space_state
	for y_offset: float in [-12.0, -28.0]:
		var origin := global_position + Vector2(0.0, y_offset)
		var query := PhysicsRayQueryParameters2D.create(
			origin,
			origin + Vector2(dir * distance, 0.0),
			1
		)
		query.exclude = [get_rid()]
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			var hit_normal: Vector2 = hit.get("normal", Vector2.ZERO) as Vector2
			if absf(hit_normal.x) > 0.7:
				return true
	return false


func wants_attack() -> bool:
	return _attack_buffer_left > 0.0 and _attack_cooldown_left <= 0.0


## Picks the swing for the buffered button and the held direction, turning Ori to
## the held side. Returns &"" when no swing is possible (attack_down on the ground).
func pick_attack_state() -> StringName:
	if _attack_request_down:
		# Air only: standing on the floor never starts a down slash or a ground pogo.
		if is_on_floor():
			return &""
		if _has_ground_below_for_pogo():
			velocity.y = pogo_bounce_velocity
			_last_wall_normal_x = 0.0
			jump_cut_enabled = false
		return &"AttackDown"
	var axis := get_move_axis()
	if absf(axis) > 0.1:
		facing = signf(axis)
		_apply_facing()
	elif not is_on_floor():
		return &"AttackUp"
	return &"AttackSide"


func wants_dash() -> bool:
	return _dash_buffer_left > 0.0 and _dash_cooldown_left <= 0.0 \
			and (is_on_floor() or _air_dashes_left > 0)


## Called by the Dash state on enter. Dashes toward the held side, else forward.
func begin_dash() -> void:
	_dash_buffer_left = 0.0
	_dash_cooldown_left = dash_cooldown
	if not is_on_floor():
		_air_dashes_left -= 1
	update_facing()
	_dash_direction = facing
	_push_left = 0.0
	_hurt_anim_left = 0.0
	jump_cut_enabled = false
	velocity = Vector2(_dash_direction * dash_speed, 0.0)
	_afterimage_left = 0.0
	if dash_invulnerable:
		_hurtbox.make_invulnerable(dash_time)
	if _dash_sfx != null and _dash_sfx.stream != null:
		_dash_sfx.play()
	play_visual(ANIM_DASH)
	dashed.emit()


## Called by the Dash state every physics frame: straight line, no gravity.
func dash_step(delta: float) -> void:
	velocity = Vector2(_dash_direction * dash_speed, 0.0)
	move_and_slide()
	if dash_afterimage_interval > 0.0:
		_afterimage_left -= delta
		if _afterimage_left <= 0.0:
			_afterimage_left = dash_afterimage_interval
			_spawn_afterimage()


## Called by the Dash state on exit: leave the dash at normal running speed.
func end_dash() -> void:
	velocity.x = _dash_direction * speed


## Where to go when a state ends on its own.
func free_state() -> StringName:
	if is_on_floor():
		return &"Run" if absf(get_move_axis()) > 0.1 else &"Idle"
	return &"Jump" if velocity.y < 0.0 else &"Fall"


func attack_duration() -> float:
	return attack_startup + attack_active + attack_recovery


func is_attack_kind(kind: StringName) -> bool:
	return _current_kind == kind


## Called by the attack states on enter.
func begin_attack(kind: StringName) -> void:
	_attack_buffer_left = 0.0
	_attack_cooldown_left = attack_cooldown
	_current_kind = kind
	_pogo_done = false
	var is_down := kind == KIND_DOWN
	var hitbox := _down_hitbox if is_down else _side_hitbox
	var shape := _down_shape if is_down else _side_shape
	hitbox.reset_hits()
	if is_down:
		shape.polygon = WindSlash.build_crescent_polygon(
				_slash_offset(kind), _slash_radius(kind), _slash_thickness(kind),
				_slash_arc_start(kind), _slash_arc_end(kind), facing)
	else:
		# Fill the interior of side/up slashes back to Ori's body so incoming
		# projectiles close to Ori cannot slip through the hollow crescent.
		var inner_points: PackedVector2Array = PackedVector2Array([Vector2(0.0, 62.0), Vector2(0.0, 20.0)]) \
				if kind == KIND_SIDE else PackedVector2Array([_slash_offset(kind)])
		shape.polygon = WindSlash.build_sweep_polygon(
				_slash_offset(kind), _slash_radius(kind),
				_slash_arc_start(kind), _slash_arc_end(kind), inner_points, facing)
	var animation_name := ANIM_ATTACK_DOWN if is_down else ANIM_ATTACK_SIDE
	_retime_attack_animation(animation_name)
	_attack_animator.stop()
	_attack_animator.play(animation_name)
	_spawn_slash(kind)
	if _swing_sfx.stream != null:
		_swing_sfx.play()
	play_visual(ANIM_ATTACK_UP if kind == KIND_UP else animation_name, true)
	attacked.emit(kind)


## Called by the attack states on exit.
func end_attack() -> void:
	_attack_animator.stop()
	_side_shape.set_deferred(&"disabled", true)
	_down_shape.set_deferred(&"disabled", true)
	_current_kind = &""


## Plays an animation on the AnimatedSprite2D under Visual, if it has one by that name.
## restart = true starts it from the first frame even if it is already playing
## (back-to-back swings).
func play_visual(animation: StringName, restart: bool = false) -> void:
	if _dead and animation != ANIM_DIE:
		return
	if _hurt_anim_left > 0.0 and animation != ANIM_HURT:
		return
	if _turn_anim_left > 0.0 and animation != ANIM_TURN:
		if animation == &"idle" or animation == &"run" or animation == &"jump" or animation == &"fall":
			return
		_turn_anim_left = 0.0
	if _sprite == null or _sprite.sprite_frames == null \
			or not _sprite.sprite_frames.has_animation(animation):
		return
	var was_running: bool = _sprite.animation == &"run" and _sprite.is_playing()
	var switching: bool = _sprite.animation != animation or restart
	if switching and _sprite.is_playing():
		_trigger_blend_ghost()
	if restart:
		_sprite.stop()
	_sprite.offset.y = -79.0 if animation == &"run" else -88.0
	_sprite.scale = _base_sprite_scale * (down_attack_sprite_scale if animation == ANIM_ATTACK_DOWN else 1.0)
	_sprite.play(animation)
	if animation == &"run" and not was_running and is_on_floor():
		_play_footstep()


# --- Internals -----------------------------------------------------------------

func _spawn_slash(kind: StringName) -> void:
	var slash := WIND_SLASH_SCENE.instantiate() as WindSlash
	_ears_anchor.add_child(slash)
	slash.scale.x = facing
	slash.play(_slash_offset(kind), _slash_radius(kind), _slash_thickness(kind),
			_slash_arc_start(kind), _slash_arc_end(kind),
			attack_startup + attack_active, slash_fade_time, kind == KIND_DOWN)


## Keeps the AnimationPlayer keys in sync with the exported timings, so tuning at
## runtime moves the active window too. Keys: off at 0, on at start-up, off after active.
func _retime_attack_animation(animation_name: StringName) -> void:
	var animation := _attack_animator.get_animation(animation_name)
	if animation == null:
		push_error("Player: missing attack animation %s" % animation_name)
		return
	animation.length = attack_duration()
	for track in range(animation.get_track_count()):
		for key in range(animation.track_get_key_count(track) - 1, -1, -1):
			animation.track_remove_key(track, key)
		animation.track_insert_key(track, 0.0, true)
		animation.track_insert_key(track, attack_startup, false)
		animation.track_insert_key(track, attack_startup + attack_active, true)


func _on_hit_landed(_hurtbox_hit: Hurtbox, kind: StringName) -> void:
	# The up slash shares the side hitbox.
	if kind == KIND_SIDE and _current_kind == KIND_UP:
		kind = KIND_UP
	_feel_hit()
	attack_connected.emit(kind)
	if kind == KIND_SIDE:
		_push(-facing * recoil_speed, recoil_time)
	elif kind == KIND_DOWN and (down_hit_bounces or _is_pogo_target(_hurtbox_hit)):
		_pogo()  # Upward recoil off whatever the down slash hit.


func _on_down_area_touched(area: Area2D) -> void:
	if not _is_pogo_target(area):
		return
	_feel_hit()
	attack_connected.emit(KIND_DOWN)
	_pogo()


func _is_pogo_target(area: Area2D) -> bool:
	var hitbox := area as Hitbox
	if hitbox != null and hitbox.pogo_able:
		return true
	for group in pogo_groups:
		if area.is_in_group(group) or (area.owner != null and area.owner.is_in_group(group)):
			return true
	return false


func _pogo() -> void:
	if _pogo_done:
		return
	_pogo_done = true
	velocity.y = pogo_velocity
	# The bounce is a fresh jump: holding jump keeps it full, releasing cuts it,
	# and the next swing is available right away so bounces chain.
	jump_cut_enabled = is_jump_held()
	_attack_cooldown_left = 0.0
	_coyote_left = 0.0
	_push_left = 0.0
	_hurt_anim_left = 0.0
	_last_wall_normal_x = 0.0
	_wall_coyote_left = 0.0
	_wall_coyote_normal_x = 0.0
	_air_dashes_left = air_dashes
	pogoed.emit()


func _push(velocity_x: float, seconds: float) -> void:
	_push_velocity_x = velocity_x
	_push_left = seconds


func _feel_hit() -> void:
	Events.hit_stop_requested.emit(hit_stop_duration)
	Events.camera_shake_requested.emit(hit_shake_strength, hit_shake_duration)
	if _hit_sfx.stream != null:
		_hit_sfx.play()


func _on_hurt(_amount: int, _source: Hitbox) -> void:
	if _dead:
		return
	velocity.y = hurt_knockback.y
	_push(-facing * hurt_knockback.x, hurt_stun_time)
	_hurt_anim_left = hurt_stun_time
	play_visual(ANIM_HURT, true)
	Events.camera_shake_requested.emit(0.5, 0.2)
	if _state_machine.get_state_name() == &"Dash":
		_state_machine.transition_to(free_state())  # A hit cancels the dash.


func _on_health_changed(current: int, maximum: int) -> void:
	health_changed.emit(current, maximum)
	Events.player_health_changed.emit(current, maximum)


func _on_health_died() -> void:
	if _dead:
		return
	_dead = true
	_hurt_anim_left = 0.0
	# Death usually arrives inside a physics callback (a Hitbox overlap), where
	# collision shapes can't be toggled, so clean up after the physics step.
	end_attack.call_deferred()
	_state_machine.set_physics_process(false)
	play_visual(ANIM_DIE, true)
	died.emit()
	Events.player_died.emit()


func _apply_facing() -> void:
	var flipped: bool = not is_equal_approx(facing, _applied_facing)
	_applied_facing = facing
	var art_sign := facing if art_faces_right else -facing
	_visual.scale = Vector2(_visual_scale_mod.x * art_sign, _visual_scale_mod.y)
	if flipped:
		_trigger_squash(Vector2(0.86, 1.04), 0.075)
		if turn_anim_duration > 0.0 and not _dead and _hurt_anim_left <= 0.0 \
				and _current_kind == &"" and not is_on_wall_only() \
				and _state_machine != null and _state_machine.get_state_name() != &"Dash":
			_turn_anim_left = turn_anim_duration
			play_visual(ANIM_TURN, true)


func _setup_blend_ghost() -> void:
	_blend_ghost = Sprite2D.new()
	_blend_ghost.name = &"BlendGhost"
	_blend_ghost.visible = false
	_blend_ghost.texture_filter = _sprite.texture_filter
	_visual.add_child(_blend_ghost)
	_visual.move_child(_blend_ghost, _sprite.get_index())


func _trigger_blend_ghost() -> void:
	if _blend_ghost == null or _sprite == null or _sprite.sprite_frames == null:
		return
	if anim_blend_fade <= 0.0 or anim_blend_alpha <= 0.0:
		return
	if not _sprite.sprite_frames.has_animation(_sprite.animation):
		return
	var frame_count := _sprite.sprite_frames.get_frame_count(_sprite.animation)
	if frame_count <= 0:
		return
	var tex := _sprite.sprite_frames.get_frame_texture(_sprite.animation, clampi(_sprite.frame, 0, frame_count - 1))
	if tex == null:
		return
	_blend_ghost.texture = tex
	_blend_ghost.position = _sprite.position
	_blend_ghost.offset = _sprite.offset
	_blend_ghost.scale = _sprite.scale
	_blend_ghost.rotation = _sprite.rotation
	_blend_ghost.flip_h = _sprite.flip_h
	_blend_ghost.flip_v = _sprite.flip_v
	_blend_ghost.modulate = Color(1.0, 1.0, 1.0, anim_blend_alpha)
	_blend_ghost.visible = true
	if _blend_tween != null and _blend_tween.is_valid():
		_blend_tween.kill()
	_blend_tween = create_tween()
	_blend_tween.tween_property(_blend_ghost, ^"modulate:a", 0.0, anim_blend_fade) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_blend_tween.tween_callback(_blend_ghost.hide)


func _trigger_squash(target: Vector2, duration: float) -> void:
	if not squash_stretch_enabled:
		return
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_set_visual_scale_mod(target)
	_squash_tween = create_tween()
	_squash_tween.tween_method(_set_visual_scale_mod, target, Vector2.ONE, duration) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _set_visual_scale_mod(scale_mod: Vector2) -> void:
	_visual_scale_mod = scale_mod
	var art_sign := facing if art_faces_right else -facing
	_visual.scale = Vector2(_visual_scale_mod.x * art_sign, _visual_scale_mod.y)


func get_approaching_wall_dir(distance: float = 24.0) -> float:
	if is_on_floor():
		return 0.0
	var axis := get_move_axis()
	if absf(axis) <= 0.1:
		return 0.0
	var dir := signf(axis)
	var space := get_world_2d().direct_space_state
	var origin := global_position + Vector2(0.0, -20.0)
	var query := PhysicsRayQueryParameters2D.create(
		origin,
		origin + Vector2(dir * distance, 0.0),
		1
	)
	query.exclude = [get_rid()]
	if not space.intersect_ray(query).is_empty():
		return dir
	return 0.0


## True when an airborne Ori is about to land: the down slash then bounces off the ground.
func _has_ground_below_for_pogo() -> bool:
	var space := get_world_2d().direct_space_state
	var origin := global_position + Vector2(0.0, -4.0)
	var query := PhysicsRayQueryParameters2D.create(
		origin,
		origin + Vector2(0.0, pogo_ground_ray_length),
		1
	)
	query.exclude = [get_rid()]
	return not space.intersect_ray(query).is_empty()


func _attach_player_light() -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.38, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.9),
		Color(0.92, 0.95, 1.0, 0.52),
		Color(0.80, 0.86, 0.95, 0.14),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var light_tex := GradientTexture2D.new()
	light_tex.gradient = grad
	light_tex.width = 256
	light_tex.height = 256
	light_tex.fill = GradientTexture2D.FILL_RADIAL
	light_tex.fill_from = Vector2(0.5, 0.5)
	light_tex.fill_to = Vector2(1.0, 0.5)

	var light := PointLight2D.new()
	light.position = Vector2(0.0, -20.0)
	light.texture = light_tex
	light.texture_scale = 1.75
	light.energy = 1.15
	light.color = Color(0.94, 0.96, 1.0, 1.0)
	light.range_z_max = 0
	add_child(light)

	var aura_mat := CanvasItemMaterial.new()
	aura_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var aura := Sprite2D.new()
	aura.position = Vector2(0.0, -20.0)
	aura.texture = light_tex
	aura.scale = Vector2(0.32, 0.32)
	aura.modulate = Color(1.0, 1.0, 1.0, 0.12)
	aura.material = aura_mat
	aura.show_behind_parent = true
	aura.z_index = -2
	add_child(aura)


func _find_sprite() -> AnimatedSprite2D:
	if _visual is AnimatedSprite2D:
		return _visual as AnimatedSprite2D
	for node: Node in _visual.find_children("*", "AnimatedSprite2D", true, false):
		return node as AnimatedSprite2D
	return null


func _slash_offset(kind: StringName) -> Vector2:
	return down_slash_offset if kind == KIND_DOWN else side_slash_offset


func _slash_radius(kind: StringName) -> float:
	return down_slash_width * 0.5 if kind == KIND_DOWN else side_slash_radius


func _slash_thickness(kind: StringName) -> float:
	return down_slash_thickness if kind == KIND_DOWN else side_slash_thickness


func _slash_arc_start(kind: StringName) -> float:
	if kind == KIND_DOWN:
		return down_slash_arc_start_deg
	return side_slash_arc_start_deg + _slash_turn(kind)


func _slash_arc_end(kind: StringName) -> float:
	if kind == KIND_DOWN:
		return down_slash_arc_end_deg
	return side_slash_arc_end_deg + _slash_turn(kind)


## The up slash is the side crescent turned so its arc middle points at up_slash_angle_deg.
func _slash_turn(kind: StringName) -> float:
	if kind != KIND_UP:
		return 0.0
	return up_slash_angle_deg - (side_slash_arc_start_deg + side_slash_arc_end_deg) * 0.5


## A fading copy of Visual left at Ori's current spot (dash trail).
func _spawn_afterimage() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var ghost := _visual.duplicate(0) as Node2D  # No scripts, signals or groups.
	parent.add_child(ghost)
	parent.move_child(ghost, get_index())  # Drawn behind Ori.
	ghost.global_transform = _visual.global_transform
	# Freeze painted copies on Ori's current frame (autoplay would start them animating).
	for node: Node in ghost.find_children("*", "AnimatedSprite2D", true, false):
		var ghost_sprite := node as AnimatedSprite2D
		ghost_sprite.stop()
		if _sprite != null:
			ghost_sprite.animation = _sprite.animation
			ghost_sprite.frame = _sprite.frame
	ghost.modulate = dash_afterimage_color
	var tween := ghost.create_tween()
	tween.tween_property(ghost, ^"modulate:a", 0.0, dash_afterimage_fade)
	tween.tween_callback(ghost.queue_free)
