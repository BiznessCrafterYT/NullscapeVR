# Run after import from vr-baseplate with godot --headless --xr-mode off -s ../scripts/tests/casual.gd
extends SceneTree

const Rules = preload("res://modpacks/registry.gd")
const Events = preload("res://progression_events.gd")
const Prices = preload("res://modpacks/prices.gd")
const Traversal = preload("res://traversal_objects.gd")

func _initialize():
	call_deferred("run")

func run():
	var game = preload("res://baseplate.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.toggle_run_modpack("Extreme Difficulty")
	game.toggle_run_modpack("Casual Mode")
	game.begin_new_run({})
	assert(Rules.casual and not Rules.extreme)
	assert(game.rerolls.enemy == 2 and game.rerolls.curse == 3)
	assert(game.booster_upgrades.has(&"grace_wings") and game.port.hourglass_equipped)
	assert(game.golden_multiplier == 1.5 and game.hope_lives == 1)
	game.award_casual_lives(24)
	assert(game.hope_lives == 1)
	game.award_casual_lives(25)
	game.award_casual_lives(25)
	assert(game.hope_lives == 2)
	game.award_casual_lives(51)
	assert(game.hope_lives == 3)
	for n in range(1, 61):
		game.level_number = n
		var kinds = game.intermission_stages().map(func(stage): return stage.kind)
		var greater = n == 15 or (n >= 25 and n % 5 == 0)
		assert((&"greater" in kinds) == greater, str(n))
		assert((&"curse" in kinds) == (n % 3 == 0 and not greater), str(n))
	assert(Events.notices_at(5).is_empty())
	assert(Events.unlock(Events.SEAMINES) == 15 and Traversal.mine_fuse() == 1.5)
	for pool in [game.normal_pool(), game.normal_pool(true), game.chaos_pool(true), game.chaos_pool(false),
			game.debug_grid.get_catalog("curse"), game.debug_grid.get_catalog("upgrade")]:
		for item in pool:
			assert(not Rules.excluded(item.id), item.id)
	game.grant_stackable_upgrade_bonus()
	assert(not game.stacked_upgrades.has(&"defuse_kit") and game.barrier_stacks == 1)
	game.owned_delusions.append(&"arrogance")
	game.traversal_upgrades.grapple_point = true
	game.traversal_upgrades.more_altars = true
	game.traversal_upgrades.radar = true
	game.enemy_counts.cadence = 1
	game.double_jump_purchase_level = 10
	assert(Prices.CASUAL.size() == 37)
	for id in Prices.CASUAL:
		if id == &"shark_tail":
			assert(game.base_offer(id).is_empty())
			game.booster_upgrades[&"ninja_belt"] = true
		game.gift_magnet_stacks = 1
		if id in [&"radar", &"more_altars"]: game.traversal_upgrades.erase(id)
		for i in Prices.CASUAL[id].size():
			match id:
				&"business": game.business_stacks = i
				&"weight_band": game.movement_upgrade_stacks[id] = i
				&"barrier": game.barrier_stacks = i
				&"gift_magnet": game.gift_magnet_stacks = i
				&"gih_idol", &"magnified_levels": game.stacked_upgrades[id] = i
				&"altar_boons": game.traversal_upgrades[id] = i
			assert(game.base_offer(id).get("cost") == Prices.CASUAL[id][i], str([id,i]))
		game.traversal_upgrades.radar = true
		game.traversal_upgrades.more_altars = true
	var tele = preload("res://telefragger.gd").new()
	game.add_child(tele)
	tele.teleport(Vector3.ZERO, Vector3.ZERO, false, false)
	assert(is_equal_approx(tele.global_position.length(), tele.BELL.FRONT_OFFSET * 1.25))
	var kolona = preload("res://kolona/encounter.gd").new()
	game.add_child(kolona)
	for i in 100:
		kolona.begin_warning()
		assert(kolona.target in [8,9,10])
	game.reset_after_death()
	game.toggle_run_modpack("Extreme Difficulty")
	game.begin_new_run({})
	assert(Rules.extreme and not Rules.casual and game.hope_lives == 0)
	assert(game.golden_multiplier == 1.0 and game.booster_upgrades.is_empty())
	assert(Traversal.mine_fuse() == 0.75)
	game.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	print("Casual Mode checks passed")
	quit()
