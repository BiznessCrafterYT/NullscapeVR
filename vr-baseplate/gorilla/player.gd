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
var player_size := 1.0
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
var debuff_immune := false
var body_bonk_immune := false
var hand_panic := [false, false]
var helmet_equipped := false
var propeller_hat_equipped := false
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
var hunger_acceleration := Vector3.ZERO
const FLIGHT_UPWARD_LIMIT := 10.0
var flight_capacity := 0.0
var flight_remaining := 0.0
var flight_active_this_step := false

var velocity_history: Array[Vector3] = []
var previous_position: Vector3
var velocity_average: Vector3
var velocity_index: int

var is_moving: bool
var is_left_hand_colliding: bool
var is_right_hand_colliding: bool

func set_player_size(value: float, capsule: CapsuleShape3D, depth: float) -> void:
	var ratio := value / player_size
	player_size = value
	player_collision.shape = capsule
	collider_center_depth = depth - capsule.height * 0.5
	for follower in [left_hand_follower, right_hand_follower]:
		var collision := follower.get_node("CollisionShape3D") as CollisionShape3D
		# Keep physics body transforms unscaled; set the sphere's actual radius.
		var sphere := SphereShape3D.new()
		sphere.radius = 0.05 * value
		collision.shape = sphere
		collision.scale = Vector3.ONE
		collision.get_node("MeshInstance3D").scale = Vector3.ONE * 0.1 * value
		follower.safe_margin *= ratio
	for hand in [left_hand, right_hand]:
		hand.position *= ratio
	player.safe_margin *= ratio
	player.floor_snap_length *= ratio
	velocity_limit *= ratio
	ground_jump_speed = 0.0
	ground_jump_up = 0.0
	patch_hand = -1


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


func step_charged_boost(delta: float, pressed: bool, aimed: bool, b_held: bool, aimed_boost_held: bool, grounded: bool, enabled: bool, double_jump_enabled:= true) -> bool:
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
		charge_target = charge_start_velocity + forward * (5.0 * player_size * pow(2.0, - player.velocity.dot(forward) / (10.0 * player_size)))
		patch_hand = -1
		is_moving = false
	if not enabled or grounded:
		charge_button = 0
		player.velocity = charge_start_velocity
		return false
	var held:= aimed_boost_held if charge_button == 2 else b_held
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


var ice_skates_equipped := false
var skate_traction := true
var ice_sliding := false
var ice_carry := Vector2.ZERO
var ice_coasting := false
var ice_hand_contacts := [false, false]
var body_on_ice := false
const ICE_STOP_SPEED := 5.0
# Low-speed braking coefficients chosen to match the exponential slope
# at 5 m/s and reach zero smoothly, without a timer or speed snap.
const ICE_STOP_NO_SKATES := 0.944635446
const ICE_STOP_SKATES := 1.088658598
var ground_movement_multiplier := 1.0
var previous_hand_positions := PackedVector3Array()
var pushed_on_ice := false
var hand_on_ice := false
var floor_on_ice := false
var spring_step_hands := [false, false]
var spring_step_contact_y := [-INF, -INF]
var spring_step_floor_y := -INF
var spring_step_reach := 0.0
var spring_step_left_ground := false
var spring_step_air_jump := false
var spring_step_air_direction := Vector3.ZERO


func is_ice_contact(contact: KinematicCollision3D) -> bool:
	return contact != null and contact.get_collider() != null and contact.get_collider().has_meta(&"ice")


func resting_ice_contact(body: CharacterBody3D) -> KinematicCollision3D:
	var support := KinematicCollision3D.new()
	if body.test_move(body.global_transform, Vector3.DOWN * 0.002 * player_size, support, body.safe_margin, true):
		if is_floor_contact(support) and is_ice_contact(support):
			return support
	return null


