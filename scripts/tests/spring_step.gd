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
			assert(is_finite(rig.spring_step_floor_y) and rig.spring_step_reach == 0.0)
		if not redirected and rig.player.velocity.x > 1.0:
			assert(is_equal_approx(rig.player.position.y, 1.0))
			assert(is_zero_approx(rig.player.velocity.y))
			assert(is_equal_approx(rig.player.velocity.x, before.y - 9.8 * DT))
			redirected = true
		await physics_frame
	assert(redirected and rig.player.velocity.y < 0.0)
	assert(rig.spring_step_reach == 1.0)
	check_pickups(rig.spring_step_reach)
	for i in 90:
		rig.step(DT)
		if rig.has_ground_contact():
			break
		assert(rig.spring_step_reach == 1.0)
		await physics_frame
	assert(rig.spring_step_reach == 0.0)
	check_pickups(rig.spring_step_reach)
	rig.reset_motion()
	assert(rig.spring_step_reach == 0.0)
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
	assert(rig.spring_step_reach == 1.0)
	rig.update_spring_step_landing(false)
	rig.update_spring_step_landing(true)
	assert(rig.spring_step_reach == 0.0)
	rig.spring_step_air_jump = true
	rig.spring_step_floor_y = 2.0
	rig.player.velocity = Vector3.UP * 6.0
	rig.finish_spring_step(rig.player.position.y)
	assert(rig.spring_step_reach == 0.0)
	XRServer.remove_tracker(tracker)
	print("Spring Step checks passed")
	quit()

# Run real spatial queries and contact checks without generating a whole level.
class PickupTestLevel extends "res://generated_level.gd":
	var hits := []

	func _ready() -> void:
		add_child(highlight)

	func collect_matching(candidates: Dictionary, matches: Callable) -> void:
		for gem in candidates:
			if matches.call(gem):
				hits.append(gem)


func check_pickups(reach: float) -> void:
	var level := PickupTestLevel.new()
	root.add_child(level)
	var body := PackedVector3Array([Vector3(0, 0.5, 0)])
	var hands := PackedVector3Array([Vector3(-4, 0.5, 0), Vector3(4, 0.5, 0)])
	for probe in body + hands:
		var radius := level.BODY_PICKUP_RADIUS if probe == body[0] else level.HAND_CONTACT_RADIUS
		for offset in [Vector3.ZERO, Vector3.DOWN * 0.6, Vector3.DOWN * (1.0 + radius - 0.01),
				Vector3.DOWN * (1.0 + radius + 0.01), Vector3.UP * 0.6, Vector3.LEFT * 0.6]:
			var gem := Node3D.new()
			level.add_child(gem)
			gem.position = probe + offset
			gem.set_meta(&"rest_position", gem.position)
			var cell := level.pickup_cell(gem.position)
			level.pickup_cells.get_or_add(cell, []).append(gem)
	level.collect_near(body, hands, 1.0, 0.0, 0.0, 0.0, PackedFloat32Array(), 0.0, reach)
	assert(level.hits.size() == (9 if reach == 1.0 else 3))
	level.free()
