extends "res://gorilla/player.gd"

signal air_jump_used(charges_before: int)
signal helmet_bonk_cleared

var lost_hands := [false, false]
var tracked:= [false, false]
var grip_held:= [false, false]
var patch_grip_index := -1
var jet_boosters_equipped := false
var spring_step_equipped := false
const SPRINGER_BODY := preload("res://springer/enemy.gd")
var tria_anchors: Array[Node3D] = [null, null]
var tria_center_pending := [false, false]
var springer_anchors: Array[Node3D] = [null, null]
var springer_contact_points := [Vector3.ZERO, Vector3.ZERO]
var springer_regrab_blocked := [false, false]

func _ready() -> void :
	super ()

	set_process(false)

func reset_motion() -> void :
	spring_step_hands.fill(false)
	clear_spring_step_pickup()
	clear_spring_step_ceiling()
	springer_anchors.fill(null)
	springer_regrab_blocked.fill(false)
	floor_on_ice = false
	body_on_ice = false
	ice_hand_contacts.fill(false)
	hand_on_ice = false
	ice_sliding = false
	previous_hand_positions = local_hand_positions()
	pushed_on_ice = false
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

func step(delta: float, quick_drop: bool = false, forward_boost: bool = false, full_direction: bool = false, abilities_enabled: bool = true, charged_boost:= false, b_held:= false, aimed_boost_held:= false, double_jump_enabled:= true, flight_requested := false) -> void :
	flight_active_this_step = false
	boost_bonk_window = maxf(0.0, boost_bonk_window - delta)
	if bonked and quick_drop:
		if helmet_equipped and abilities_enabled and not has_ground_contact():
			bonked = false
			helmet_bonk_cleared.emit()
		else:
			quick_drop = false
	double_jump_enabled = double_jump_enabled and abilities_enabled and (not bonked or propeller_hat_equipped)
	forward_boost = forward_boost and not bonked
	if not abilities_enabled:
		boost_elapsed = BOOST_WINDUP
		quick_drop = false
		forward_boost = false
	patch_time -= delta
	var grip_pressed := [false, false]
	for i in 2:
		var target:= left_hand if i == 0 else right_hand
		var follower:= left_hand_follower if i == 0 else right_hand_follower
		var controller:= target.get_parent() as XRController3D
		var pose:= controller.get_pose()
		var active: bool = not lost_hands[i] and controller.get_is_active() and pose != null and pose.tracking_confidence != XRPose.XR_TRACKING_CONFIDENCE_NONE
		if active and not tracked[i]:
			follower.global_position = target.global_position
			previous_hand_positions[i] = player.to_local(target.global_position)
		follower.collision_mask = 1 if active else 0
		tracked[i] = active
		var gripping := controller.get_is_active() and controller.get_float(&"grip") >= 0.65
		grip_pressed[i] = gripping and not grip_held[i]
		grip_held[i] = gripping
		spring_step_hands[i] = spring_step_equipped and abilities_enabled and active and gripping and controller.get_float(&"trigger") >= 0.65
		if not gripping or not active:
			springer_anchors[i] = null
			springer_regrab_blocked[i] = false
	for input_hand in 2:
		var target := left_hand if input_hand == 0 else right_hand
		var gripping: bool = grip_held[input_hand]
		if patch_grip_index == input_hand and (not gripping or not double_jump_enabled or patch_time <= 0.0):
			patch_hand = -1
			patch_grip_index = -1
		if not grip_pressed[input_hand] or not tracked[input_hand] or not double_jump_enabled or patch_hand >= 0 or air_jumps <= 0 or has_ground_contact():
			continue
		air_jump_used.emit(air_jumps)
		air_jumps = 0 if bonked else air_jumps - 1
		start_double_jump_patch(input_hand, target.global_position)
	var grounded:= has_ground_contact()
	if grounded:
		recharge_air_abilities()
	if charged_boost:
		quick_dropped = false
		if step_charged_boost(delta, forward_boost, full_direction, b_held, aimed_boost_held, grounded, abilities_enabled and not bonked, double_jump_enabled):
			boost_active_this_step = true
			return
	move_player(delta, quick_drop, - head.global_basis.z if forward_boost and not charged_boost else Vector3.ZERO, full_direction, double_jump_enabled, flight_requested and abilities_enabled)