func move_player(delta: float, quick_drop: bool = false, boost_direction:= Vector3.ZERO, full_direction:= false, double_jump_enabled:= true, flight_requested := false) -> void :
	player_collision.global_position = head.global_position - Vector3.UP * collider_center_depth

	var was_grounded := player.is_on_floor()
	apply_flight_gravity(delta, was_grounded, flight_requested and not bonked and not quick_drop)
	var hand_positions := local_hand_positions()
	var left_stroke := previous_hand_positions[0] - hand_positions[0]
	var right_stroke := previous_hand_positions[1] - hand_positions[1]
	previous_hand_positions = hand_positions
	var had_patch_contact:= patch_contact
	var had_ground_hand_contact:= ground_hand_contact
	move_followers(true, delta)
	if was_grounded or ground_hand_contact:
		update_spring_step_landing(true)
	var on_ice := hand_on_ice or body_on_ice or (was_grounded and floor_on_ice)
	if not on_ice and was_grounded:
		var traction := 1.0 - drag * delta * (1.0 - player.get_floor_angle())
		player.velocity.x *= traction
		player.velocity.z *= traction
		if not flight_active_this_step:
			player.velocity.y *= traction
	if ground_hand_contact and not had_ground_hand_contact:
		recharge_air_abilities()

	var left_hand_velocity = left_hand_follower.global_position - left_hand.global_position
	var right_hand_velocity = right_hand_follower.global_position - right_hand.global_position
	if hand_panic[0]:
		left_hand_velocity *= 1.1
		left_stroke *= 1.1
	if hand_panic[1]:
		right_hand_velocity *= 1.1
		right_stroke *= 1.1
	var movement = Vector3.ZERO

	if is_left_hand_colliding and is_right_hand_colliding:
		movement = (left_hand_velocity + right_hand_velocity) / 2
	else:
		movement = (left_hand_velocity if is_left_hand_colliding else Vector3.ZERO) + (right_hand_velocity if is_right_hand_colliding else Vector3.ZERO)

	var ice_push := Vector3.ZERO
	var ice_hand_push := false
	var solid_hand_push := false
	if not on_ice or patch_contact:
		ice_sliding = false
	if bonked and not (propeller_hat_equipped and patch_contact):
		is_moving = false
	elif hand_release_time > 0.0:
		hand_release_time = maxf(0.0, hand_release_time - delta)
		is_moving = false
	elif patch_contact:
		if bonked:
			# Only the virtual jump surface is usable while Bonked.
			movement = left_hand_velocity if patch_hand == 0 else right_hand_velocity
		patch_push = movement / delta
		player.velocity = air_jump_velocity(patch_push)
		if (spring_step_air_jump or spring_step_hands[patch_hand]) and patch_push.y > 0.0 and player.velocity.y > 0.0:
			if not spring_step_air_jump:
				spring_step_floor_y = patch_position.y
				spring_step_air_jump = true
			spring_step_air_direction = Vector3(patch_push.x, 0.0, patch_push.z).normalized()
		is_moving = true
	elif is_left_hand_colliding or is_right_hand_colliding:
		pushed_on_ice = hand_on_ice
		if hand_on_ice:
			# Use rig-relative horizontal strokes, not the follower error
			# caused by our own slide. Scale each actual ice contact separately.
			ice_hand_push = true
			if is_left_hand_colliding:
				ice_push += ice_hand_contribution(0, left_stroke, left_hand_velocity)
			if is_right_hand_colliding:
				ice_push += ice_hand_contribution(1, right_stroke, right_hand_velocity)
			if is_left_hand_colliding and is_right_hand_colliding:
				ice_push *= 0.5
			ice_push *= ground_movement_multiplier / delta
		else:
			# A non-ice handhold retains ordinary locomotion, even if the
			# body is still on ice.
			solid_hand_push = true
			player.velocity = movement * (ground_movement_multiplier / delta)
		is_moving = true
	elif is_moving:
		if had_patch_contact:
			player.velocity = air_jump_velocity(patch_push)
		elif pushed_on_ice:
			var launch := release_velocity()
			player.velocity.y = launch.y
		else:
			player.velocity = release_velocity()
		if had_ground_hand_contact and player.velocity.y > 0.0:
			record_ground_jump(player.velocity)
		pushed_on_ice = false
		is_moving = false

	if on_ice and not patch_contact and not solid_hand_push:
		step_ice(delta, ice_push, ice_hand_push)
	elif solid_hand_push:
		ice_sliding = false

	if is_moving and not patch_contact and player.velocity.y > 0.0 and not is_finite(spring_step_floor_y):
		arm_ground_spring_step(0, left_stroke.y)
		arm_ground_spring_step(1, right_stroke.y)

	var takeoff_velocity:= player.velocity
	quick_dropped = quick_drop and not bonked and not was_grounded and player.velocity.y > -10.0 * player_size
	if quick_dropped:
		pad_quick_drop = true
		player.velocity.y = -10.0 * player_size
	var forward:= boost_direction if full_direction else Vector3(boost_direction.x, 0.0, boost_direction.z)
	if not was_grounded and not ground_hand_contact and not forward.is_zero_approx() and spend_boost(double_jump_enabled):

		forward = forward.normalized()
		var forward_speed:= player.velocity.dot(forward)
		boost_impulse = forward * (5.0 * player_size * pow(2.0, - forward_speed / (10.0 * player_size)))
		boost_elapsed = 0.0
		boost_bonk_window = BOOST_BONK_SECONDS
		boost_launched.emit()
	boost_active_this_step = boost_elapsed < BOOST_WINDUP
	if boost_active_this_step:
		var previous:= smoothstep(0.0, BOOST_WINDUP, boost_elapsed)
		boost_elapsed = minf(BOOST_WINDUP, boost_elapsed + delta)
		player.velocity += boost_impulse * (smoothstep(0.0, BOOST_WINDUP, boost_elapsed) - previous)
	player.velocity += hunger_acceleration * delta
	var impact_velocity := player.velocity
	var start_y := player.global_position.y
	player.move_and_slide()
	finish_spring_step(start_y)
	floor_on_ice = false
	body_on_ice = false
	for i in player.get_slide_collision_count():
		var contact := player.get_slide_collision(i)
		if is_ice_contact(contact):
			body_on_ice = true
			if is_floor_contact(contact):
				floor_on_ice = true
	if player.is_on_floor() and not floor_on_ice:
		# Floor snapping may keep standing contact without reporting a slide collision.
		floor_on_ice = resting_ice_contact(player) != null
	body_on_ice = body_on_ice or floor_on_ice
	check_bonk_impact(impact_velocity)
	if not instrument_pull.is_zero_approx():
		var pull_collision := player.move_and_collide(instrument_pull * delta)
		if pull_collision:
			player.move_and_collide(pull_collision.get_remainder().slide(pull_collision.get_normal()))
	if player.is_on_floor():
		recharge_flight()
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
	# The second sweep follows the moving rig and may briefly report no
	# contact while the hand is still pushing. Keep the launch latched.
	update_spring_step_landing(player.is_on_floor() or pushed_on_ground or ground_hand_contact)
	patch_contact = pushed_on_patch
	ground_hand_contact = pushed_on_ground

	store_velocities(delta, on_ice and not patch_contact and not solid_hand_push, ice_push)


