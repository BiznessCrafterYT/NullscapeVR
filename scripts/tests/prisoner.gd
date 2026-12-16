extends SceneTree

const Game := preload("res://baseplate.gd")
const Rig := preload("res://gorilla/quest_rig.gd")
const Shop := preload("res://intermission_shop.gd")


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var game := Game.new()
	game.port = Rig.new()
	game.base_jump_multiplier = 2.0
	game.base_max_jump_speed = 10.0
	# Shop prerequisites use ownership even for upgrades disabled by Prisoner.
	for player_class in Game.MENU_CLASSES:
		game.selected_class = player_class
		game.level_number = 15
		assert(game.upgrade_offer(&"shark_tail").is_empty())
		game.grant_upgrade(&"ninja_belt")
		game.level_number = 14
		assert(game.upgrade_offer(&"shark_tail").is_empty())
		game.level_number = 15
		assert(game.upgrade_offer(&"shark_tail").cost == 1000)
		Game.MODPACKS.casual = true
		assert(game.upgrade_offer(&"shark_tail").cost == 650)
		Game.MODPACKS.casual = false
		Game.MODPACKS.extreme = true
		assert(game.upgrade_offer(&"shark_tail").cost == 1200)
		Game.MODPACKS.extreme = false
		game.debug_edit_upgrade(&"ninja_belt", -1)
		assert(game.upgrade_offer(&"shark_tail").is_empty())
	game.level_number = 35
	game.selected_class = "Prisoner"
	game.apply_jump_upgrades()
	assert(is_equal_approx(game.port.jump_multiplier, 2.4))
	game.grant_upgrade(&"weight_band")
	assert(is_equal_approx(game.port.max_jump_speed, 12.5))
	game.grant_upgrade(&"weight_band")
	game.grant_upgrade(&"weight_band")
	game.grant_upgrade(&"tough_glove")
	assert(is_equal_approx(game.port.max_jump_speed, 16.0))
	game.grant_upgrade(&"adrenaline")
	assert(is_equal_approx(game.port.max_jump_speed, 17.0))
	assert(game.available_enemies().any(func(o): return o.id == &"kolona"))
	game.record_enemy_selection(&"kolona")
	assert(game.enemy_counts[&"kolona"] == 1)
	assert(not game.encounter_can_spawn(&"kolona", true))
	game.stacked_upgrades[&"defuse_kit"] = 3
	var shop := Shop.new()
	root.add_child(shop)
	var stages: Array[Dictionary] = [{"kind": &"shop", "title": "Shop", "pool": [game.upgrade_offer(&"shield")]}]
	shop.setup(stages, 50000, {}, true)
	var ids := Game.PRISONER_DESCRIPTIONS.keys() + Game.PRISONER_RED_DESCRIPTIONS.keys()
	assert(ids.size() == 18)
	for id in ids:
		if id == &"debuff_magnet":
			game.debug_edit_upgrade(&"aggro_magnet", -1)
		var offer := game.upgrade_offer(id)
		assert(not offer.is_empty() and offer.cost > 0, str(id))
		shop.options[0] = offer
		shop.refresh()
		var red := shop.red_labels[0].text.replace("\n", " ").strip_edges()
		if Game.PRISONER_RED_DESCRIPTIONS.has(id):
			assert(red == offer.detail, str(id))
		elif id == &"propeller_hat":
			assert(red == "There is..." and "What?" in shop.podium_labels[0].text)
		else:
			assert(not shop.red_labels[0].visible)
		game.grant_upgrade(id)
		assert(game.owned_count(&"upgrade", id) == 1, str(id))
		game.level_number += 1
	game.grant_upgrade(&"ice_skates")
	game.grant_upgrade(&"medal")
	game.reset_upgrade_defenses()
	assert(not game.can_use_abilities(false))
	assert(not game.gravity_coil_active(true))
	assert(game.shields == 0 and game.barrier_hits == 0)
	assert(game.port.ice_skates_equipped and not game.port.skate_traction)
	assert(game.specialty_magnet_range() == 0.0)
	assert(game.port.max_air_jumps == 0 and game.port.flight_capacity == 0.0)
	assert(not game.port.helmet_equipped and not game.port.hourglass_equipped)
	assert(not game.port.propeller_hat_equipped and not game.port.jet_boosters_equipped)
	game.selected_class = "Booster"
	game.sync_class_equipment()
	game.apply_jump_upgrades()
	assert(is_equal_approx(game.port.max_jump_speed, 15.0))
	game.reset_upgrade_defenses()
	assert(game.can_use_abilities(false))
	assert(game.shields == 1 and game.barrier_hits == 1)
	assert(game.port.max_air_jumps == 2 and game.port.flight_capacity == 3.0)
	assert(game.port.skate_traction and game.port.hourglass_equipped)
	assert(game.encounter_can_spawn(&"kolona"))
	shop.options[0] = game.upgrade_offer(&"gift_magnet")
	shop.refresh()
	assert(not shop.red_labels[0].visible and not shop.desktop_details[0].visible)
	shop.free()
	for orphan in [game.port, game.temporary_curse_bar, game.gih_wrist, game.update_prompt, game.fire_status.burning_audio, game.fire_status]:
		orphan.free()
	game.free()
	print("Prisoner checks passed")
	quit()
