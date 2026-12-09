extends Node

signal boost_launched

@export var upward_release_multiplier: float = 1.0
@export var max_jump_speed: float = 7
@export var drag: float = 1
@export var jump_multiplier: float = 1
@export var velocity_limit: float = 0.4
@export var velocity_history_size: int = 8

@onready var player: CharacterBody3D = $Player
var collider_center_depth:= 0.25
@onready var player_collision: CollisionShape3D = $Player / Collision
@onready var head: Node3D = $Player / XROrigin3D / Head
@onready var left_hand: Node3D = $Player / XROrigin3D / LeftHand / Follow
@onready var right_hand: Node3D = $Player / XROrigin3D / RightHand / Follow
@onready var left_hand_follower: CharacterBody3D = $LeftHandFollower
@onready var right_hand_follower: CharacterBody3D = $RightHandFollower


const BOOST_WINDUP:= 0.15
var quick_dropped:= false
var instrument_pull := Vector3.ZERO
var pad_quick_drop := false
var boost_active_this_step := false
var boost_bonk_window := 0.0
var bonked := false
var helmet_equipped := false
const BOOST_BONK_SECONDS := 1.5
var hourglass_equipped:= false
var max_air_jumps:= 0
var air_jumps:= 0
var patch_hand:= -1
var patch_position:= Vector3.ZERO
var patch_velocity:= Vector3.ZERO
var patch_time:= 0.0
var patch_contact:= false
var patch_push:= Vector3.ZERO
var ground_jump_speed:= 0.0
var ground_jump_up:= 0.0
var ground_hand_contact:= false
var boost_elapsed:= BOOST_WINDUP
var boost_impulse:= Vector3.ZERO
var boost_ready:= true
var charge_button:= 0
var charge_elapsed:= 0.0
var charge_target:= Vector3.ZERO
var charge_start_velocity:= Vector3.ZERO
var charge_origin:= Vector3.ZERO
var hand_release_time:= 0.0
var gravity_scale:= 1.0

var velocity_history: Array[Vector3] = []
var previous_position: Vector3
var velocity_average: Vector3
var velocity_index: int

var is_moving: bool
var is_left_hand_colliding: bool
var is_right_hand_colliding: bool

func _ready() -> void :
	init()

func _process(delta: float) -> void :
	move_player(delta)

func recharge_air_abilities() -> void :
	air_jumps = max_air_jumps
	patch_hand = -1
	patch_contact = false
	patch_push = Vector3.ZERO
	boost_elapsed = BOOST_WINDUP
	boost_ready = true

func spend_boost(double_jump_enabled:= true) -> bool:
	if boost_elapsed < BOOST_WINDUP:
		return false
	if boost_ready:
		boost_ready = false
		return true
	if double_jump_enabled and hourglass_equipped and air_jumps > 0:
		air_jumps = 0
		patch_hand = -1
		return true
	return false


func step_charged_boost(delta: float, pressed: bool, aimed: bool, b_held: bool, x_held: bool, grounded: bool, enabled: bool, double_jump_enabled:= true) -> bool:
	if charge_button == 0:
		if not enabled or not pressed or grounded:
			return false
		var forward:= - head.global_basis.z
		if not aimed:
			forward.y = 0.0
		if forward.is_zero_approx() or not spend_boost(double_jump_enabled):
			return false
		forward = forward.normalized()
		charge_button = 2 if aimed else 1
		charge_elapsed = 0.0
		charge_origin = player.global_position
		charge_start_velocity = player.velocity
		charge_target = charge_start_velocity + forward * (5.0 * pow(2.0, - player.velocity.dot(forward) / 10.0))
		patch_hand = -1
		is_moving = false
	if not enabled or grounded:
		charge_button = 0
		player.velocity = charge_start_velocity
		return false
	var held:= x_held if charge_button == 2 else b_held
	if held and charge_elapsed < 1.2:
		charge_elapsed = minf(1.2, charge_elapsed + delta)
		player.global_position = charge_origin
		player.velocity = Vector3.ZERO
		if charge_elapsed < 1.2:
			return true
	var multiplier:= 1.0 + 0.25 * clampi(floori((charge_elapsed + 1e-05) / 0.3), 0, 4)
	boost_bonk_window = BOOST_BONK_SECONDS
	boost_launched.emit()
	player.velocity = charge_target * multiplier
	if charge_button == 1:
		player.velocity.y = charge_target.y
	charge_button = 0
	hand_release_time = maxf(hand_release_time, delta)
	return true


const ICE_DECELERATION := 1.0
var ice_effect := 1.0
var hand_on_ice := false
var floor_on_ice := false


func is_ice_contact(contact: KinematicCollision3D) -> bool:
	return contact != null and contact.get_collider() != null and contact.get_collider().has_meta(&"ice")