func arm_ground_spring_step(hand: int, stroke_y: float) -> void:
	if not spring_step_hands[hand] or stroke_y <= 0.0 or not is_finite(spring_step_contact_y[hand]):
		return
	spring_step_floor_y = maxf(spring_step_floor_y, spring_step_contact_y[hand])
	spring_step_air_jump = false
	spring_step_left_ground = false


func update_spring_step_landing(supported: bool) -> void:
	if spring_step_reach == 0.0 and not is_finite(spring_step_floor_y):
		return
	if not supported:
		spring_step_left_ground = true
	elif spring_step_left_ground:
		clear_spring_step_pickup()
		clear_spring_step_ceiling()


func clear_spring_step_pickup() -> void:
	spring_step_reach = 0.0
	spring_step_left_ground = false


func clear_spring_step_ceiling() -> void:
	spring_step_floor_y = -INF
	spring_step_air_jump = false


func finish_spring_step(start_y: float) -> void:
	if not is_finite(spring_step_floor_y):
		return
	if player.velocity.y <= 0.0 or (bonked and not (propeller_hat_equipped and spring_step_air_jump)):
		clear_spring_step_ceiling()
		return
	# The calibrated capsule ends at the feet. Controller poses can be
	# anywhere above or below them once the launch gesture is released.
	var capsule := player_collision.shape as CapsuleShape3D
	var feet_y := player_collision.global_position.y - capsule.height * 0.5
	var ceiling := spring_step_floor_y + player_size
	if feet_y < ceiling:
		return
	var overshoot := minf(feet_y - ceiling, player.global_position.y - start_y)
	if overshoot > 0.0:
		player.move_and_collide(Vector3.DOWN * overshoot)
	var horizontal := Vector3(player.velocity.x, 0.0, player.velocity.z)
	# Double jumps retain their patch aim. Ground pushes follow actual travel.
	var direction := horizontal
	if spring_step_air_jump and not spring_step_air_direction.is_zero_approx():
		direction = spring_step_air_direction
	if direction.is_zero_approx():
		direction = -head.global_basis.z
		direction.y = 0.0
		if direction.is_zero_approx():
			# Looking directly up or down still leaves a horizontal right axis.
			direction = Vector3.UP.cross(head.global_basis.x)
	player.velocity = spring_step_velocity(player.velocity, direction.normalized())
	# A double jump can redirect but never grants extra pickup reach.
	if not spring_step_air_jump:
		spring_step_reach = player_size
	# A release on the following tick must not replay the pre-redirect jump.
	is_moving = false
	if spring_step_air_jump and patch_hand >= 0:
		# The patch would otherwise reapply its upward push on the next step.
		patch_hand = -1
		patch_contact = false
	clear_spring_step_ceiling()


