extends RefCounted

# This whitelist is also the only set of properties a host can restore.
const RUN := ["level_number","pyloned_levels","celestial_presented_pylons","boss_level","last_pyloned_level","next_tile_budget","first_level_tiles","golden_gihs","paycheck_stacks","business_stacks","rerolls","enemy_counts","permanent_curses","normal_stacks","greater_owned","owned_delusions","stacked_upgrades","booster_upgrades","traversal_upgrades","movement_upgrade_stacks","gift_magnet_stacks","fanny_pack_equipped","hope_lives","wish_charges","barrier_stacks","shield_upgrade","void_shields","previous_altar","altar_curse_rewards","altars_used_this_level","level_selections","selected_modpacks","active_modpacks","duality_pending","chaos_pending","purification_pending","purification_wished","wishes_available_next_level","wishes_activated","forced_altar","perfection_curses_pending","perfection_extra_enemies","free_reroll_shops","conceit_pending","desire_curses_pending","medal_equipped","golden_multiplier","level_start_golden_gihs"]
const SHOP := ["stages","stage_index","selections","balance","confirming","options","upgrade_queue","rerolls","one_less_choice"]
const WORLD := ["collapse_clock","total","golden_gihs_picked_up","golden_phase_start","golden_required","gih_idol_pity"]
const MODES := preload("res://modpacks/registry.gd")

static func clean(value):
	if value is Dictionary:
		var out := {}
		for k in value:
			if not k is Object and not value[k] is Object and not value[k] is Callable:
				out[k] = clean(value[k])
		return out
	if value is Array:
		return value.map(clean)
	if value is Object or value is Callable or value is Signal:
		return null
	return value

static func read(source, fields: Array) -> Dictionary:
	var data := {}
	for key in fields:
		data[key] = clean(source.get(key))
	return data

static func write(target, fields: Array, data: Dictionary) -> void:
	for key in fields:
		if not data.has(key):
			continue
		var current = target.get(key)
		if typeof(current) != typeof(data[key]):
			continue
		if current is Array:
			current.assign(data[key])
		else:
			target.set(key,data[key])

static func apply_run(game, data: Dictionary) -> void:
	write(game,RUN,data)
	MODES.extreme = game.modpack_enabled("extreme difficulty")
	MODES.casual = game.modpack_enabled("casual mode") and not MODES.extreme
	game.sync_class_equipment()
	game.apply_jump_upgrades()

static func world(g) -> Dictionary:
	var data := read(g,WORLD)
	if is_instance_valid(g.pylons):
		data.pylons = g.pylons.snapshot()
	data.golden = g.golden_phase
	data.open = g.beacon_open
	data.hidden = PackedInt32Array()
	data.collapsed = PackedInt32Array()
	data.used = PackedInt32Array()
	data.schedule = []
	for i in g.net_gems.size():
		var gem = g.net_gems[i]
		if not is_instance_valid(gem) or not gem.visible:
			data.hidden.append(i)
	for i in g.net_tiles.size():
		var tile = g.net_tiles[i]
		if not is_instance_valid(tile) or tile.has_meta(&"collapsed"):
			data.collapsed.append(i)
	for i in g.altars.size():
		if g.altars[i].used:
			data.used.append(i)
	for entry in g.collapsing + g.collapse_queue.slice(g.collapse_index):
		if is_instance_valid(entry.tile) and entry.tile.has_meta(&"net_tile"):
			data.schedule.append([entry.tile.get_meta(&"net_tile"),entry.at,entry.seconds,entry.get("extra_seconds",0.)])
	return data

static func apply_world(g, data: Dictionary) -> void:
	if data.golden and not g.golden_phase:
		g.begin_golden_phase()
	write(g,WORLD,data)
	for i in data.hidden:
		if i < g.net_gems.size() and is_instance_valid(g.net_gems[i]):
			g.net_gems[i].hide()
	for i in data.used:
		if i < g.altars.size() and not g.altars[i].used:
			g.altars[i].consume()
	for i in data.collapsed:
		if i < g.net_tiles.size() and is_instance_valid(g.net_tiles[i]) and not g.net_tiles[i].has_meta(&"collapsed"):
			g.collapse_tile(g.net_tiles[i])
	g.collapse_queue.clear()
	g.collapsing.clear()
	g.collapse_index = 0
	for entry in data.schedule:
		if entry[0] < g.net_tiles.size() and is_instance_valid(g.net_tiles[entry[0]]):
			var tile = g.net_tiles[entry[0]]
			var item := {tile=tile,at=entry[1],seconds=entry[2],extra_seconds=entry[3]}
			if entry[1] <= g.collapse_clock:
				g.collapsing.append(item)
				g.show_collapse_warning(tile,g.collapse_clock-entry[1],entry[2]+entry[3])
			else:
				g.collapse_queue.append(item)
	if data.has("pylons"):
		g.spawn_pylons(data.pylons)
	if data.open and not g.beacon_open:
		g.open_beacon()