func move_player(delta: float, quick_drop: bool = false, boost_direction:= Vector3.ZERO, full_direction:= false, double_jump_enabled:= true) -> void :
	player_collision.global_position = head.global_position - Vector3.UP * collider_center_depth

	if not player.is_on_floor():
		player.velocity += Vector3.DOWN * delta * 9.8 * gravity_scale
	elif not floor_on_ice:
		player.velocity *= 1 - (drag * delta * (1 - player.get_floor_angle()))
	var had_patch_contact:= patch_contact
	var had_ground_hand_contact:= ground_hand_contact
	move_followers(true, delta)
	if player.is_on_floor() and floor_on_ice and not hand_on_ice:
		var horizontal := Vector2(player.velocity.x, player.velocity.z)
		var normal_traction := horizontal * (1.0 - drag * delta * (1.0 - player.get_floor_angle()))
		var ice_traction := horizontal.move_toward(Vector2.ZERO, ICE_DECELERATION * delta)
		horizontal = normal_traction.lerp(ice_traction, ice_effect)
		player.velocity.x = horizontal.x
		player.velocity.z = horizontal.y
	if ground_hand_contact and not had_ground_hand_contact:
		recharge_air_abilities()

	var left_hand_velocity = left_hand_follower.global_position - left_hand.global_position
	var right_hand_velocity = right_hand_follower.global_position - right_hand.global_position
	var movement = Vector3.ZERO

	if is_left_hand_colliding and is_right_hand_colliding:
		movement = (left_hand_velocity + right_hand_velocity) / 2
	else:
		movement = (left_hand_velocity if is_left_hand_colliding else Vector3.ZERO) + (right_hand_velocity if is_right_hand_colliding else Vector3.ZERO)

	var was_grounded:= player.is_on_floor()
	if bonked:
		is_moving = false
	elif hand_release_time > 0.0:
		hand_release_time = maxf(0.0, hand_release_time - delta)
		is_moving = false
	elif patch_contact:
		patch_push = movement / delta
		player.velocity = air_jump_velocity(patch_push)
		is_moving = true
	elif hand_on_ice:
		# Hand penetration correction on ice is support, not a launch impulse.
		var horizontal := Vector2(player.velocity.x, player.velocity.z)
		var target := Vector2(movement.x, movement.z) / delta
		var sliding := horizontal.move_toward(target, ICE_DECELERATION * delta)
		var traction := target.lerp(sliding, ice_effect)
		player.velocity.x = traction.x
		player.velocity.z = traction.y
		if ground_hand_contact:
			player.velocity.y = maxf(0.0, player.velocity.y)
		is_moving = false
	elif is_left_hand_colliding or is_right_hand_colliding:
		player.velocity = movement / delta
		is_moving = true
	elif is_moving:
		if had_patch_contact:
			player.velocity = air_jump_velocity(patch_push)
		else:
			player.velocity = Vector3.ZERO
			if velocity_average.length() > velocity_limit:
				player.velocity = (jump_multiplier * velocity_average).limit_length(max_jump_speed)
				if player.velocity.y > 0.0:
					player.velocity.y *= upward_release_multiplier
			if had_ground_hand_contact and player.velocity.y > 0.0:
				record_ground_jump(player.velocity)
		is_moving = false

	var takeoff_velocity:= player.velocity
	quick_dropped = quick_drop and not bonked and not was_grounded and player.velocity.y > -10.0
	if quick_dropped:
		pad_quick_drop = true
		player.velocity.y = -10.0
	var forward:= boost_direction if full_direction else Vector3(boost_direction.x, 0.0, boost_direction.z)
	if not was_grounded and not ground_hand_contact and not forward.is_zero_approx() and spend_boost(double_jump_enabled):

		forward = forward.normalized()
		var forward_speed:= player.velocity.dot(forward)
		boost_impulse = forward * (5.0 * pow(2.0, - forward_speed / 10.0))
		boost_elapsed = 0.0
		boost_bonk_window = BOOST_BONK_SECONDS
		boost_launched.emit()
	boost_active_this_step = boost_elapsed < BOOST_WINDUP
	if boost_active_this_step:
		var previous:= smoothstep(0.0, BOOST_WINDUP, boost_elapsed)
		boost_elapsed = minf(BOOST_WINDUP, boost_elapsed + delta)
		player.velocity += boost_impulse * (smoothstep(0.0, BOOST_WINDUP, boost_elapsed) - previous)
	var impact_velocity := player.velocity
	player.move_and_slide()
	floor_on_ice = false
	for i in player.get_slide_collision_count():
		var contact := player.get_slide_collision(i)
		if is_floor_contact(contact) and is_ice_contact(contact):
			floor_on_ice = true
	check_bonk_impact(impact_velocity)
	if not instrument_pull.is_zero_approx():
		var pull_collision := player.move_and_collide(instrument_pull * delta)
		if pull_collision:
			player.move_and_collide(pull_collision.get_remainder().slide(pull_collision.get_normal()))
	if player.is_on_floor():
		bonked = false
		boost_bonk_window = 0.0
	if player.is_on_floor() and not was_grounded:
		recharge_air_abilities()
	elif was_grounded and not player.is_on_floor() and takeoff_velocity.y > 0.0:
		record_ground_jump(takeoff_velocity)

	if patch_hand >= 0:
		patch_position += patch_velocity * delta
	var pushed_on_patch:= patch_contact
	var pushed_on_ground:= ground_hand_contact
	move_followers(false, delta)
	patch_contact = pushed_on_patch
	ground_hand_contact = pushed_on_ground

	store_velocities(delta)