static func spring_step_velocity(velocity: Vector3, direction: Vector3) -> Vector3:
	return Vector3(velocity.x, 0.0, velocity.z) + direction * maxf(0.0, velocity.y)


func add_flight_time(seconds: float) -> void:
	flight_capacity += seconds
	flight_remaining += seconds


func recharge_flight() -> void:
	flight_remaining = flight_capacity


func apply_flight_gravity(delta: float, grounded: bool, requested: bool) -> void:
	var flight_time := minf(delta, flight_remaining) if requested else 0.0
	flight_active_this_step = flight_time > 0.0
	var gravity := 9.8 * gravity_scale * player_size
	if flight_active_this_step:
		var limit := maxf(FLIGHT_UPWARD_LIMIT * player_size, player.velocity.y)
		player.velocity.y = minf(limit, player.velocity.y + gravity * flight_time)
		flight_remaining = maxf(0.0, flight_remaining - flight_time)
	if not grounded or flight_active_this_step:
		player.velocity.y -= gravity * (delta - flight_time)


func ice_palm_down(index: int) -> bool:
	var hand := left_hand if index == 0 else right_hand
	# OpenXR grip pose +X faces away from the left palm and into the right.
	var palm := hand.global_basis.x.normalized() * (1.0 if index == 0 else -1.0)
	return palm.dot(Vector3.DOWN) > 0.0


func ice_hand_multiplier(index: int) -> Vector3:
	if not ice_hand_contacts[index]:
		return Vector3.ONE
	var skates := ice_skates_equipped and skate_traction
	var down := ice_palm_down(index)
	var horizontal := (0.8 if down else 0.6) if skates else (0.4 if down else 0.2)
	return Vector3(horizontal, 0.0 if down else 0.5, horizontal)


