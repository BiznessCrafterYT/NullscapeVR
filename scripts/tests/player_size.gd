extends SceneTree
const Probes := preload("res://gorilla/size_probes.gd")
const Rig := preload("res://gorilla/player_container.tscn")
const SIZES := [0.05, 0.10, 0.15, 0.20, 0.25, 0.50, 0.75, 1.00, 1.25, 1.50, 1.75, 2.00, 2.50, 3.00, 3.50, 4.00, 4.50, 5.00]
func _initialize():
	call_deferred("run")
func run():
	var port = Rig.instantiate()
	root.add_child(port)
	port.set_process(false)
	for size in SIZES + [1.0]:
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.15 * size
		capsule.height = 0.60 * size
		port.set_player_size(size,capsule,0.55*size)
		assert(is_equal_approx(port.collider_center_depth,0.25*size))
		assert(is_equal_approx(port.left_hand.position.z,0.05*size))
		assert(is_equal_approx(port.left_hand_follower.get_node("CollisionShape3D").shape.radius,0.05*size))
		assert(is_equal_approx(port.left_hand_follower.get_node("CollisionShape3D/MeshInstance3D").global_basis.get_scale().x,0.1*size))
		assert(is_equal_approx(port.velocity_limit,0.4*size))
		port.player.velocity=Vector3.ZERO
		port.apply_flight_gravity(0.5,false,false)
		assert(is_equal_approx(port.player.velocity.y,-4.9*size))
		var hand := Probes.hand(Vector3.ZERO,size)
		assert(hand.size()==(1 if size==1.0 else 7))
		if size!=1.0:
			assert(is_equal_approx(hand[1].length(),0.05*size))
		var body := Probes.body(PackedVector3Array([Vector3.UP*0.55*size,Vector3.UP*0.275*size,Vector3.ZERO]),size,0.55*size)
		assert(body.size()>=3)
		XRServer.world_scale=size
		assert(is_equal_approx(XRServer.world_scale,size))
	XRServer.world_scale=1.0
	print("All 18 player-size steps and round-trip checks passed")
	port.queue_free()
	quit()
