extends SceneTree

const Locomotion := preload("res://gorilla/player.gd")


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var port := Locomotion.new()
	var body := CharacterBody3D.new()
	var left := Node3D.new()
	var right := Node3D.new()
	root.add_child(body)
	root.add_child(left)
	root.add_child(right)
	port.player = body
	port.left_hand = left
	port.right_hand = right
	for skates in [false, true]:
		port.ice_skates_equipped = skates
		for braking in [false, true]:
			var retention := (0.4 if skates else 0.8) if braking else 0.9
			var result := port.ice_coast_speed(100.0, 1.0, braking, skates)
			assert(is_equal_approx(result, 100.0 * retention))
			assert(is_equal_approx(port.ice_coast_speed(result, 1.0, braking, skates), 100.0 * retention * retention))
			for hz in [72, 90, 120]:
				var speed := 6.0
				for i in hz:
					speed = port.ice_coast_speed(speed, 1.0 / hz, braking, skates)
				assert(absf(speed - port.ice_coast_speed(6.0, 1.0, braking, skates)) < 0.0001)
			var dt := 0.0001
			var above := (5.0 - port.ice_coast_speed(5.0, dt, braking, skates)) / dt
			var below := (4.9999 - port.ice_coast_speed(4.9999, dt, braking, skates)) / dt
			assert(absf(above - below) < 0.005)
			var stop_time := (2.0 if skates else 4.0) if braking else (4.75 if skates else 5.227)
			assert(port.ice_coast_speed(5.0, stop_time - 0.1, braking, skates) > 0.0)
			assert(port.ice_coast_speed(5.0, stop_time + 0.001, braking, skates) == 0.0)
		port.ice_hand_contacts = [true, true]
		left.rotation_degrees.z = -90.0
		right.rotation_degrees.z = 90.0
		assert(port.ice_palm_down(0) and port.ice_palm_down(1))
		var down := 0.8 if skates else 0.4
		assert(port.ice_hand_multiplier(0).is_equal_approx(Vector3(down, 0, down)))
		assert(port.ice_hand_multiplier(1).is_equal_approx(Vector3(down, 0, down)))
		left.rotation_degrees.z = 90.0
		right.rotation_degrees.z = -90.0
		assert(not port.ice_braking())
		var up := 0.6 if skates else 0.2
		assert(port.ice_hand_multiplier(0).is_equal_approx(Vector3(up, 0.5, up)))
		assert(port.ice_hand_multiplier(1).is_equal_approx(Vector3(up, 0.5, up)))
		left.rotation_degrees.z = -90.0
		port.ice_hand_contacts[0] = false
		assert(not port.ice_braking())
		assert(port.ice_hand_multiplier(0) == Vector3.ONE)
		port.ice_hand_contacts[0] = true
		assert(port.ice_braking())
		port.ice_hand_contacts = [false, false]
		port.body_on_ice = true
		assert(port.ice_braking())
		port.body_on_ice = false
		port.ice_sliding = false
		body.velocity = Vector3(8, 18, 0)
		var push := Vector3(4, 3, -2)
		for i in 12:
			port.step_ice(1.0 / 90, push, true)
			assert(is_equal_approx(body.velocity.x, 8.0 * pow(0.9, (i + 1) / 90.0) + 4.0))
			assert(is_equal_approx(body.velocity.z, -2.0))
			assert(body.velocity.y == 3.0)
		port.step_ice(1.0 / 90, Vector3(0, 0, 0), true)
		assert(body.velocity.y == 0.0)
		var carry := Vector2(body.velocity.x, body.velocity.z)
		port.step_ice(1.0 / 90, Vector3(-2, -1, 3), true)
		var expected := port.ice_drag_vector(carry, 1.0 / 90) + Vector2(-2, 3)
		assert(Vector2(body.velocity.x, body.velocity.z).is_equal_approx(expected))
		assert(body.velocity.y == -1.0)
	port.ice_skates_equipped = true
	port.skate_traction = false
	port.ice_hand_contacts = [true, false]
	assert(port.ice_hand_multiplier(0).is_equal_approx(Vector3(0.4, 0, 0.4)))
	port.free()
	body.free()
	left.free()
	right.free()
	print("Ice: palm contact, compounded braking, smooth stop, frame-rate independence and horizontal/vertical momentum passed")
	quit()