func ice_hand_contribution(index: int, stroke: Vector3, follower_error: Vector3) -> Vector3:
	if not ice_hand_contacts[index]:
		return follower_error
	var world_stroke := player.global_basis * stroke
	return Vector3(world_stroke.x, follower_error.y, world_stroke.z) * ice_hand_multiplier(index)


func ice_braking() -> bool:
	return body_on_ice or floor_on_ice or (ice_hand_contacts[0] and ice_palm_down(0)) or (ice_hand_contacts[1] and ice_palm_down(1))


func ice_coast_speed(speed: float, delta: float, braking: bool, skates: bool) -> float:
	if speed <= 0.0 or delta <= 0.0:
		return maxf(speed, 0.0)
	var retention := (0.4 if skates else 0.8) if braking else 0.9
	var k := -log(retention)
	var threshold := ICE_STOP_SPEED * player_size
	# Integrate the high-speed portion exactly, even on a frame that
	# crosses the threshold.
	if speed > threshold:
		var crossing := log(speed / threshold) / k
		if crossing >= delta:
			return speed * exp(-k * delta)
		delta -= crossing
		speed = threshold
	# Below the threshold let w = sqrt(speed / threshold).
	# dw/dt = -((k-a)*w + a)/2. This joins the exponential with
	# matching acceleration at w=1, and reaches zero with zero slope.
	var a := ICE_STOP_SKATES if skates else ICE_STOP_NO_SKATES
	var b := k - a
	var w := sqrt(speed / threshold)
	if absf(b) < 0.000001:
		w -= a * delta * 0.5
	else:
		w = (w + a / b) * exp(-b * delta * 0.5) - a / b
	return threshold * pow(clampf(w, 0.0, 1.0), 2.0)


func ice_drag_vector(momentum: Vector2, delta: float) -> Vector2:
	var speed := momentum.length()
	if speed <= 0.0:
		return Vector2.ZERO
	var next_speed := ice_coast_speed(speed, delta, ice_braking(), ice_skates_equipped and skate_traction)
	return momentum * (next_speed / speed)


func step_ice(delta: float, push: Vector3, hand_push := false) -> void:
	var result := Vector2(player.velocity.x, player.velocity.z)
	if not ice_sliding:
		ice_sliding = true
		ice_carry = result
		ice_coasting = true
	if push.length_squared() < 0.01 * player_size * player_size:
		ice_coasting = true
		result = ice_drag_vector(result, delta)
		# A completed stroke becomes the carry for the next stroke.
		ice_carry = result
	else:
		# A sustained stroke adds only to the carry, not to itself every frame.
		if ice_coasting:
			ice_carry = result
		ice_coasting = false
		ice_carry = ice_drag_vector(ice_carry, delta)
		result = ice_carry + Vector2(push.x, push.z)
	if hand_push or not is_zero_approx(push.y):
		# Same direct vertical assignment as ordinary hand locomotion;
		# release history already contains the palm-adjusted vertical push.
		player.velocity.y = push.y
	player.velocity.x = result.x
	player.velocity.z = result.y


func local_hand_positions() -> PackedVector3Array:
	return PackedVector3Array([player.to_local(left_hand.global_position), player.to_local(right_hand.global_position)])


func release_velocity() -> Vector3:
	if velocity_average.length() <= velocity_limit:
		return Vector3.ZERO
	var launch := (jump_multiplier * velocity_average).limit_length(max_jump_speed)
	if launch.y > 0.0:
		launch.y *= upward_release_multiplier
	return launch


func check_bonk_impact(incoming: Vector3) -> void:
	if boost_bonk_window <= 0.0:
		return
	for index in player.get_slide_collision_count():
		var normal := player.get_slide_collision(index).get_normal()
		if is_bonk_contact(normal, incoming):
			start_bonk(incoming)
			return


func is_bonk_contact(normal: Vector3, incoming: Vector3) -> bool:
	return normal.dot(Vector3.UP) < cos(player.floor_max_angle) and incoming.dot(normal) < -0.5 * player_size


