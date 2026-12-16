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
	for level in [1, 4, 5, 9, 10, 15, 20, 50]:
		game.level_number = level
		game.spawn_slots.clear()
		var rings := 1 + floori(level / 5.0)
		var seen := {}
		var counts := {}
		for i in 4 * rings * (rings + 1):
			var point: Vector3 = game.spawn_point()
			var horizontal := Vector2(point.x, point.z)
			var ring := roundi(horizontal.length() / 16.0)
			assert(ring >= 1 and ring <= rings)
			assert(is_equal_approx(horizontal.length(), 16.0 * ring))
			assert(point.y == roundf(point.y) and absf(point.y - 2.0) <= 3.0)
			assert(not seen.has(horizontal))
			seen[horizontal] = true
			counts[ring] = counts.get(ring, 0) + 1
		for ring in range(1, rings + 1):
			assert(counts[ring] == 8 * ring)
		assert(game.spawn_slots.is_empty())
	game.level_number = 1
	game.debug_grid.open_group(5)
	assert(game.debug_grid.rows.size() == 5)
	for row in game.debug_grid.rows:
		game.debug_queue_edit(&"event", row.id, 1)
		game.debug_queue_edit(&"event", row.id, -1)
		assert(game.debug_display_count(&"event", row.id) == 0)
		game.debug_queue_edit(&"event", row.id, 1)
	game.debug_grid.close_group()
	game.begin_new_run({})
	await game.enter_level()
	assert(game.queued_events.is_empty() and game.level_events.size() == 5)
	for i in 299:
		game.update_level(1.0 / 60)
	assert(game.cadences.is_empty())
	assert(not game.hunk and not game.fields and not game.oblivion and not game.scrapmaw)
	game.update_level(1.0 / 60)
	assert(game.oblivion.active and game.fields.visible and game.hunk.meter_active() and game.scrapmaw.active())
	assert(game.husk.bodies.is_empty() and game.enemy_counts[&"scrapmaw"] == 0 and game.greater_owned.is_empty())
	assert(game.cadences.size() == 1 and game.enemy_counts[&"cadence"] == 0)
	var cadence = game.cadences.front()
	assert(cadence.instruments.size() == 1)
	assert(not cadence.candidates.is_empty())
	cadence.candidates.clear()
	game.debug_spawn_instrument(game.head.global_position)
	assert(game.cadences.size() == 1 and cadence.instruments.size() == 2)
	assert(game.geometry.encore_remaining == 0)
	game.greater_owned[&"water_planet"] = true
	game.spawn_enemy(&"mart")
	assert(game.marts.size() == 2)
	for mart in game.marts:
		var offset: Vector3 = mart.global_position - game.spawn_center
		assert(is_equal_approx(Vector2(offset.x, offset.z).length(), 16.0))
	assert(game.spawn_slots.size() == 6)
	print("Ice, ring and level-one event checks passed")
	game.discard_geometry()
	await create_timer(0.3).timeout
	game.queue_free()
	await create_timer(0.3).timeout
	await process_frame
	quit()