func check_bonk_impact(incoming: Vector3) -> void:
	if boost_bonk_window <= 0.0:
		return
	for index in player.get_slide_collision_count():
		var normal := player.get_slide_collision(index).get_normal()
		if is_bonk_contact(normal, incoming):
			start_bonk(incoming)
			return


func is_bonk_contact(normal: Vector3, incoming: Vector3) -> bool:
	return normal.dot(Vector3.UP) < cos(player.floor_max_angle) and incoming.dot(normal) < -0.5


func start_bonk(incoming: Vector3) -> void:
	if bonked:
		return
	if helmet_equipped:
		var horizontal := Vector3(incoming.x, 0.0, incoming.z)
		if horizontal.is_zero_approx():
			horizontal = -head.global_basis.z
			horizontal.y = 0.0
		player.velocity = Vector3.UP * incoming.length() - horizontal.normalized() * 2.0
	else:
		player.velocity = Vector3(-incoming.x, absf(incoming.y) * 0.1, -incoming.z)
	bonked = true
	pad_quick_drop = false
	boost_bonk_window = 0.0
	boost_elapsed = BOOST_WINDUP
	charge_button = 0
	patch_hand = -1
	patch_contact = false
	is_moving = false
	velocity_average = Vector3.ZERO
	velocity_history.fill(Vector3.ZERO)


func move_followers(include_velocity: bool, delta: float) -> void :
	delta = clampf(delta, 0.0005, 1)


	var additional_force = Vector3.DOWN * 2 * 9.8 * delta * delta if include_velocity else Vector3.ZERO

	left_hand_follower.velocity = (left_hand.global_position - left_hand_follower.global_position) + additional_force
	right_hand_follower.velocity = (right_hand.global_position - right_hand_follower.global_position) + additional_force

	var previous_hands := PackedVector3Array([left_hand_follower.global_position, right_hand_follower.global_position])
	var left_hand_collision = left_hand_follower.move_and_collide(left_hand_follower.velocity, false, 1e-07, true)
	var right_hand_collision = right_hand_follower.move_and_collide(right_hand_follower.velocity, false, 1e-07, true)

	if include_velocity and boost_bonk_window > 0.0:
		for contact in [left_hand_collision, right_hand_collision]:
			if contact and is_bonk_contact(contact.get_normal(), player.velocity):
				start_bonk(player.velocity)
				break

	is_left_hand_colliding = left_hand_collision != null
	is_right_hand_colliding = right_hand_collision != null
	hand_on_ice = (is_left_hand_colliding or is_right_hand_colliding) and (
		(not is_left_hand_colliding or is_ice_contact(left_hand_collision)) and
		(not is_right_hand_colliding or is_ice_contact(right_hand_collision)))
	ground_hand_contact = is_floor_contact(left_hand_collision) or is_floor_contact(right_hand_collision)
	apply_hand_anchors(left_hand_collision, right_hand_collision, previous_hands)
	patch_contact = false
	if patch_hand < 0:
		return
	var follower:= left_hand_follower if patch_hand == 0 else right_hand_follower
	var target:= left_hand if patch_hand == 0 else right_hand
	var offset:= target.global_position - patch_position
	if Vector2(offset.x, offset.z).length_squared() > 0.45 ** 2 or offset.y > 0.005:
		return
	if (is_left_hand_colliding if patch_hand == 0 else is_right_hand_colliding):
		return
	follower.global_position = patch_position
	patch_contact = true
	if patch_hand == 0:
		is_left_hand_colliding = true
	else:
		is_right_hand_colliding = true

func apply_hand_anchors(_left_contact: KinematicCollision3D, _right_contact: KinematicCollision3D, _previous_hands: PackedVector3Array) -> void:
	pass


func is_floor_contact(contact: KinematicCollision3D) -> bool:
	return contact != null and contact.get_normal().dot(Vector3.UP) >= cos(player.floor_max_angle)

func record_ground_jump(velocity: Vector3) -> void :
	ground_jump_speed = velocity.length()
	ground_jump_up = velocity.y

func air_jump_velocity(push: Vector3) -> Vector3:
	var result:= (patch_velocity + push).limit_length(maxf(ground_jump_speed, patch_velocity.length()))
	result.y = minf(result.y, maxf(ground_jump_up, patch_velocity.y))
	return result

func init() -> void :
	for i in range(velocity_history_size):
		velocity_history.append(Vector3.ZERO)
	previous_position = player.global_position

func store_velocities(delta: float) -> void :
	velocity_index = (velocity_index + 1) % velocity_history_size
	var oldest_velocity:= velocity_history[velocity_index]
	var current_velocity:= (player.global_position - previous_position) / delta
	velocity_average += (current_velocity - oldest_velocity) / float(velocity_history_size);
	velocity_history[velocity_index] = current_velocity
	previous_position = player.global_position