func start_bonk(incoming: Vector3, part := -1) -> void:
	if debuff_immune or (body_bonk_immune if part < 0 else hand_panic[part]):
		return
	if bonked:
		return
	if helmet_equipped:
		var horizontal := Vector3(incoming.x, 0.0, incoming.z)
		if horizontal.is_zero_approx():
			horizontal = -head.global_basis.z
			horizontal.y = 0.0
		player.velocity = Vector3.UP * incoming.length() - horizontal.normalized() * 2.0 * player_size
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


	var additional_force = Vector3.DOWN * 2 * 9.8 * player_size * delta * delta if include_velocity else Vector3.ZERO

	left_hand_follower.velocity = (left_hand.global_position - left_hand_follower.global_position) + additional_force
	right_hand_follower.velocity = (right_hand.global_position - right_hand_follower.global_position) + additional_force

	var previous_hands := PackedVector3Array([left_hand_follower.global_position, right_hand_follower.global_position])
	var left_hand_collision = left_hand_follower.move_and_collide(left_hand_follower.velocity, false, 1e-07 * player_size, true)
	var right_hand_collision = right_hand_follower.move_and_collide(right_hand_follower.velocity, false, 1e-07 * player_size, true)
	# A sweep can stop at the floor without returning the resting contact.
	if not left_hand_collision and left_hand.global_position.y < left_hand_follower.global_position.y:
		left_hand_collision = resting_ice_contact(left_hand_follower)
	if not right_hand_collision and right_hand.global_position.y < right_hand_follower.global_position.y:
		right_hand_collision = resting_ice_contact(right_hand_follower)

	if include_velocity and boost_bonk_window > 0.0:
		var hand_contacts := [left_hand_collision, right_hand_collision]
		for i in hand_contacts.size():
			var contact: KinematicCollision3D = hand_contacts[i]
			if contact and not hand_panic[i] and is_bonk_contact(contact.get_normal(), player.velocity):
				start_bonk(player.velocity, i)
				break

	is_left_hand_colliding = left_hand_collision != null
	is_right_hand_colliding = right_hand_collision != null
	ice_hand_contacts[0] = is_ice_contact(left_hand_collision)
	ice_hand_contacts[1] = is_ice_contact(right_hand_collision)
	hand_on_ice = ice_hand_contacts[0] or ice_hand_contacts[1]
	ground_hand_contact = is_floor_contact(left_hand_collision) or is_floor_contact(right_hand_collision)
	if include_velocity:
		spring_step_contact_y[0] = left_hand_collision.get_position().y if spring_step_hands[0] and is_floor_contact(left_hand_collision) else -INF
		spring_step_contact_y[1] = right_hand_collision.get_position().y if spring_step_hands[1] and is_floor_contact(right_hand_collision) else -INF
	apply_hand_anchors(left_hand_collision, right_hand_collision, previous_hands)
	patch_contact = false
	if patch_hand < 0:
		return
	var follower:= left_hand_follower if patch_hand == 0 else right_hand_follower
	var target:= left_hand if patch_hand == 0 else right_hand
	var offset:= target.global_position - patch_position
	if Vector2(offset.x, offset.z).length_squared() > (0.45 * player_size) ** 2 or offset.y > 0.005 * player_size:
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
	previous_hand_positions = local_hand_positions()
	for i in range(velocity_history_size):
		velocity_history.append(Vector3.ZERO)
	previous_position = player.global_position

func store_velocities(delta: float, on_ice := false, push := Vector3.ZERO) -> void :
	velocity_index = (velocity_index + 1) % velocity_history_size
	var oldest_velocity:= velocity_history[velocity_index]
	var current_velocity:= (player.global_position - previous_position) / delta
	# Never amplify carried horizontal speed in the release history.
	if on_ice:
		current_velocity = push
	velocity_average += (current_velocity - oldest_velocity) / float(velocity_history_size);
	velocity_history[velocity_index] = current_velocity
	previous_position = player.global_position


