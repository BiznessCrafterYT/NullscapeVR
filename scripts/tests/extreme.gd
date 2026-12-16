# Run from vr-baseplate after import with godot --headless --xr-mode off -s ../scripts/tests/extreme.gd
extends SceneTree

const Rules = preload("res://modpacks/registry.gd")
const Events = preload("res://progression_events.gd")
const Guardian = preload("res://guardian/enemy.gd")
const Prices = preload("res://modpacks/prices.gd")

func _initialize():
	call_deferred("run")

func run():
	var game = preload("res://baseplate.tscn").instantiate()
	root.add_child(game)
	await process_frame
	assert(not Rules.extreme)
	game.toggle_run_modpack("Extreme Difficulty")
	game.begin_new_run({})
	assert(Rules.extreme and game.rerolls.enemy == 4 and game.rerolls.curse == 5)
	game.toggle_run_modpack("Extreme Difficulty")
	assert(Rules.extreme)
	for n in range(3, 56):
		game.level_number = n
		var kinds = game.intermission_stages().map(func(stage): return stage.kind)
		assert(&"enemy" in kinds, str(n))
		assert((&"curse" in kinds) == (not (n >= 10 and n % 5 == 0)), str(n))
		assert((&"greater" in kinds) == (n >= 10 and n % 5 == 0), str(n))
	assert(Events.notices_at(3).size() == 3)
	assert(Events.notices_at(5)[0][3].begins_with("Ice"))
	assert(Events.notices_at(14).size() == 1 and Events.notices_at(28).is_empty())
	assert(game.base_offer(&"soul_tracers").is_empty())
	var guard = Guardian.new()
	root.add_child(guard)
	assert(guard.volley_size() == 4 and is_equal_approx(guard.shot_interval() * 3, 0.7))
	assert(Guardian.beam_contains(10.0 * Vector3.RIGHT.rotated(Vector3.UP, PI / 6)))
	guard.spawn_beam(Vector3.ZERO, Vector3.UP)
	assert(guard.beams[0].node.get_child_count() == 6)
	guard.shoot(Vector3.RIGHT, Vector3.ZERO, true)
	assert(is_equal_approx(guard.projectiles[0].velocity.length(), 6.0))
	guard.free()
	for voidbound in [false, true]:
		var baby = preload("res://baby/enemy.gd").new()
		baby.voidbound = voidbound
		root.add_child(baby)
		baby.advance(baby.remaining + 1.51, Vector3.RIGHT * 50, PackedVector3Array())
		assert(baby.plans.size() == 2)
		baby.free()
	var springer = preload("res://springer/enemy.gd").new()
	game.add_child(springer)
	springer.emit_wave(Vector3.ZERO, false)
	assert(springer.waves[0].strength == 2 and springer.waves[0].radius == springer.WAVE_RADIUS * 1.25)
	var trail = preload("res://husk/trail.gd").new()
	game.add_child(trail)
	trail.add_husk()
	assert(trail.partners.size() == 1)
	trail.moving = true
	trail.bodies[0].show()
	var probes = PackedVector3Array([Vector3.RIGHT * 1.7])
	assert(trail.advance(5.0, Vector3.UP, Vector3.LEFT, Vector3.RIGHT, probes))
	assert(trail.partners[0].visible)
	var tele = preload("res://telefragger.gd").new()
	game.add_child(tele)
	tele.advance(tele.remaining + 0.01, Vector3.ZERO, Vector3.FORWARD, Vector3.ZERO)
	assert(tele.ambush_elapsed == 0.0)
	game.level_number = 40
	game.stacked_upgrades.defuse_kit = 3
	game.enemy_counts.cadence = 1
	game.traversal_upgrades.grapple_point = true
	game.traversal_upgrades.more_altars = true
	game.traversal_upgrades.radar = true
	game.owned_delusions.append(&"conceit")
	for extreme in [true, false]:
		Rules.extreme = extreme
		for id in Prices.ROWS:
			if id == &"shark_tail":
				game.booster_upgrades.erase(&"ninja_belt")
				assert(game.base_offer(id).is_empty())
				game.booster_upgrades[&"ninja_belt"] = true
			if id == &"shadow_cloak": continue
			game.gift_magnet_stacks = 1
			if id == &"radar": game.traversal_upgrades.erase(id)
			var row = Prices.ROWS[id][int(extreme)]
			for i in row.size():
				match id:
					&"business": game.business_stacks = i
					&"weight_band": game.movement_upgrade_stacks[id] = i
					&"barrier": game.barrier_stacks = i
					&"gift_magnet": game.gift_magnet_stacks = i
					&"gih_idol", &"magnified_levels": game.stacked_upgrades[id] = i
					&"altar_boons": game.traversal_upgrades[id] = i
				assert(game.base_offer(id).get("cost") == row[i], str([id,i,extreme]))
			game.traversal_upgrades.radar = true
	assert(not game.base_offer(&"soul_tracers").is_empty())
	assert(Events.notices_at(3).is_empty() and Events.notices_at(8).size() == 1)
	game.owned_delusions.clear()
	game.gift_magnet_stacks = 3
	assert(game.base_offer(&"gift_magnet").is_empty())
	Rules.extreme = true
	game.reset_after_death()
	assert(not Rules.extreme and game.run_start_pending)
	game.toggle_run_modpack("extreme difficulty")
	game.begin_new_run({})
	assert(not Rules.extreme and game.rerolls.enemy == 2 and game.rerolls.curse == 3)
	assert(not Guardian.beam_contains(10.0 * Vector3.RIGHT.rotated(Vector3.UP, PI / 6)))
	game.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	print("Extreme Difficulty checks passed")
	quit()
