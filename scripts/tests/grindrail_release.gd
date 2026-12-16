extends SceneTree

const Rails := preload("res://grindrails.gd")
const DT := 1.0 / 90.0


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var tracker := XRControllerTracker.new()
	tracker.name = &"left_hand"
	tracker.set_pose(&"grip", Transform3D.IDENTITY, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(tracker)
	var game = preload("res://baseplate.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.rig.position.y += 20.0
	game.port.reset_motion()
	var rails := Rails.new()
	game.geometry.add_child(rails)
	game.grindrails = rails
	var rail := Rails.Rail.new()
	rail.curve = Curve3D.new()
	var center: Vector3 = game.port.left_hand.global_position
	var start := center - Vector3.RIGHT * 10.0
	var end := center + Vector3.RIGHT * 10.0
	rail.curve.add_point(start)
	rail.curve.add_point(end)
	rail.length = 20.0
	rail.spacing = 0.5
	rail.last_ring = 40
	rails.index_segment(rail, 0.0, rail.length, start, end)
	game.hand_visuals[0].show()
	game.rig.velocity = Vector3.RIGHT * 6.0
	# Overlap alone attaches, and an unpressed grip does not release.
	assert(game.step_grindrails(DT))
	assert(game.step_grindrails(DT))
	assert(rails.active_hand == 0 and not rails.jump_gripped)
	tracker.set_input(&"grip", 1.0)
	for i in 10:
		assert(game.step_grindrails(DT))
	assert(rails.jump_gripped and rails.speed > 6.0)
	var speed := rails.speed
	game.port.left_hand.position.y -= 0.06
	tracker.set_input(&"grip", 0.0)
	assert(not game.step_grindrails(DT))
	assert(not rails.riding and rails.active_hand == -1)
	var launch: Vector3 = game.rig.velocity
	assert(is_equal_approx(launch.x, speed) and launch.y > 0.0)
	# Normal gravity acts immediately while rail momentum carries forward.
	game.port.step(DT)
	assert(is_equal_approx(game.rig.velocity.y, launch.y - 9.8 * DT))
	assert(is_equal_approx(game.rig.velocity.x, speed))
	assert(not game.step_grindrails(DT))
	game.port.step(DT)
	# A fresh grip while still overlapping bypasses the automatic delay.
	assert(rails.auto_grab_delay > 0.9)
	game.port.air_jumps = 1
	tracker.set_input(&"grip", 1.0)
	assert(game.step_grindrails(DT))
	assert(rails.jump_gripped and rails.active_hand == 0 and rails.auto_grab_delay == 0.0)
	assert(game.port.air_jumps == 1)
	tracker.set_input(&"grip", 0.0)
	assert(not game.step_grindrails(DT))
	game.port.step(DT)
	# Keep the hand in reach and check automatic attachment at one second.
	game.rig.global_position += center - game.port.left_hand.global_position
	for i in 89:
		assert(not game.step_grindrails(DT))
	assert(game.step_grindrails(DT))
	assert(not rails.jump_gripped)
	rails.detach()
	game.rig.global_position += Vector3.UP
	assert(not game.step_grindrails(DT))
	# A held grip on entry also arms release, including reverse travel.
	game.rig.global_position += center - game.port.left_hand.global_position
	game.rig.velocity = Vector3.LEFT * 4.0
	tracker.set_input(&"grip", 1.0)
	assert(game.step_grindrails(DT) and rails.jump_gripped)
	tracker.set_input(&"grip", 0.0)
	assert(not game.step_grindrails(DT) and game.rig.velocity.x < 0.0)
	game.queue_free()
	await create_timer(0.5).timeout
	XRServer.remove_tracker(tracker)
	print("Grindrail release checks passed")
	quit()
