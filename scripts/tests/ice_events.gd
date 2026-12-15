extends SceneTree

func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var game = preload("res://baseplate.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var port = game.port
	for skates in [false, true]:
		port.ice_skates_equipped = skates
		port.ice_sliding = false
		game.rig.velocity = Vector3(8, 0, 0)
		for i in 12:
			port.step_ice(1.0 / 90, Vector3(4, 6, -4))
			assert(game.rig.velocity == (Vector3(12, 6, -4) if skates else Vector3(9, 3, -1)))
		var duration := 1 if skates else 4
		var before: Vector3 = game.rig.velocity
		for i in duration * 45:
			port.step_ice(1.0 / 90, Vector3.ZERO)
		assert(is_equal_approx(game.rig.velocity.x, before.x / 2.0))
		for i in duration * 45:
			port.step_ice(1.0 / 90, Vector3.ZERO)
		assert(game.rig.velocity.x < 0.0001)
	port.reset_motion()
	game.enemy_counts[&"baby"] = 1
	for level in [5, 9, 10, 14, 15, 20]:
		game.level_number = level
		assert(game.spawn_radius() == 12 + 8 * (floori(level / 5.0) - 1))
	game.enemy_counts[&"mart"] = 3
	assert(game.spawn_radius() == 39)
	game.enemy_counts[&"mart"] = 0
	game.enemy_counts[&"baby"] = 0
	game.level_number = 1
	game.debug_grid.open_group(5)
	assert(game.debug_grid.rows.size() == 4)
	for row in game.debug_grid.rows:
		game.debug_queue_edit(&"event", row.id, 1)
		game.debug_queue_edit(&"event", row.id, -1)
		assert(game.debug_display_count(&"event", row.id) == 0)
		game.debug_queue_edit(&"event", row.id, 1)
	game.debug_grid.close_group()
	game.begin_new_run({})
	await game.enter_level()
	assert(game.queued_events.is_empty() and game.level_events.size() == 4)
	for i in 299:
		game.update_level(1.0 / 60)
	assert(not game.hunk and not game.fields and not game.oblivion and not game.scrapmaw)
	game.update_level(1.0 / 60)
	assert(game.oblivion.active and game.fields.visible and game.hunk.meter_active() and game.scrapmaw.active())
	assert(game.husk.bodies.is_empty() and game.enemy_counts[&"scrapmaw"] == 0 and game.greater_owned.is_empty())
	print("Ice, ring and level-one event checks passed")
	game.discard_geometry()
	await create_timer(0.3).timeout
	game.queue_free()
	await create_timer(0.3).timeout
	await process_frame
	quit()
