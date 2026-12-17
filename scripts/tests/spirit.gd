extends SceneTree

const Spirit := preload("res://spirit/spirit.gd")

class TestLevel extends Node3D:
	func is_below_void(point: Vector3) -> bool:
		return point.y < -100.0


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	assert(is_equal_approx(Spirit.drain_rate(0, false, false), 1.0 / 20.0))
	assert(is_equal_approx(Spirit.drain_rate(80, false, false), 4.0 / 20.0))
	assert(is_equal_approx(Spirit.drain_rate(50, true, false), 2.0 / 30.0))
	assert(is_equal_approx(Spirit.drain_rate(75, true, true), 2.0 / 30.0))
	assert(is_equal_approx(Spirit.drain_rate(40, false, false), 2.0 / 20.0))
	assert(is_equal_approx(Spirit.drain_rate(75, false, true), 2.0 / 20.0))
	assert(Spirit.fling_vector(Vector3(3,-4,0), Vector3.FORWARD).is_equal_approx(Vector3.RIGHT * 5))
	assert(Spirit.fling_vector(Vector3.DOWN, Vector3.LEFT) == Vector3.LEFT)
	var game = preload("res://baseplate.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.geometry = TestLevel.new()
	game.add_child(game.geometry)
	game.selected_class = "Spirit"
	game.rig.position.y += 20.0
	game.port.reset_motion()
	var s: Spirit = game.spirit
	assert(not s.advance(game, 0, true, false, false, false, false))
	game.grant_upgrade(&"shark_tail")
	game.grant_shield()
	game.fire_status.set_active(true)
	assert(s.advance(game, 0, true, false, false, false, false))
	assert(s.active and not game.fire_status.active)
	assert(is_equal_approx(game.port.jump_multiplier, 1.1 * game.base_jump_multiplier))
	assert(is_equal_approx(game.hand_visuals[0].material_override.albedo_color.a, 0.8))
	assert(game.shield_shells[0].material_override.albedo_color == Color.WHITE)
	assert(game.shield_blocks_hit() and game.shields == 1)
	var start := s.statue.global_position
	var pools = game.ensure_fire_hazards()
	pools.add_fire_pool(start, 1.0, false)
	pools.advance(0.01, start, PackedVector3Array([start]), false, s.active)
	assert(not game.fire_status.active)
	s.advance(game, 0.6, false, false, false, false, false)
	assert(s.statue.global_position.y < start.y)
	assert(not game.shield_blocks_hit() and game.shields == 1)
	game.grant_upgrade(&"miniature_hourglass")
	game.grant_upgrade(&"ninja_belt")
	game.grant_upgrade(&"enhancing_thew")
	game.rig.position.x += 80
	assert(s.advance(game, 0, false, true, false, true, false))
	assert(s.relocation == 15.0 and s.pickup_bonus(game) < 0.001)
	var frozen := s.statue.global_position
	game.rig.position.x += 80
	assert(not s.advance(game, 1, false, true, false, true, false))
	assert(s.statue.global_position == frozen)
	assert(is_equal_approx(s.pickup_bonus(game), 0.15))
	assert(s.advance(game, 0, true, false, false, false, false))
	assert(not s.active and s.feet(game).is_equal_approx(frozen))
	pools.add_fire_pool(frozen, 1.0, false)
	pools.advance(0.01, frozen, PackedVector3Array([frozen]), false, s.active)
	assert(game.fire_status.active)
	assert(is_equal_approx(s.pickup_bonus(game), 0.2))
	assert(s.advance(game, 0.8, true, false, false, false, false))
	assert(game.rig.velocity.is_equal_approx(Vector3.LEFT * 80))
	assert(is_equal_approx(s.pickup_bonus(game), 0.4))
	s.advance(game, 0.2, false, true, false, true, false)
	assert(game.rig.velocity.is_equal_approx(Vector3(-80,-10,0)))
	s.advance(game, 0.3, false, false, true, false, true)
	assert(game.rig.velocity == Vector3.DOWN * 10 and is_equal_approx(s.extra_gravity, 0.5))
	s.end_fling()
	assert(s.pickup_bonus(game) == 0 and s.extra_gravity == 0)
	assert(s.advance(game, 0, true, false, false, false, false))
	assert(not s.shield and not game.shield_blocks_hit())
	game.rig.position.z += 10
	s.charge = 0.001
	s.advance(game, 1, false, false, false, false, false)
	assert(not s.active and s.launch_window == 0.0 and s.exhausted == 10.0)
	assert(not s.advance(game, 0.1, true, false, false, false, false))
	game.hand_visuals[1].show()
	s.present(game)
	assert(s.bar.visible and s.vignette.visible)
	s.vertical = true
	s.present(game)
	assert(s.bar.global_basis.x.is_equal_approx(game.head.global_basis.y))
	s.recharge(9.9)
	assert(is_equal_approx(s.charge, 0.25))
	s.recharge(15)
	assert(is_equal_approx(s.charge, 1.0))
	s.present(game)
	assert(not s.vignette.visible)
	s.reset(game)
	assert(s.shield and s.relocation == 0.0)
	# A solid surface supports the statue until the tile disappears.
	game.port.hourglass_equipped = false
	game.void_shields = 1
	var tile := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 1, 4)
	var shape := CollisionShape3D.new()
	shape.shape = box
	tile.add_child(shape)
	game.geometry.add_child(tile)
	tile.global_position = s.feet(game) - Vector3.UP * 0.5
	await physics_frame
	game.rig.velocity = Vector3.DOWN
	game.rig.move_and_slide()
	assert(game.port.has_ground_contact())
	s.flinging = true
	s.extra_gravity = 1.0
	s.advance(game, 0.01, false, false, false, false, false)
	assert(not s.flinging and s.extra_gravity == 0)
	game.booster_upgrades.erase(&"shark_tail")
	assert(s.advance(game, 0, true, false, false, false, false))
	var supported := s.statue.global_position
	s.advance(game, 0.5, false, false, false, false, false)
	assert(s.statue.global_position.distance_to(supported) < 0.01)
	tile.free()
	s.advance(game, 4.0, false, false, false, false, false)
	assert(game.death_black_remaining > 0.0 and game.void_shields == 1)
	game.queue_free()
	await create_timer(0.3).timeout
	print("Spirit checks passed")
	quit()
