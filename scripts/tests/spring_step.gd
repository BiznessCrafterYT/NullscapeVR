extends SceneTree


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var rig = preload("res://gorilla/player_container.tscn").instantiate()
	var tracker := XRControllerTracker.new()
	tracker.name = &"left_hand"
	tracker.set_pose(&"grip", Transform3D.IDENTITY, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(tracker)
	root.add_child(rig)
	rig.spring_step_equipped = true
	var floor_body := StaticBody3D.new()
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = Vector3(30,1,30)
	floor_body.add_child(box)
	floor_body.position.y = -0.5
	root.add_child(floor_body)
	rig.player.position.y = 0.002
	rig.head.position.y = 0.55
	rig.left_hand.position = Vector3(-0.45,0.05,0)
	rig.right_hand.position = Vector3(0.45,0.3,0)
	rig.reset_motion()
	await physics_frame
	await physics_frame
	# Only squeeze both inputs for one frame of the stroke. The hands
	# remain below the feet when the capsule crosses one meter.
	rig.head.rotation_degrees = Vector3(35, -90, 0)
	const DT := 1.0 / 90.0
	var redirected := false
	for i in 16:
		tracker.set_input(&"grip", 1.0 if i == 1 else 0.0)
		tracker.set_input(&"trigger", 1.0 if i == 1 else 0.0)
		rig.left_hand.position.y = 0.05 - min(i + 1, 7) * 0.085 + (0.02 if i >= 7 else 0.0)
		var before: Vector3 = rig.player.velocity
		rig.step(DT)
		if i == 1:
			assert(rig.spring_step_pickup_hands[0])
		if not redirected and rig.player.velocity.x > 1.0:
			assert(is_equal_approx(rig.player.position.y, 1.0))
			assert(is_zero_approx(rig.player.velocity.y))
			assert(is_equal_approx(rig.player.velocity.x, before.y - 9.8 * DT))
			redirected = true
		await physics_frame
	assert(redirected and rig.player.velocity.y < 0.0)
	rig.reset_motion()
	assert(not rig.spring_step_pickup_hands[0])
	# The existing 3-4-5 travel vector wins over camera direction.
	rig.spring_step_floor_y = 2.0
	rig.player_collision.global_position.y = 3.29
	rig.player.velocity = Vector3(3, 10, 4)
	rig.finish_spring_step(rig.player.position.y)
	assert(rig.player.velocity == Vector3(3, 10, 4))
	rig.player_collision.global_position.y = 3.31
	rig.finish_spring_step(rig.player.position.y)
	assert(rig.player.velocity.is_equal_approx(Vector3(9, 0, 12)))
	assert(not is_finite(rig.spring_step_floor_y))
	XRServer.remove_tracker(tracker)
	print("Spring Step checks passed")
	quit()
