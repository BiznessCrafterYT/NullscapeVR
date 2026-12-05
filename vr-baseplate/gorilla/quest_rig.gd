extends "res://gorilla/player.gd"

signal air_jump_used(charges_before: int)
signal helmet_bonk_cleared

var squashed_hands := [false, false]
var tracked:= [false, false]
var grip_held:= [false, false]
var tria_hand_mask := [0, 0]

func _ready() -> void :
	super ()

	set_process(false)

func reset_motion() -> void :
	floor_on_ice = false
	hand_on_ice = false
	pad_quick_drop = false
	hand_release_time = 0.0
	charge_button = 0
	patch_hand = -1
	patch_contact = false
	ground_hand_contact = false
	patch_push = Vector3.ZERO
	player.velocity = Vector3.ZERO
	previous_position = player.global_position
	velocity_history.fill(Vector3.ZERO)
	velocity_index = 0
	velocity_average = Vector3.ZERO
	is_moving = false
	is_left_hand_colliding = false
	is_right_hand_colliding = false
	left_hand_follower.global_position = left_hand.global_position
	right_hand_follower.global_position = right_hand.global_position
	player_collision.global_position = head.global_position - Vector3.UP * collider_center_depth
	player.reset_physics_interpolation()
	left_hand_follower.reset_physics_interpolation()
	right_hand_follower.reset_physics_interpolation()

func step(delta: float, quick_drop: bool = false, forward_boost: bool = false, full_direction: bool = false, abilities_enabled: bool = true, charged_boost:= false, b_held:= false, x_held:= false, double_jump_enabled:= true) -> void :
	boost_bonk_window = maxf(0.0, boost_bonk_window - delta)
	if bonked and quick_drop:
		if helmet_equipped and abilities_enabled and not has_ground_contact():
			bonked = false
			helmet_bonk_cleared.emit()
		else:
			quick_drop = false
	double_jump_enabled = double_jump_enabled and abilities_enabled and not bonked
	forward_boost = forward_boost and not bonked
	if not abilities_enabled:
		boost_elapsed = BOOST_WINDUP
		quick_drop = false
		forward_boost = false
	patch_time -= delta
	for i in 2:
		var target:= left_hand if i == 0 else right_hand
		var follower:= left_hand_follower if i == 0 else right_hand_follower
		var controller:= target.get_parent() as XRController3D
		var pose:= controller.get_pose()
		var active: bool = not squashed_hands[i] and controller.get_is_active() and pose != null and pose.tracking_confidence != XRPose.XR_TRACKING_CONFIDENCE_NONE
		if active and not tracked[i]:
			follower.global_position = target.global_position
		follower.collision_mask = (1 | tria_hand_mask[i]) if active else 0
		tracked[i] = active
		var gripping:= active and controller.get_float(&"grip") >= 0.65
		var pressed: bool = gripping and not grip_held[i]
		grip_held[i] = gripping
		if patch_hand == i and ( not gripping or not double_jump_enabled or patch_time <= 0.0):
			patch_hand = -1
		if pressed and tria_hand_mask[i] == 0 and double_jump_enabled and patch_hand < 0 and air_jumps > 0 and not has_ground_contact():
			air_jump_used.emit(air_jumps)
			air_jumps -= 1
			patch_hand = i
			patch_position = target.global_position
			patch_velocity = player.velocity
			patch_time = 1.0
	var grounded:= has_ground_contact()
	if grounded:
		recharge_air_abilities()
	if charged_boost:
		quick_dropped = false
		if step_charged_boost(delta, forward_boost, full_direction, b_held, x_held, grounded, abilities_enabled and not bonked, double_jump_enabled):
			boost_active_this_step = true
			return
	move_player(delta, quick_drop, - head.global_basis.z if forward_boost and not charged_boost else Vector3.ZERO, full_direction, double_jump_enabled)


func has_ground_contact() -> bool:
	return player.is_on_floor() or hands_on_floor()

func hands_on_floor() -> bool:
	var contact:= KinematicCollision3D.new()
	for index in 2:
		if not tracked[index]:
			continue
		var hand:= left_hand_follower if index == 0 else right_hand_follower
		if hand.test_move(hand.global_transform, Vector3.DOWN * 0.002, contact, 0.0001, true, 4):
			for hit in contact.get_collision_count():
				if contact.get_normal(hit).dot(Vector3.UP) >= cos(player.floor_max_angle):
					return true
	return false