func start_double_jump_patch(hand_index: int, target: Vector3) -> void:
	clear_spring_step_ceiling()
	patch_grip_index = hand_index
	patch_hand = hand_index
	patch_position = target
	# A downward fall should not carry into the moving platform or its push-off.
	player.velocity.y = maxf(0.0, player.velocity.y)
	if jet_boosters_equipped:
		player.velocity.x = 0.0
		player.velocity.z = 0.0
	patch_velocity = player.velocity
	patch_time = 1.0


func tria_supports_hand(index: int, target: Vector3) -> bool:
	var orb := tria_anchors[index]
	return is_instance_valid(orb) and (tria_center_pending[index] or target.y <= orb.global_position.y)


func has_ground_contact() -> bool:
	return player.is_on_floor() or hands_on_floor()

func hands_on_floor() -> bool:
	var contact:= KinematicCollision3D.new()
	for index in 2:
		if not tracked[index]:
			continue
		var target := left_hand if index == 0 else right_hand
		if tria_supports_hand(index, target.global_position) or is_instance_valid(springer_anchors[index]):
			return true
		var hand:= left_hand_follower if index == 0 else right_hand_follower
		if hand.test_move(hand.global_transform, Vector3.DOWN * 0.002 * player_size, contact, 0.0001 * player_size, true, 4):
			for hit in contact.get_collision_count():
				if contact.get_normal(hit).dot(Vector3.UP) >= cos(player.floor_max_angle):
					return true
	return false


func apply_hand_anchors(left_contact: KinematicCollision3D, right_contact: KinematicCollision3D, previous_hands: PackedVector3Array) -> void:
	var contacts := [left_contact, right_contact]
	for i in 2:
		var follower := left_hand_follower if i == 0 else right_hand_follower
		var target := left_hand if i == 0 else right_hand
		var springer := springer_anchors[i]
		if not tracked[i] or bonked:
			springer_anchors[i] = null
			continue
		var point: Vector3
		var tria := tria_anchors[i]
		if is_instance_valid(tria):
			springer_anchors[i] = null
			if not tria_supports_hand(i, target.global_position):
				continue
			if tria_center_pending[i]:
				point = tria.global_position
				tria_center_pending[i] = false
			else:
				point = follower.global_position
				point.y = maxf(point.y, tria.global_position.y)
		elif grip_held[i]:
			var contact: KinematicCollision3D = contacts[i]
			var touched := contact.get_collider() as SPRINGER_BODY if contact else null
			var contact_point := follower.global_position
			if not contact and not is_instance_valid(springer) and get_tree().has_group(&"springers"):
				var reach := target.global_position - previous_hands[i]
				if not reach.is_zero_approx():
					var direction := reach.normalized()
					var ray := PhysicsRayQueryParameters3D.create(previous_hands[i] - direction * 0.02 * player_size, target.global_position + direction * 0.06 * player_size, 1)
					var hit := get_viewport().world_3d.direct_space_state.intersect_ray(ray)
					touched = hit.get("collider") as SPRINGER_BODY
					if touched:
						contact_point = hit.position + hit.normal * 0.05 * player_size
			if not touched:
				springer_regrab_blocked[i] = false
			if not is_instance_valid(springer) and touched and not springer_regrab_blocked[i]:
				springer = touched
				springer_anchors[i] = springer
				springer_contact_points[i] = springer.to_local(contact_point)
			if not is_instance_valid(springer):
				continue
			point = springer.to_global(springer_contact_points[i])
			if target.global_position.distance_to(point) > 0.35 * player_size:
				springer_anchors[i] = null
				springer_regrab_blocked[i] = true
				continue
		else:
			continue
		follower.global_position = point
		ice_hand_contacts[i] = false
		hand_on_ice = ice_hand_contacts[0] or ice_hand_contacts[1]
		ground_hand_contact = true
		if i == 0:
			is_left_hand_colliding = true
		else:
			is_right_hand_colliding = true

