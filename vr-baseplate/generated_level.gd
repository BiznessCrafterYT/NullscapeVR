extends Node3D
const Rules := preload("res://modpacks/registry.gd")

const PROGRESSION := preload("res://progression_events.gd")

signal tile_removed
signal gihs_changed(total: int)
signal golden_gihs_collected(amount: int)
signal fanny_pack_tile_completed(bonus: float)
signal all_golden_gihs_collected
signal beacon_opening
signal beacon_opened(world_position: Vector3)
signal golden_phase_started
signal collapse_started

const CHANCE_ALTAR := preload("res://chance_altar.gd")
const GRID := preload("res://chunk_grid.gd")
const TILE_FOOT := GRID.TILE_FOOT
const LANES := [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]
const GIH_SIZE := GRID.FOOT * 0.72
const BODY_PICKUP_RADIUS := 0.26
const HAND_CONTACT_RADIUS := GIH_SIZE * 0.5 + 0.05
const CONNECTOR_WIDTH := 3.0
const CONNECTOR_DEPTH := 1.0
const PASSAGE := preload("res://passage_altar.gd")
const BREAK_SECONDS := 6.0
const CORROSION_SPEED := 1.2
const CORROSION_TILE_DELAY := 10.0
const CORROSION_VALUE_DURATION := 40.0
const COLLAPSE_BASE := 40.0
const COLLAPSE_CAP := 300.0
# Level 48 is 295s and level 49 is the first whole level to reach the cap.
const COLLAPSE_CAP_LEVEL := 49
const COLLAPSE_POST_CAP_PER_LEVEL := 2.0
const COLLAPSE_MIN_SECOND_DURATION := 0.05
const COLLAPSE_FADE_SECONDS := 0.5
const COLLAPSE_END_SCALE := 1.1
const PASSAGE_WIDTH := 3.0
const PASSAGE_GAP := 1.8
var collapse_clock := 0.0
var collapse_queue: Array[Dictionary] = []
var collapsing: Array[Dictionary] = []
var collapse_index := 0
var held_collapses := {}
var instrument_holds := {}
var collapse_deadlines := {}
var deadlines_current := false
var encore_remaining := 0
var passage_bounds: Array[AABB] = []
var passage_tiles: Array[Node3D] = []
var golden_required := 0
const WALK_Y := 2.0
const SPAWN_EMBLEM := preload("res://models/environment/Part65_diff.png")
const BEACON_RADIUS := 4.0 * GRID.FOOT
const BEACON_HEIGHT := 100.0 * GRID.FOOT
const GIH_TILES := ["straight", "jump", "ceiling", "turn_left", "turn_right", "turn_45", "turn_45_left"]
const EMPTY_TILES := ["long_rise", "short_rise", "long_descent", "short_descent", "wall_climb"]
const VOID_DEPTH := 20 * GRID.CHUNK_SIZE.y
const STRAIGHT_LENGTH := 5.0
const WALLHOP_HEIGHT := 10.0

var alternate_colors := false
var trih_multiplier := 0
var trih_scale := 1.0
var trihs: Dictionary = {}
var trih_material := StandardMaterial3D.new()
var trih_glow := ShaderMaterial.new()
const LATE_TILES := ["zigzag", "y_split", "x_cross"]
const ICE_TILES := ["ice_omega", "ice_hairpin", "ice_ring", "ice_bridge"]
var level_number := 1
var boss_round := false
var ice_remaining := 0
var first_level := false
var gih_tile_count := 6
var route_tile_target := 0
var scattered := false
const DUALITY := preload("res://duality_altar.gd")
const PROTECTION := preload("res://protection_altar.gd")
const REROLL_ALTAR := preload("res://reroll_altar.gd")
const PERFECTION := preload("res://perfection_altar.gd")
const WISHES := preload("res://wishes_altar.gd")
const CHAOS := preload("res://chaos_altar.gd")
const ECHO := preload("res://echo_altar.gd")
const PURGATORY := preload("res://purgatory_altar.gd")
const PURIFICATION := preload("res://purification_altar.gd")
var purification_allowed := false
const CURSES := preload("res://curses_altar.gd")
var echo_allowed := false
var duality_eligible := false
var delusions_available := false
var wishes_altar_present := false
var wishes_spawn_weight := 0.0
var reroll_allowed := false
var curses_forced := false
var vandalism := false
var gambling := false
var burnout := false
var more_altars := false
var greed_delusion := false
var perfection_allowed := false
var protection_allowed := false
var protection_forced := false
var protection: PROTECTION
var purgatory_allowed := false
var purgatory: PURGATORY
var altar_count := 0
var forced_altar := ""
var altars: Array[CHANCE_ALTAR] = []
var route_tiles: Array[Node3D] = []
var intermission_choices: Dictionary = {}
var total := 0
var required_gihs := 0
var golden_gihs_picked_up := 0
const GIH_IDOL_RADIUS := 10.0
const GIH_IDOL_BATCH := 10
var gih_idol_stacks := 0
var gih_idol_pity := {"remaining": 100}
var fanny_pack_equipped := false
var corrosion := false
var golden_phase_start := 0.0
# Each pair holds the original and remaining Golden Gih counts.
var fanny_pack_tiles: Dictionary[Node3D, Vector2i] = {}
const PYLON_FIELD := preload("res://pylons/field.gd")
var pylons: PYLON_FIELD
var real_beacon_mesh: MeshInstance3D
var beacon_open := false
var golden_phase := false
var fragile_gihs := false
var lap_two := false
var beacon_mirage := false
const BEACON_MART := preload("res://mart/beacon/enemy.gd")
var beacon_marts: Array[BEACON_MART] = []
var beacon_edge_cache := {}
var beacon_edge_tile_count := -1
var beacon_bases := PackedVector3Array()
var mirage_visuals: Array[MeshInstance3D] = []
var real_beacon := 0
var lowest_map_y := INF
var tallest_tile_y := -INF
const PICKUP_CELL_SIZE := 2.0
var pickup_cells: Dictionary = {}
var drifting_pickups: Dictionary = {}
const HUNGER_PICKUP := preload("res://mart/voidbound/pickup_effect.gd")
var hunger_item_serial := 0
var hunger_items: Dictionary = {}
var hunger_moved: Dictionary = {}
var hunger_eaten: Dictionary = {}
var hunger_silent_collection := false
var net_gems: Array[Node3D] = []
var net_tiles: Array[Node3D] = []
var pickups: Array[Node3D] = []
var seams: Array[Dictionary] = []
var junction_centers: Array[Node3D] = []
var focus_gih_glow := false
var glow_refresh := 0.0
var tile_material := ShaderMaterial.new()
const HOLLOW := preload("res://icbm/hollow.gd")
var hollow: HOLLOW
var glow_mesh := QuadMesh.new()
var black_glow := ShaderMaterial.new()
var golden_glow := ShaderMaterial.new()
var gih_material: StandardMaterial3D
var golden_gih_material: StandardMaterial3D
const MODEL_MESH := preload("res://models/model_mesh.gd")
var gih_mesh: Mesh
var golden_gih_mesh: Mesh
var trih_mesh: Mesh
var highlight := MeshInstance3D.new()
var closest_gih: Node3D
var highlight_refresh := 0.0


func _ready() -> void:
	tile_material.shader = preload("res://tile_surface.gdshader")
	black_glow.shader = preload("res://gih_glow.gdshader")
	trih_glow.shader = black_glow.shader
	trih_glow.set_shader_parameter("opacity", 0.5)
	apply_pickup_surface(trih_material, preload("res://models/trih_normal.png"))
	update_pickup_colors()
	black_glow.set_shader_parameter("opacity", 0.38)
	golden_glow.shader = black_glow.shader
	glow_mesh.size = Vector2.ONE * 0.62
	gih_material = placeholder_material(null, Color("#211127"))
	apply_pickup_surface(gih_material, preload("res://models/pickup_normal.png"))
	golden_gih_material = placeholder_material(null, golden_gih_color())
	apply_pickup_surface(golden_gih_material, preload("res://models/pickup_normal.png"))
	golden_glow.set_shader_parameter("tint", golden_gih_material.albedo_color)
	gih_mesh = MODEL_MESH.load_mesh(preload("res://models/gih.glb"))
	golden_gih_mesh = MODEL_MESH.load_mesh(preload("res://models/golden_gih.glb"))
	trih_mesh = MODEL_MESH.load_mesh(preload("res://models/trih.glb"))
	highlight.mesh = preload("res://pickup_outline.gd").silhouette_mesh(preload("res://models/gih_outline_hull.obj"))
	var marker := ShaderMaterial.new()
	marker.shader = preload("res://pickup_outline.gdshader")
	marker.render_priority = 100
	highlight.material_override = marker
	highlight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(highlight)
	highlight.hide()
	$Spawn.position = Vector3(0, (3.0 - WALK_Y) * TILE_FOOT.y, 0)
	generate()
	configure_altars()
	highest_tile_y()
	if perfection_allowed and not boss_round:
		var platform := get_node_or_null("Chunks/SpawnPlatform") as Node3D
		if platform:
			var altar := make_altar(platform, Vector3(1.85, 3.0 - WALK_Y, 1.85) * TILE_FOOT)
			configure_altar(altar, "Perfection")
	if scattered:
		scatter_pickups()
	var candidates := pickups.duplicate()
	candidates.shuffle()
	if Rules.casual:
		trih_multiplier = 0
	for index in roundi(candidates.size() * 0.05) * trih_multiplier:
		var gem: Node3D = candidates[index]
		pickups.erase(gem)
		gem.scale = Vector3.ONE * trih_scale
		var visual := gem.get_child(0) as MeshInstance3D
		visual.mesh = trih_mesh
		visual.material_override = trih_material
		visual.get_child(0).material_override = trih_glow
		visual.get_child(0).show()
		trihs[gem] = true
	for gem in pickups + trihs.keys():
		var cell := pickup_cell(gem.global_position)
		if not pickup_cells.has(cell):
			pickup_cells[cell] = []
		pickup_cells[cell].append(gem)
	required_gihs = pickups.size()
	for altar in altars:
		if altar is PURGATORY:
			gihs_changed.connect(altar.update_progress.bind(required_gihs))


func apply_pickup_surface(material: StandardMaterial3D, normal: Texture2D) -> void:
	material.albedo_texture = preload("res://models/pickup_surface.png")
	material.normal_enabled = true
	material.normal_texture = normal
	material.normal_scale = 0.6
	material.roughness = 0.8


func placeholder_material(texture: Texture2D, tint: Color) -> StandardMaterial3D:
	var surface := StandardMaterial3D.new()
	surface.albedo_texture = texture
	surface.albedo_color = tint
	surface.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return surface


func has_duality_slot() -> bool:
	return forced_altar == "Duality" or (duality_eligible and (delusions_available or wishes_altar_present))


func eligible_altar_types() -> Array[String]:
	var kinds: Array[String] = ["Chance"]
	if gambling:
		return kinds
	if level_number >= CHAOS.FIRST_LEVEL:
		kinds.append("Chaos")
	if echo_allowed:
		kinds.append("Echo")
		if not vandalism:
			kinds.append("Passage")
	if protection_allowed:
		kinds.append("Protection")
	if has_duality_slot():
		kinds.append("Duality")
	if level_number >= CURSES.FIRST_LEVEL and not curses_forced:
		kinds.append("Curses")
	if reroll_allowed and level_number >= REROLL_ALTAR.FIRST_LEVEL:
		kinds.append("Reroll")
	if wishes_spawn_weight > 0.0 and level_number >= WISHES.FIRST_LEVEL:
		kinds.append("Wishes")
	return kinds


func configure_altars() -> void:
	if boss_round:
		return
	var slots := altars.duplicate()
	slots.shuffle()
	var kinds := eligible_altar_types()
	var limited := ["Protection", "Chaos", "Duality", "Curses", "Reroll", "Wishes"]
	if burnout:
		limited.append_array(["Echo", "Purgatory"])
		if purgatory_allowed:
			kinds.append("Purgatory")
	var placed := {}
	if guarantees_protection() and not slots.is_empty():
		configure_altar(slots.pop_back(), "Protection")
		placed["Protection"] = 1
		if not burnout:
			kinds.erase("Protection")
	if purgatory_allowed and not slots.is_empty():
		configure_altar(slots.pop_back(), "Purgatory")
		placed["Purgatory"] = 1
	if purification_allowed and not slots.is_empty():
		configure_altar(slots.pop_back(), "Purification")
	if curses_forced and not slots.is_empty():
		configure_altar(slots.pop_back(), "Curses")
	if wishes_altar_present:
		configure_altar(slots.pop_back(), "Wishes")
		kinds.erase("Wishes")
	if has_forced_altar_slot() and not slots.is_empty():
		configure_altar(slots.pop_back(), forced_altar)
		placed[forced_altar] = int(placed.get(forced_altar, 0)) + 1
		if forced_altar in limited and (not burnout or forced_altar not in ["Protection", "Echo", "Purgatory"]):
			kinds.erase(forced_altar)
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	for altar in slots:
		var weights := PackedFloat32Array()
		for kind in kinds:
			weights.append(0.2 if kind == "Chaos" else (wishes_spawn_weight if kind == "Wishes" else 1.0))
		var kind: String = kinds[rng.rand_weighted(weights)]
		configure_altar(altar, kind)
		placed[kind] = int(placed.get(kind, 0)) + 1
		var limit := 2 if burnout and kind in ["Protection", "Echo", "Purgatory"] else 1
		if kind in limited and placed[kind] >= limit:
			kinds.erase(kind)


func configure_altar(altar: CHANCE_ALTAR, kind: String) -> void:
	match kind:
		"Chance":
			altar.install_chance_model()
			return
		"Echo": altar.set_script(ECHO)
		"Passage": altar.set_script(PASSAGE)
		"Protection":
			altar.set_script(PROTECTION)
			protection = altar
		"Purgatory":
			altar.set_script(PURGATORY)
			purgatory = altar
			purgatory.delay_disabled = greed_delusion
		"Chaos": altar.set_script(CHAOS)
		"Duality": altar.set_script(DUALITY)
		"Curses": altar.set_script(CURSES)
		"Purification": altar.set_script(PURIFICATION)
		"Reroll": altar.set_script(REROLL_ALTAR)
		"Perfection": altar.set_script(PERFECTION)
		"Wishes":
			altar.set_script(WISHES)
			wishes_altar_present = true
	altar.setup()


func make_tile_plan(junction_count := 0) -> Array[bool]:
	var bonus_tiles := 0
	if route_tile_target > 0:
		var ordinary_tiles := maxi(0, route_tile_target - junction_count)
		bonus_tiles = randi_range(floori(ordinary_tiles / 11.0), floori(ordinary_tiles * 3.0 / 13.0))
		gih_tile_count = ordinary_tiles - bonus_tiles
	elif first_level:
		if gih_tile_count == 6:
			bonus_tiles = randi_range(0, 1)
	else:
		bonus_tiles = randi_range(floori(gih_tile_count * 0.1), floori(gih_tile_count * 0.3))
	var plan: Array[bool] = []
	for i in gih_tile_count + bonus_tiles:
		plan.append(i < gih_tile_count)
	plan.shuffle()
	return plan


func generate() -> void:
	var plan: Array[bool] = []
	if route_tile_target <= 0:
		plan = make_tile_plan()
	var altar_slots := altar_slot_count()
	var junction_count := altar_slots
	if maxi(plan.size(), route_tile_target) >= 12:
		junction_count += randi_range(1, 2)
	if route_tile_target > 0:
		plan = make_tile_plan(junction_count)
	# A tree with four roots and N junctions needs at least 4 + 2N terminal tiles.
	while plan.size() < LANES.size() + 2 * junction_count:
		plan.append(true)
	for attempt in 24:
		if build_routes(plan, junction_count, attempt >= 8):
			place_altars(altar_slots)
			install_spawn_emblem()
			return
		for tile in $Chunks.get_children():
			tile.free()
		pickups.clear()
		hunger_items.clear()
		hunger_item_serial = 0
		seams.clear()
		route_tiles.clear()
		junction_centers.clear()
		lowest_map_y = INF
		# Widen the budget for rare tight layouts without dropping their junctions.
		if junction_count > 0 and attempt in [7, 15]:
			for extra in LANES.size() * 2:
				plan.append(true)
			plan.shuffle()
	push_error("Could not build a connected level")


func install_spawn_emblem() -> void:
	var emblem := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 3.0 * TILE_FOOT.x
	emblem.mesh = quad
	emblem.rotation.x = -PI / 2.0
	emblem.position.y = TILE_FOOT.y + 0.003
	emblem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.albedo_texture = SPAWN_EMBLEM
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emblem.material_override = material
	$Chunks/SpawnPlatform.add_child(emblem)


func has_forced_altar_slot() -> bool:
	if (forced_altar == "Passage" and vandalism) or (forced_altar == "Curses" and curses_forced):
		return false
	if forced_altar == "Wishes":
		return not wishes_altar_present and "Wishes" in eligible_altar_types()
	if forced_altar == "Reroll":
		return "Reroll" in eligible_altar_types()
	return forced_altar not in ["", "None", "Purgatory", "Purification"]


func guarantees_protection() -> bool:
	return protection_forced and forced_altar != "Protection"


func altar_slot_count() -> int:
	if boss_round:
		return 0
	return maxi(altar_count + (2 if burnout else 0), int(purgatory_allowed) + int(purification_allowed)
		+ int(wishes_altar_present) + int(curses_forced) + int(has_forced_altar_slot()) + int(guarantees_protection())) + int(more_altars)


func place_altars(count: int) -> void:
	junction_centers.shuffle()
	for gem in junction_centers.slice(0, count):
		var tile := gem.get_parent() as Node3D
		pickups.erase(gem)
		gem.free()
		make_altar(tile, Vector3.RIGHT * 2.5 * TILE_FOOT.x)
	junction_centers.clear()


func make_altar(tile: Node3D, at: Vector3) -> CHANCE_ALTAR:
	var altar := CHANCE_ALTAR.new()
	altar.name = "Altar"
	altar.position = at
	tile.add_child(altar)
	slab(altar, 0.0, 0.0, WALK_Y + 3.7, 0.45, 0.45, 3.7)
	altar.get_child(0).get_child(1).material_override = placeholder_material(null, Color.WHITE)
	altars.append(altar)
	return altar


func distribute_budget(total: int, junctions: Array[int]) -> Array[int]:
	var sizes: Array[int] = []
	var minimum := 0
	for count in junctions:
		sizes.append(1 + count * 2)
		minimum += sizes.back()
	for i in range(minimum, total):
		var smallest := sizes.find(sizes.min())
		sizes[smallest] += 1
	return sizes


func make_frontier(start: Vector3, facing: Vector3, size: int, junctions: int) -> Dictionary:
	var available := size - (1 + junctions * 2)
	return {"start": start, "facing": facing, "guide": facing, "size": size, "junctions": junctions,
		"prefix": randi_range(0, mini(16, available / 3)) if junctions > 0 else 0}


func build_routes(plan: Array[bool], junction_count: int, spread_out: bool) -> bool:
	var occupied := {}
	var spawn_tile := tile_at("SpawnPlatform", Vector3.ZERO, Vector3.RIGHT)
	slab(spawn_tile, 0, 0, WALK_Y, 8, 8)
	slab(spawn_tile, 0, 0, 3, 5, 5)
	for body in spawn_tile.get_children():
		index_footprint(footprint(body), occupied)

	var directions := LANES.duplicate()
	directions.shuffle()
	var junctions: Array[int] = [0, 0, 0, 0]
	for i in junction_count:
		junctions[i % directions.size()] += 1
	var sizes := distribute_budget(plan.size(), junctions)
	var frontiers: Array[Dictionary] = []
	for i in directions.size():
		var direction: Vector3 = directions[i]
		var branch := tile_at("SpawnBranch", direction * 4.0, direction)
		strip(branch, 0, 2)
		index_footprint(footprint(branch.get_child(0)), occupied)
		frontiers.append(make_frontier(direction * 6.0, direction, sizes[i], junctions[i]))

	ice_remaining = 0
	if level_number >= PROGRESSION.unlock(PROGRESSION.ICE):
		var candidates: Array[int] = []
		for i in sizes.size():
			if sizes[i] >= 5:
				candidates.append(i)
		if not candidates.is_empty():
			var root: int = candidates.pick_random()
			frontiers[root].ice_region = true
			ice_remaining = randi_range(5, mini(sizes[root], floori(level_number * 1.5)))
	var plan_index := 0
	var rich_remaining := 3
	while not frontiers.is_empty():
		var index := randi_range(0, frontiers.size() - 1)
		var route: Dictionary = frontiers.pop_at(index)
		var reserved: Array[Dictionary] = []
		for other in frontiers:
			reserved.append(frontier_reservation(other))
		route.icy = route.get("ice_region", false) and ice_remaining > 0
		var needs_junction: bool = route.junctions > 0
		if needs_junction and route.prefix <= 0:
			var children = place_route_tile("junction", route, occupied, reserved)
			if children != null:
				frontiers.append_array(children)
				continue
		if needs_junction and route.size <= 1 + route.junctions * 2:
			return false
		var has_gihs: bool = plan[plan_index]
		var choices := (GIH_TILES if has_gihs else EMPTY_TILES).duplicate()
		if level_number >= 8 and has_gihs:
			choices.append_array(LATE_TILES)
		if route.icy and has_gihs:
			choices.append_array(ICE_TILES)
		if first_level and has_gihs and rich_remaining > 0:
			choices = ["ceiling"]
			rich_remaining -= 1
		if boss_round:
			choices = choices.filter(func(kind): return not String(kind).to_lower().begins_with("highrise"))
		choices.shuffle()
		# On a retry, favor keeping narrow areas open while still allowing bends.
		if spread_out and has_gihs and "straight" in choices and randf() < 0.5:
			choices.erase("straight")
			choices.push_front("straight")
		if not has_gihs:
			choices.append("empty_straight")
		var placed := false
		for kind: String in choices:
			var next = place_route_tile(kind, route, occupied, reserved)
			if next != null:
				frontiers.append_array(next)
				placed = true
				break
		if not placed:
			return false
		plan_index += 1
	return plan_index == plan.size()


func frontier_reservation(route: Dictionary) -> Dictionary:
	return corridor(route.start, route.facing, route.size * STRAIGHT_LENGTH)


func place_route_tile(kind: String, route: Dictionary, occupied: Dictionary,
		reserved: Array[Dictionary]) -> Variant:
	var pickup_count := pickups.size()
	var previous_low := lowest_map_y
	var end := append_tile(kind, route.start, route.facing)
	var tile := $Chunks.get_child(-1) as Node3D
	var shapes: Array[Dictionary] = []
	for body in tile.get_children():
		if body is StaticBody3D:
			shapes.append(footprint(body))
	var children: Array[Dictionary] = []
	var direction: Vector3 = seams.back().exit_facing
	var guide: Vector3 = direction if kind == "ice_hairpin" else route.guide
	var can_continue: bool = route.size == 1 or direction.dot(guide) >= 0.6
	if kind == "junction":
		var fork_counts: Array[int] = [0, 0, 0]
		for i in route.junctions - 1:
			fork_counts[i % 3] += 1
		fork_counts.shuffle()
		var sizes := distribute_budget(route.size, fork_counts)
		var side := direction.cross(Vector3.UP)
		var center: Vector3 = route.start + direction * (STRAIGHT_LENGTH * 0.5)
		# Keep the future pillar clear even though altars are chosen after generation.
		shapes.append(corridor(center + Vector3.UP * 3.7 - direction * 0.225, direction, 0.45, 0.45, 3.7))
		var exits: Array[Vector3] = [direction, side, -side]
		for i in exits.size():
			var seam := end if i == 0 else center + exits[i] * (STRAIGHT_LENGTH * 0.5)
			children.append(make_frontier(seam, exits[i], sizes[i], fork_counts[i]))
	elif kind in ["y_split", "x_cross", "ice_ring"] and route.junctions == 0 and route.size >= (3 if kind == "y_split" else 4):
		var side: Vector3 = route.facing.cross(Vector3.UP)
		var ports: Array[Vector3] = [end]
		var exits: Array[Vector3] = [direction]
		if kind == "ice_ring":
			var center: Vector3 = route.start + route.facing * 5.0
			ports.append_array([center + side * 5.0, center - side * 5.0])
			exits.append_array([side, -side])
		else:
			ports.append(route.start + route.facing * 10.0)
			exits.append(direction)
			if kind == "x_cross":
				ports.append(route.start + side * 6.5)
				exits.append(-direction)
		var empty_junctions: Array[int] = []
		empty_junctions.resize(ports.size())
		empty_junctions.fill(0)
		var sizes := distribute_budget(route.size - 1, empty_junctions)
		for i in ports.size():
			children.append(make_frontier(ports[i], exits[i], sizes[i], 0))
	elif route.size > 1:
		children.append({"start": end, "facing": direction, "guide": guide, "size": route.size - 1,
			"junctions": route.junctions, "prefix": route.prefix - 1})
	var clearance: Array[Dictionary] = shapes.duplicate()
	for child in children:
		clearance.append(frontier_reservation(child))
	if not can_continue or indexed_overlap(clearance, occupied) or overlaps_any(clearance, reserved):
		lowest_map_y = previous_low
		pickups.resize(pickup_count)
		seams.pop_back()
		tile.free()
		return null

	if route.get("icy", false):
		ice_remaining -= 1
		tile.set_meta(&"ice", true)
		for body in tile.get_children():
			if body is StaticBody3D:
				body.set_meta(&"ice", true)
				body.get_child(1).set_instance_shader_parameter(&"icy", true)
		for child in children:
			child.ice_region = true
	for shape in shapes:
		index_footprint(shape, occupied)
	if kind == "junction":
		junction_centers.append(tile.get_meta(&"center_gih"))
		tile.remove_meta(&"center_gih")
	route_tiles.append(tile)
	return children


func footprint_cells(shape: Dictionary) -> Array[Vector2i]:
	var points: PackedVector2Array = shape.points
	if shape.has("corridor"):
		var cells := {}
		var segments: int = shape.corridor
		for i in segments:
			var a := float(i) / segments
			var b := float(i + 1) / segments
			for cell in cells_in_bounds([points[0].lerp(points[3], a), points[0].lerp(points[3], b),
					points[1].lerp(points[2], a), points[1].lerp(points[2], b)]):
				cells[cell] = true
		var result: Array[Vector2i] = []
		result.assign(cells.keys())
		return result
	return cells_in_bounds(points)


func cells_in_bounds(points: PackedVector2Array) -> Array[Vector2i]:
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	var first := Vector2i((bounds.position / 12.0).floor())
	var last := Vector2i((bounds.end / 12.0).floor())
	var cells: Array[Vector2i] = []
	for x in range(first.x, last.x + 1):
		for z in range(first.y, last.y + 1):
			cells.append(Vector2i(x, z))
	return cells


func index_footprint(shape: Dictionary, occupied: Dictionary) -> void:
	for cell in footprint_cells(shape):
		if not occupied.has(cell):
			occupied[cell] = []
		occupied[cell].append(shape)


func indexed_overlap(shapes: Array[Dictionary], occupied: Dictionary) -> bool:
	for shape in shapes:
		for cell in footprint_cells(shape):
			if occupied.has(cell):
				for other in occupied[cell]:
					if footprints_overlap(shape, other):
						return true
	return false


func corridor(start: Vector3, facing: Vector3, length: float, width := CONNECTOR_WIDTH, depth := 1.0) -> Dictionary:
	var side := facing.cross(Vector3.UP) * width * 0.5
	return {"points": PackedVector2Array([
		horizontal(start - side), horizontal(start + side),
		horizontal(start + facing * length + side), horizontal(start + facing * length - side)]),
		"low": start.y - depth, "high": start.y, "corridor": maxi(1, ceili(length / 12.0))}


func horizontal(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


func footprint(body: StaticBody3D) -> Dictionary:
	var bounds: AABB = (body.get_child(1) as MeshInstance3D).get_aabb()
	var points := PackedVector2Array()
	var collision := (body.get_child(0) as CollisionShape3D).shape
	if collision is ConvexPolygonShape3D:
		for point in collision.points:
			points.append(horizontal(to_local(body.to_global(point)) / TILE_FOOT))
	else:
		for x in [bounds.position.x, bounds.end.x]:
			for z in [bounds.position.z, bounds.end.z]:
				points.append(horizontal(to_local(body.to_global(Vector3(x, 0, z))) / TILE_FOOT))
	var center_y := to_local(body.global_position).y
	return {"points": Geometry2D.convex_hull(points), "low": (center_y + bounds.position.y) / TILE_FOOT.y,
		"high": (center_y + bounds.end.y) / TILE_FOOT.y}


func overlaps_any(shapes: Array[Dictionary], occupied: Array[Dictionary]) -> bool:
	for shape in shapes:
		for other in occupied:
			if footprints_overlap(shape, other):
				return true
	return false


func footprints_overlap(shape: Dictionary, other: Dictionary) -> bool:
	if minf(shape.high, other.high) - maxf(shape.low, other.low) < 0.001:
		return false
	var first: PackedVector2Array = shape.points
	var second: PackedVector2Array = other.points
	return not has_separating_axis(first, second) and not has_separating_axis(second, first)


func has_separating_axis(first: PackedVector2Array, second: PackedVector2Array) -> bool:
	# Project in a nearby frame so long routes do not lose precision at shared seams.
	var origin := first[0]
	for i in first.size():
		var edge := first[(i + 1) % first.size()] - first[i]
		if edge.is_zero_approx():
			continue
		var axis := edge.orthogonal().normalized()
		var first_low := INF
		var first_high := -INF
		var second_low := INF
		var second_high := -INF
		for point in first:
			var offset := (point - origin).dot(axis)
			first_low = minf(first_low, offset)
			first_high = maxf(first_high, offset)
		for point in second:
			var offset := (point - origin).dot(axis)
			second_low = minf(second_low, offset)
			second_high = maxf(second_high, offset)
		if minf(first_high, second_high) - maxf(first_low, second_low) < 0.002:
			return true
	return false


# Origin is the center of the incoming seam on the walk surface, in feet.
# Each tile uses local +X forward and +Z across the walking lane.
func append_tile(kind: String, incoming: Vector3, facing: Vector3) -> Vector3:
	var tile := tile_at(kind, incoming, facing)
	var exit_facing := facing
	var outgoing := Vector3(5, 0, 0)
	match kind:
		"junction":
			strip(tile, 0, STRAIGHT_LENGTH)
			for side in [-2.0, 2.0]:
				slab(tile, 2.5, side, WALK_Y, CONNECTOR_WIDTH, 1.0)
			var center := Vector3(2.5, 0, 0)
			tile.set_meta(&"center_gih", gih(tile, center))
			for ray: Vector3 in LANES:
				gih(tile, center + ray * 1.0)
				gih(tile, center + ray * 2.0)
		"zigzag", "y_split", "x_cross", "ice_omega", "ice_hairpin", "ice_ring", "ice_bridge":
			var path_end := build_shape_tile(tile, kind)
			outgoing = path_end[0]
			var local_direction: Vector3 = path_end[1]
			exit_facing = facing * local_direction.x + facing.cross(Vector3.UP) * local_direction.z
		"empty_straight":
			strip(tile, 0, STRAIGHT_LENGTH)
		"straight", "ceiling":
			strip(tile, 0, STRAIGHT_LENGTH)
			gih_trail(tile, [Vector3(0.5, 0, 0), Vector3(4.5, 0, 0)], 6)
			if kind == "ceiling":
				var roof_height := GRID.CHUNK_SIZE.y / TILE_FOOT.y - 1.0
				strip(tile, 0, STRAIGHT_LENGTH, roof_height)
				gih_trail(tile, [Vector3(0.5, roof_height, 0), Vector3(4.5, roof_height, 0)], 6)
		"turn_left", "turn_right", "turn_45", "turn_45_left":
			var joint := Vector3(3, 0, 0)
			var turn := deg_to_rad(45.0 if kind == "turn_45" else (-45.0 if kind == "turn_45_left" else (90.0 if kind == "turn_right" else -90.0)))
			var onward := Vector3(cos(turn), 0, sin(turn))
			outgoing = joint + onward * 3.0
			exit_facing = facing * onward.x + facing.cross(Vector3.UP) * onward.z
			var half_width := CONNECTOR_WIDTH * 0.5
			var across := Vector3(-onward.z, 0, onward.x)
			var miter := Vector3(-tan(turn * 0.5), 0, 1) * half_width
			var entry_side := Vector3.BACK * half_width
			flat_section(tile, [-entry_side, entry_side, joint + miter, joint - miter])
			flat_section(tile, [joint - miter, joint + miter,
				outgoing + across * half_width, outgoing - across * half_width])
			gih_trail(tile, [Vector3(0.5, 0, 0), joint, outgoing - onward * 0.5], 7)
		"jump":
			# A four-foot cut across the full three-foot-wide lane.
			strip(tile, 0, 3)
			strip(tile, 7, 10)
			gih_trail(tile, [Vector3(0.65, 0, 0), Vector3(2.55, 0, 0)], 3)
			gih_trail(tile, [Vector3(7.45, 0, 0), Vector3(9.35, 0, 0)], 3)
			var lateral_offset := CONNECTOR_WIDTH * 0.25
			gih(tile, Vector3(5.0, 1.65, -lateral_offset))
			gih(tile, Vector3(5.0, 1.65, lateral_offset))
			outgoing.x = 10
		"long_rise", "short_rise", "long_descent", "short_descent":
			var length := 10.0 if kind.begins_with("long") else STRAIGHT_LENGTH
			var height := 5.0 if kind.ends_with("_rise") else -5.0
			strip(tile, 0, CONNECTOR_DEPTH)
			ramp(tile, CONNECTOR_DEPTH, length - CONNECTOR_DEPTH, 0.0, height)
			strip(tile, length - CONNECTOR_DEPTH, length, height)
			outgoing = Vector3(length, height, 0)
		"wall_climb":
			strip(tile, 0, 1)
			strip(tile, 9, 10, WALLHOP_HEIGHT)
			for side in [-1.5, 1.5]:
				slab(tile, 5, side, WALK_Y + WALLHOP_HEIGHT, 8, 1, WALLHOP_HEIGHT)
			outgoing = Vector3(10, WALLHOP_HEIGHT, 0)
	var output := incoming + facing * outgoing.x + facing.cross(Vector3.UP) * outgoing.z
	output.y += outgoing.y
	seams.append({"kind": kind, "entry": incoming, "exit": output, "facing": facing, "exit_facing": exit_facing})
	return output


# Ribbons are mitered at their joins. Their end widths match the standard 3-foot seam.
func ribbon(path: Array, width: float, entrance := 3.0, exit := 3.0) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in path.size():
		var point: Vector2 = path[i]
		var previous: Vector2 = path[maxi(0, i - 1)]
		var next: Vector2 = path[mini(path.size() - 1, i + 1)]
		var before := (point - previous).normalized().orthogonal()
		var after := (next - point).normalized().orthogonal()
		var offset := (before + after).normalized()
		var span := width * 0.5 / maxf(0.35, offset.dot(after))
		if i == 0:
			span = entrance * 0.5
		elif i == path.size() - 1:
			span = exit * 0.5
		left.append(point + offset * span)
		right.append(point - offset * span)
	right.reverse()
	left.append_array(right)
	return left


func route_polygon(tile: Node3D, outline: PackedVector2Array) -> void:
	var indices := Geometry2D.triangulate_polygon(outline)
	for i in range(0, indices.size(), 3):
		var points := PackedVector3Array()
		for height in [0.0, -1.0]:
			for corner in [0, 2, 1]:
				var point := outline[indices[i + corner]]
				points.append(Vector3(point.x, height, point.y) * TILE_FOOT)
		add_prism(tile, points, [[0, 1, 2], [5, 4, 3], [3, 4, 1, 0], [4, 5, 2, 1], [5, 3, 0, 2]])


func route_pickups(tile: Node3D, path: Array) -> void:
	var curve := Curve3D.new()
	for point: Vector2 in path:
		curve.add_point(Vector3(point.x, 0.0, point.y))
	var length := curve.get_baked_length()
	for i in maxi(1, floori(length / 0.83)):
		gih(tile, curve.sample_baked(minf(length - 0.2, 0.42 + i * 0.83)))


func build_shape_tile(tile: Node3D, kind: String) -> Array:
	var paths: Array = []
	var exit := Vector3(10, 0, 0)
	var direction := Vector3.RIGHT
	match kind:
		"zigzag":
			paths = [[Vector2.ZERO, Vector2(2, 0), Vector2(8, 6.5), Vector2(10, 6.5)]]
			exit.z = 6.5
		"y_split", "x_cross":
			paths = [[Vector2.ZERO, Vector2(1.5, 0), Vector2(5, 3.25), Vector2(8.5, 6.5), Vector2(10, 6.5)],
				[Vector2(4.5, 3.6), Vector2(8.5, 0), Vector2(10, 0)]]
			if kind == "x_cross":
				paths.append([Vector2(0, 6.5), Vector2(1.5, 6.5), Vector2(5.5, 2.9)])
			exit.z = 6.5
		"ice_omega":
			var crown: Array = [Vector2(2.9, 1.5), Vector2(3.2, 2.3), Vector2(2.1, 4.0), Vector2(2.1, 5.8),
				Vector2(3.1, 7.35), Vector2(5, 7.9), Vector2(6.9, 7.35), Vector2(7.9, 5.8),
				Vector2(7.9, 4.0), Vector2(6.8, 2.3), Vector2(7.1, 1.5)]
			strip(tile, 0, 10)
			route_pickups(tile, [Vector2.ZERO, Vector2(10, 0)])
			# The two feet meet the top edge of the straight path without overlapping it.
			crown[1].x = crown[0].x
			crown[-2].x = crown[-1].x
			route_polygon(tile, ribbon(crown, 1.2, 1.2, 1.2))
			route_pickups(tile, crown)
			return [exit, direction]
		"ice_hairpin":
			var bend: Array = [Vector2.ZERO, Vector2(5, 0), Vector2(6.7, 0.7), Vector2(7.1, 1.4),
				Vector2(7.3, 2.5), Vector2(8.1, 3.2), Vector2(9.1, 3.2), Vector2(9.8, 2.4),
				Vector2(10, 1.3), Vector2(10, -3.7)]
			route_polygon(tile, ribbon(bend, 1.05))
			route_pickups(tile, bend)
			return [Vector3(10, 0, -3.7), Vector3.FORWARD]
		"ice_ring":
			build_ring_tile(tile)
			return [exit, direction]
		"ice_bridge":
			var rise := 0.5 / TILE_FOOT.y
			strip(tile, 0, 0.75)
			ramp(tile, 0.75, 2.5, 0, rise)
			ramp(tile, 2.5, 4.25, rise, 0)
			strip(tile, 4.25, 5)
			gih_trail(tile, [Vector3(0.4, 0, 0), Vector3(0.75, 0, 0), Vector3(2.5, rise, 0), Vector3(4.25, 0, 0), Vector3(4.6, 0, 0)], 7)
			return [Vector3(5, 0, 0), direction]
	var outline := PackedVector2Array()
	for path: Array in paths:
		var shape := ribbon(path, 2.0)
		if outline.is_empty():
			outline = shape
		else:
			var joined := Geometry2D.merge_polygons(outline, shape)
			outline = joined[0]
		route_pickups(tile, path)
	route_polygon(tile, outline)
	return [exit, direction]


func build_ring_tile(tile: Node3D) -> void:
	var center := Vector2(5, 0)
	var outer := 4.2
	var inner := 2.4
	var half_angle := asin(1.5 / outer)
	var angles := PackedFloat32Array()
	for quadrant in 4:
		var angle := quadrant * PI * 0.5
		angles.append(angle - half_angle)
		angles.append(angle + half_angle)
		for step in range(1, 5):
			angles.append(angle + lerpf(half_angle, PI * 0.5 - half_angle, step / 5.0))
		var forward := Vector2.from_angle(angle)
		var seam := center + forward * (outer * cos(half_angle))
		route_polygon(tile, ribbon([seam, center + forward * 5.0], 3.0))
		gih(tile, Vector3(seam.x, 0, seam.y))
	for i in angles.size():
		var a := Vector2.from_angle(angles[i])
		var b := Vector2.from_angle(angles[(i + 1) % angles.size()])
		route_polygon(tile, PackedVector2Array([center + a * outer, center + b * outer, center + b * inner, center + a * inner]))
		var gift := center + a * ((outer + inner) * 0.5)
		gih(tile, Vector3(gift.x, 0, gift.y))


func tile_at(title: String, origin: Vector3, direction: Vector3) -> Node3D:
	var tile := Node3D.new()
	tile.name = title
	$Chunks.add_child(tile, true)
	tile.position = origin * TILE_FOOT
	tile.rotation.y = atan2(-direction.z, direction.x)
	return tile


func strip(tile: Node3D, from: float, to: float, height := 0.0) -> void:
	slab(tile, (from + to) * 0.5, 0, WALK_Y + height, to - from, CONNECTOR_WIDTH)


func slab(tile: Node3D, x: float, z: float, top: float, length: float, width: float, depth := 1.0) -> void:
	var body := StaticBody3D.new()
	tile.add_child(body)
	body.position = Vector3(x, top - WALK_Y - depth * 0.5, z) * TILE_FOOT
	var mesh := BoxMesh.new()
	mesh.size = Vector3(length, depth, width) * TILE_FOOT
	mesh.subdivide_width = ceili(length * 2)
	mesh.subdivide_depth = ceili(width * 2)
	mesh.subdivide_height = ceili(depth)
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	add_surface(body, mesh, shape)


func flat_section(tile: Node3D, outline: Array) -> void:
	var points := PackedVector3Array()
	for point: Vector3 in outline:
		points.append(point * TILE_FOOT)
	for point: Vector3 in outline:
		points.append((point - Vector3.UP) * TILE_FOOT)
	add_prism(tile, points, [[0, 1, 2, 3], [7, 6, 5, 4],
		[4, 5, 1, 0], [5, 6, 2, 1], [6, 7, 3, 2], [7, 4, 0, 3]])


func ramp(tile: Node3D, from: float, to: float, start_y: float, end_y: float) -> void:
	var points := PackedVector3Array()
	for z in [-CONNECTOR_WIDTH / 2.0, CONNECTOR_WIDTH / 2.0]:
		for point in [
			Vector2(from, start_y), Vector2(to, end_y),
			Vector2(to, end_y - 1.0), Vector2(from, start_y - 1.0),
		]:
			points.append(Vector3(point.x, point.y, z) * TILE_FOOT)
	add_prism(tile, points, [[0, 4, 5, 1], [3, 2, 6, 7], [0, 1, 2, 3],
		[4, 7, 6, 5], [0, 3, 7, 4], [1, 5, 6, 2]])


func add_prism(tile: Node3D, points: PackedVector3Array, faces: Array) -> void:
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var mesh := ArrayMesh.new()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for face in faces:
		for vertex_index in ([0, 2, 1] if face.size() == 3 else [0, 2, 1, 0, 3, 2]):
			var uv := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
			surface.set_uv(uv[vertex_index])
			surface.add_vertex(points[face[vertex_index]])
	surface.generate_normals()
	surface.commit(mesh)
	var body := StaticBody3D.new()
	tile.add_child(body)
	add_surface(body, mesh, shape)


func add_surface(body: StaticBody3D, mesh: Mesh, shape: Shape3D) -> void:
	var bottom := to_local(body.global_position).y + mesh.get_aabb().position.y
	lowest_map_y = minf(lowest_map_y, bottom)

	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = tile_material
	body.add_child(visual)


func gih_trail(tile: Node3D, path: PackedVector3Array, count: int) -> void:
	var curve := Curve3D.new()
	for point in path:
		curve.add_point(point * TILE_FOOT)
	for index in count:
		var distance := curve.get_baked_length() * index / (count - 1)
		gih(tile, curve.sample_baked(distance) / TILE_FOOT)


func gih(tile: Node3D, position: Vector3) -> Node3D:
	var gem := Node3D.new()
	var visual := MeshInstance3D.new()
	visual.mesh = gih_mesh
	visual.scale = Vector3.ONE * GIH_SIZE
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.material_override = gih_material
	gem.add_child(visual)
	gem.position = position * TILE_FOOT + Vector3.UP * (0.60 * GRID.FOOT)
	gem.set_meta(&"rest_position", gem.position)
	gem.rotation = Vector3(0.5, 0.7, 0.5)
	tile.add_child(gem)
	var glow := MeshInstance3D.new()
	glow.visible = not focus_gih_glow
	glow.mesh = glow_mesh
	glow.scale = Vector3.ONE / GIH_SIZE
	glow.material_override = black_glow
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(glow)
	pickups.append(gem)
	register_hunger_item(gem)
	return gem


func register_hunger_item(gem: Node3D) -> void:
	gem.set_meta(&"hunger_item_id", hunger_item_serial)
	hunger_items[hunger_item_serial] = gem
	hunger_item_serial += 1


func pickup_cell(point: Vector3) -> Vector3i:
	return Vector3i((point / PICKUP_CELL_SIZE).floor())


func query_pickup_cells(bounds: AABB, candidates: Dictionary) -> void:
	var first := pickup_cell(bounds.position)
	var last := pickup_cell(bounds.end)
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			for z in range(first.z, last.z + 1):
				var cell := Vector3i(x, y, z)
				if pickup_cells.has(cell):
					for gem in pickup_cells[cell]:
						candidates[gem] = true


func medal_spawn_position(radius: float) -> Variant:
	var tiles := route_tiles.duplicate()
	tiles.shuffle()
	var space := get_world_3d().direct_space_state
	for tile in tiles:
		var platforms: Array[StaticBody3D] = []
		for child in tile.get_children():
			if child is StaticBody3D:
				var bounds := (child.get_child(1) as MeshInstance3D).mesh.get_aabb()
				if minf(bounds.size.x, bounds.size.z) > radius * 4.0:
					platforms.append(child)
		platforms.shuffle()
		for platform in platforms:
			var bounds := (platform.get_child(1) as MeshInstance3D).mesh.get_aabb()
			for attempt in 8:
				var sample := Vector3(
					randf_range(bounds.position.x + radius, bounds.end.x - radius),
					bounds.end.y + radius + 0.4,
					randf_range(bounds.position.z + radius, bounds.end.z - radius))
				var top := platform.to_global(sample)
				sample.y = bounds.position.y - 0.1
				var ray := PhysicsRayQueryParameters3D.create(top, platform.to_global(sample), 1)
				var hit := space.intersect_ray(ray)
				if hit.get("collider") == platform and hit.normal.y >= 0.5:
					var position := to_local(hit.position) + Vector3.UP * (radius + 0.32)
					if not intersects_beacon(position, position, radius):
						return position
	return null


func golden_gih_color() -> Color:
	return Color("#40f5ff") if alternate_colors else Color("#ffdf3d")


func update_pickup_colors() -> void:
	for tile in fanny_pack_tiles:
		tint_fanny_pack_tile(tile, golden_gih_color())
	black_glow.set_shader_parameter("tint", Color("#ff9f50") if alternate_colors else Color("#a44cff"))
	golden_glow.set_shader_parameter("tint", golden_gih_color())
	trih_glow.set_shader_parameter("tint", Color("#ffdf3d") if alternate_colors else Color("#ff39bd"))
	trih_material.albedo_color = Color("#d7a820") if alternate_colors else Color("#360c50")


func remove_trih(gem: Node3D) -> void:
	pickup_cells.get(pickup_cell(gem.global_position), []).erase(gem)
	trihs.erase(gem)
	gem.hide()
	gem.queue_free()


func remove_all_trihs() -> void:
	for gem in trihs.keys():
		remove_trih(gem)


func trigger_trihs(body_probes: PackedVector3Array, hands: PackedVector3Array, player_size := 1.0) -> Array[Dictionary]:
	var candidates := {}
	var touched := {}
	var probes := body_probes.duplicate()
	probes.append_array(hands)
	for i in probes.size():
		var probe := probes[i]
		var radius := (BODY_PICKUP_RADIUS if i < body_probes.size() else HAND_CONTACT_RADIUS) * player_size + GIH_SIZE * 0.5 * (trih_scale - 1.0)
		candidates.clear()
		query_pickup_cells(AABB(probe, Vector3.ZERO).grow(radius), candidates)
		for gem: Node3D in candidates:
			if trihs.has(gem) and gem.global_position.distance_squared_to(probe) <= radius * radius:
				if not touched.has(gem):
					touched[gem] = {}
				touched[gem][i] = Vector3.ZERO
	var hits: Array[Dictionary] = []
	for gem in touched:
		hits.append(touched[gem])
		remove_trih(gem)
	return hits

static func downward_pickup_point(probe: Vector3, pickup_y: float, reach: float) -> Vector3:
	probe.y = clampf(pickup_y, probe.y - reach, probe.y)
	return probe


func collect_near(body_probes: PackedVector3Array, hands: PackedVector3Array,
		radius_multiplier: float, delta: float, magnet_bonus := 0.0, extra_range := 0.0,
		hand_bonus := PackedFloat32Array(), body_bonus := 0.0,
		reach := 0.0, contact_bonus := 0.0, player_size := 1.0) -> void:
	var hand_radius := (HAND_CONTACT_RADIUS + contact_bonus) * player_size
	body_bonus = (body_bonus + contact_bonus) * player_size
	var body_radius := BODY_PICKUP_RADIUS * player_size
	var base_radius := GIH_SIZE * 1.1
	var multiplier := maxf(0.0, radius_multiplier)
	var radius := (base_radius * (multiplier + magnet_bonus) + extra_range) * player_size
	var trigger_radius := (base_radius * (1.5 * multiplier + magnet_bonus) + extra_range) * player_size
	var candidates := drifting_pickups.duplicate()
	for i in hands.size():
		var bonus := (hand_bonus[i] if i < hand_bonus.size() else 0.0) * player_size
		var sweep := AABB(hands[i] + Vector3.DOWN * reach, Vector3.UP * reach)
		query_pickup_cells(sweep.grow(maxf(trigger_radius + bonus, hand_radius)), candidates)
	for probe in body_probes:
		var sweep := AABB(probe + Vector3.DOWN * reach, Vector3.UP * reach)
		query_pickup_cells(sweep.grow(body_radius + body_bonus), candidates)
	collect_matching(candidates, func(gem: Node3D) -> bool:
		if not gem.has_meta(&"hunger_active"):
			var rest: Vector3 = gem.get_meta(&"rest_position")
			var anchor := gem.get_parent() as Node3D
			var center := anchor.to_global(rest)
			var nearest := Vector3.ZERO
			var nearest_squared := INF
			var pull_bonus := 0.0
			for i in hands.size():
				var offset := downward_pickup_point(hands[i], center.y, reach) - center
				var distance_squared := offset.length_squared()
				var bonus := (hand_bonus[i] if i < hand_bonus.size() else 0.0) * player_size
				if distance_squared < nearest_squared and distance_squared < (trigger_radius + bonus) ** 2:
					nearest = offset
					nearest_squared = distance_squared
					pull_bonus = bonus
			var pull_radius := radius + pull_bonus
			var pull_trigger := trigger_radius + pull_bonus
			var target := center
			if pull_radius > 0.0 and not nearest.is_zero_approx():
				var strength := 1.0
				if nearest_squared > pull_radius * pull_radius:
					strength -= smoothstep(pull_radius, pull_trigger, nearest.length())
				target += nearest.limit_length(pull_radius) * (0.8 * strength)
			var eased := gem.global_position.lerp(target, 1.0 - exp(-18.0 * delta))
			gem.global_position = center + (eased - center).limit_length(pull_radius)
			if target == center and gem.global_position.distance_squared_to(center) < 0.000001:
				gem.position = rest
				drifting_pickups.erase(gem)
			elif gem.global_position != center:
				drifting_pickups[gem] = true
		for i in hands.size():
			var closest := downward_pickup_point(hands[i], gem.global_position.y, reach)
			if gem.global_position.distance_squared_to(closest) <= hand_radius * hand_radius:
				return true
		for probe in body_probes:
			var closest := downward_pickup_point(probe, gem.global_position.y, reach)
			if gem.global_position.distance_squared_to(closest) <= (body_radius + body_bonus) ** 2:
				return true
		return false)


func collect_in_bounds(bounds: AABB) -> void:
	var candidates := drifting_pickups.duplicate()
	query_pickup_cells(bounds.grow(GIH_SIZE), candidates)
	collect_matching(candidates, func(gem: Node3D) -> bool:
		return bounds.intersects(gem.global_transform * AABB(-Vector3.ONE * GIH_SIZE * 0.5, Vector3.ONE * GIH_SIZE)))


func collect_on_tile(tile: Node3D, touches: Callable) -> void:
	if not is_instance_valid(tile) or tile.has_meta(&"collapsed"):
		return
	var candidates := {}
	for child in tile.get_children():
		if child.has_meta(&"rest_position"):
			candidates[child] = true
	collect_matching(candidates, func(gem: Node3D) -> bool: return touches.call(gem.global_position))


func gih_idol_targets(origin: Vector3, reserved: Dictionary) -> Array[Node3D]:
	gih_idol_pity.remaining = maxi(0, gih_idol_pity.remaining - 1)
	if gih_idol_pity.remaining > 0 and randf() >= 0.01 * gih_idol_stacks:
		return []
	var nearby := drifting_pickups.duplicate()
	query_pickup_cells(AABB(origin, Vector3.ZERO).grow(GIH_IDOL_RADIUS), nearby)
	var distances := {}
	for gem: Node3D in nearby:
		if not gem.visible or gem.has_meta(&"hollow_hidden") or trihs.has(gem) or reserved.has(gem):
			continue
		var distance := origin.distance_squared_to(gem.global_position)
		if distance <= GIH_IDOL_RADIUS ** 2:
			distances[gem] = distance
	if distances.size() < GIH_IDOL_BATCH:
		return []
	var ordered := distances.keys()
	ordered.sort_custom(func(a, b): return distances[a] < distances[b])
	var targets: Array[Node3D] = []
	targets.assign(ordered.slice(0, GIH_IDOL_BATCH))
	gih_idol_pity.remaining = 100
	return targets


func collect_matching(candidates: Dictionary, matches: Callable) -> void:
	if has_meta(&"replica"):
		return
	var collected := 0
	var passage_gold := 0
	var tile_bonuses: Array[float] = []
	var pending: Array[Node3D] = []
	var reserved := {}
	for gem: Node3D in candidates:
		if gem.visible and not gem.has_meta(&"hollow_hidden") and not trihs.has(gem) and matches.call(gem):
			pending.append(gem)
			reserved[gem] = true
	var next := 0
	while next < pending.size():
		var gem := pending[next]
		next += 1
		gem.hide()
		if gih_idol_stacks > 0:
			for nearby in gih_idol_targets(gem.global_position, reserved):
				pending.append(nearby)
				reserved[nearby] = true
		if gem == closest_gih:
			closest_gih = null
			highlight_refresh = 0.0
			highlight.hide()
		drifting_pickups.erase(gem)
		if gem.has_meta(&"passage_gold"):
			passage_gold += 1
			continue
		collected += 1
		if golden_phase:
			var tile := gem.get_parent() as Node3D
			if fanny_pack_tiles.has(tile):
				var counts: Vector2i = fanny_pack_tiles[tile]
				counts.y -= 1
				if counts.y == 0:
					fanny_pack_tiles.erase(tile)
					tint_fanny_pack_tile(tile, Color("#353535"))
					tile_bonuses.append(fanny_pack_bonus(counts.x))
				else:
					fanny_pack_tiles[tile] = counts

	if passage_gold > 0:
		golden_gihs_collected.emit(passage_gold)
	if collected == 0:
		return
	if golden_phase:
		golden_gihs_picked_up += collected
		golden_gihs_collected.emit(collected)
		for bonus in tile_bonuses:
			fanny_pack_tile_completed.emit(bonus)
		if golden_gihs_picked_up == golden_required:
			all_golden_gihs_collected.emit()
		check_beacon_unlock()
		return
	total += collected
	gihs_changed.emit(total)
	if total == required_gihs:
		begin_golden_phase()


func move_hunger_item(gem: Node3D, target: Vector3) -> void:
	var anchor := gem.get_parent() as Node3D
	var rest: Vector3 = gem.get_meta(&"rest_position")
	if not golden_phase and not trihs.has(gem) and not gem.has_meta(&"passage_gold") and not gem.has_meta(&"hunger_home"):
		gem.set_meta(&"hunger_home", rest)
	var old_cell := pickup_cell(anchor.to_global(rest))
	gem.global_position = target
	gem.set_meta(&"rest_position", gem.position)
	var new_cell := pickup_cell(target)
	if old_cell != new_cell:
		pickup_cells.get(old_cell, []).erase(gem)
		if not pickup_cells.has(new_cell):
			pickup_cells[new_cell] = []
		pickup_cells[new_cell].append(gem)
	drifting_pickups.erase(gem)
	gem.set_meta(&"hunger_active", true)
	hunger_moved[gem.get_meta(&"hunger_item_id")] = true


func advance_hunger_pickups(center: Vector3, radius: float, delta: float, authoritative := true) -> int:
	if radius <= 0.0:
		return 0
	var normal_eaten := 0
	var gold_eaten := 0
	var eaten := 0
	var tile_bonuses: Array[float] = []
	for id in hunger_items.keys():
		var gem = hunger_items[id]
		if not is_instance_valid(gem):
			hunger_items.erase(id)
			hunger_moved.erase(id)
			continue
		if not gem.visible or gem.has_meta(&"hollow_hidden") or gem.get_parent().has_meta(&"collapsed"):
			gem.remove_meta(&"hunger_active")
			continue
		var point: Vector3 = gem.global_position
		if not HUNGER_PICKUP.in_range(center, radius, point):
			gem.remove_meta(&"hunger_active")
			continue
		var next := HUNGER_PICKUP.advance(center, radius, point, delta)
		move_hunger_item(gem, next)
		if not authoritative or next.distance_to(center) > radius + 0.00001:
			continue
		eaten += 1
		drifting_pickups.erase(gem)
		hunger_moved.erase(id)
		gem.remove_meta(&"hunger_active")
		if trihs.has(gem):
			hunger_eaten[id] = 2
			remove_trih(gem)
			continue
		gem.hide()
		if gem == closest_gih:
			closest_gih = null
			highlight_refresh = 0.0
			highlight.hide()
		if gem.has_meta(&"passage_gold"):
			hunger_eaten[id] = 3
		elif golden_phase:
			hunger_eaten[id] = 1
			gold_eaten += 1
			var tile := gem.get_parent() as Node3D
			if fanny_pack_tiles.has(tile):
				var counts := HUNGER_PICKUP.fanny_after_eaten(fanny_pack_tiles[tile])
				if counts.y == 0:
					fanny_pack_tiles.erase(tile)
					tint_fanny_pack_tile(tile, Color("#353535"))
					if counts.x > 0:
						tile_bonuses.append(fanny_pack_bonus(counts.x))
				else:
					fanny_pack_tiles[tile] = counts
		else:
			hunger_eaten[id] = 0
			normal_eaten += 1
	if normal_eaten > 0:
		total += normal_eaten
		hunger_silent_collection = true
		gihs_changed.emit(total)
		hunger_silent_collection = false
		if total >= required_gihs:
			begin_golden_phase()
	if gold_eaten > 0:
		# Counts for tile/level completion, never for balance, yield or pickup cues.
		golden_gihs_picked_up += gold_eaten
		for bonus in tile_bonuses:
			fanny_pack_tile_completed.emit(bonus)
		check_beacon_unlock()
	return eaten


func reset_hunger_for_golden_phase() -> void:
	# Ordinary Gihs are reused as Golden Gihs. Restore the normal-phase
	# origins so consumed or displaced Gihs respawn at their proper locations.
	for gem in pickups:
		if gem.has_meta(&"hunger_home"):
			var id = gem.get_meta(&"hunger_item_id")
			move_hunger_item(gem, gem.get_parent().to_global(gem.get_meta(&"hunger_home")))
			gem.remove_meta(&"hunger_home")
			hunger_moved.erase(id)
		gem.remove_meta(&"hunger_active")
	for id in hunger_eaten.keys():
		if hunger_eaten[id] == 0:
			hunger_eaten.erase(id)


func hunger_pickup_snapshot() -> Dictionary:
	var positions := {}
	var tiles := {}
	for id in hunger_moved:
		var gem = hunger_items.get(id)
		if is_instance_valid(gem) and gem.visible:
			positions[id] = gem.global_position
	for tile in fanny_pack_tiles:
		if tile.has_meta(&"net_tile"):
			tiles[tile.get_meta(&"net_tile")] = fanny_pack_tiles[tile]
	return {golden=golden_phase, eaten=hunger_eaten.duplicate(), positions=positions, fanny=tiles}


func sync_hunger_pickups(state: Dictionary) -> void:
	if state.is_empty() or state.golden != golden_phase:
		return
	for id in state.eaten:
		var gem = hunger_items.get(id)
		if not is_instance_valid(gem):
			continue
		if trihs.has(gem):
			remove_trih(gem)
		else:
			gem.hide()
			gem.remove_meta(&"hunger_active")
			drifting_pickups.erase(gem)
		hunger_moved.erase(id)
	hunger_eaten = state.eaten.duplicate()
	for id in state.positions:
		var gem = hunger_items.get(id)
		if is_instance_valid(gem) and gem.visible:
			move_hunger_item(gem, state.positions[id])
	# Preserve remaining eligible counts across host migration.
	for tile in fanny_pack_tiles.keys():
		if tile.has_meta(&"net_tile") and not state.fanny.has(tile.get_meta(&"net_tile")):
			fanny_pack_tiles.erase(tile)
			tint_fanny_pack_tile(tile, Color("#353535"))
	for id in state.fanny:
		if id >= 0 and id < net_tiles.size() and is_instance_valid(net_tiles[id]):
			fanny_pack_tiles[net_tiles[id]] = state.fanny[id]
			tint_fanny_pack_tile(net_tiles[id], golden_gih_color())


func begin_golden_phase() -> void:
	if golden_phase:
		return
	reset_hunger_for_golden_phase()
	golden_phase = true
	golden_phase_start = collapse_clock
	golden_required = pickups.size()
	closest_gih = null
	highlight.hide()
	drifting_pickups.clear()
	for gem in pickups:
		gem.position = gem.get_meta(&"rest_position")
		var visual := gem.get_child(0) as MeshInstance3D
		visual.mesh = golden_gih_mesh
		visual.material_override = golden_gih_material
		visual.get_child(0).material_override = golden_glow
		if not gem.has_meta(&"hollow_hidden"):
			gem.show()
	if fanny_pack_equipped:
		mark_fanny_pack_tiles()

	schedule_collapse(level_number)
	collapse_started.emit()
	check_beacon_unlock()
	golden_phase_started.emit()


func check_beacon_unlock() -> void:
	if golden_phase and (not lap_two or route_tiles.is_empty() or golden_gihs_picked_up * 5 >= golden_required * 2):
		open_beacon()


func spawn_pylons(state := {}) -> void:
	if not is_instance_valid(pylons):
		pylons = PYLON_FIELD.new()
		add_child(pylons)
		if state.is_empty():
			pylons.generate($Chunks)
	if not state.is_empty():
		pylons.restore(state)
		if pylons.complete:
			tint_pylon_beacon()


func tint_pylon_beacon() -> void:
	if not is_instance_valid(pylons) or not pylons.complete:
		return
	if not beacon_marts.is_empty():
		beacon_marts[0].sprite.modulate = PYLON_FIELD.PINK
	elif is_instance_valid(real_beacon_mesh):
		var surface := real_beacon_mesh.material_override as StandardMaterial3D
		surface.albedo_color = Color(PYLON_FIELD.PINK, surface.albedo_color.a)


func open_beacon() -> void:
	if beacon_open or encore_remaining > 0:
		return
	beacon_open = true
	if lap_two:
		# Keep warnings already in progress at their full duration.
		for i in range(collapse_index, collapse_queue.size()):
			var entry := collapse_queue[i]
			if not entry.get("passage", false):
				entry.at = collapse_clock + (entry.at - collapse_clock) * 0.5
		for entry: Dictionary in held_collapses.values():
			if not entry.get("passage", false):
				entry.at = collapse_clock + (entry.at - collapse_clock) * 0.5
		sort_collapse_queue()

	beacon_opening.emit()
	if not beacon_marts.is_empty():
		tint_pylon_beacon()
		beacon_opened.emit(beacon_marts[0].global_position)
		return
	beacon_bases = PackedVector3Array([$Spawn.position])
	if beacon_mirage:
		add_mirage_locations()
	real_beacon = randi_range(0, beacon_bases.size() - 1)
	for i in beacon_bases.size():
		var beacon := make_beacon(0.25 if i == real_beacon else 0.275)
		beacon.position = beacon_bases[i]
		add_child(beacon)
		if i != real_beacon:
			mirage_visuals.append(beacon)
		else:
			real_beacon_mesh = beacon
	tint_pylon_beacon()
	beacon_opened.emit(to_global(beacon_bases[real_beacon]))


func beacon_mart_edges() -> Dictionary:
	if beacon_edge_tile_count == route_tiles.size():
		return beacon_edge_cache
	beacon_edge_tile_count = route_tiles.size()
	beacon_edge_cache.clear()
	var sectors := {}
	var home: Vector3 = $Spawn.global_position
	for tile in route_tiles:
		var bounds := AABB()
		var populated := false
		for body in tile.get_children():
			if not body is StaticBody3D:
				continue
			var mesh := body.get_child(1) as MeshInstance3D
			var surface := mesh.global_transform * mesh.get_aabb()
			bounds = bounds.merge(surface) if populated else surface
			populated = true
		if not populated:
			continue
		var offset := bounds.get_center() - home
		var sector := floori((atan2(offset.z, offset.x) + PI) / TAU * 12.0) % 12
		var distance := Vector2(offset.x, offset.z).length_squared()
		if not sectors.has(sector) or distance > sectors[sector].distance:
			sectors[sector] = {"tile": tile, "bounds": bounds, "distance": distance}
	for entry: Dictionary in sectors.values():
		beacon_edge_cache[entry.tile] = entry.bounds
	return beacon_edge_cache


func update_live_beacon_mirage(enabled: bool) -> void:
	if beacon_mirage == enabled:
		return
	beacon_mirage = enabled
	if not beacon_open or not beacon_marts.is_empty():
		return
	beacon_bases = PackedVector3Array([beacon_bases[real_beacon]])
	real_beacon = 0
	for visual in mirage_visuals:
		visual.hide()
		visual.queue_free()
	mirage_visuals.clear()
	if enabled:
		add_mirage_locations()
		for i in range(1, beacon_bases.size()):
			var beacon := make_beacon(0.275)
			beacon.position = beacon_bases[i]
			add_child(beacon)
			mirage_visuals.append(beacon)


func add_mirage_locations() -> void:
	var tiles := route_tiles.duplicate()
	tiles.shuffle()
	for tile in tiles:
		for body in tile.get_children():
			if not body is StaticBody3D:
				continue
			var surface := body.get_child(1) as MeshInstance3D
			var bounds := surface.get_aabb()
			if not surface.mesh is BoxMesh or bounds.size.y > TILE_FOOT.y * 1.01 or minf(bounds.size.x, bounds.size.z) < BEACON_RADIUS:
				continue
			var base := to_local(surface.to_global(Vector3(bounds.get_center().x, bounds.end.y, bounds.get_center().z)))
			var overlaps := false
			for existing in beacon_bases:
				if Vector2(base.x - existing.x, base.z - existing.z).length_squared() < (BEACON_RADIUS * 2.0) ** 2:
					overlaps = true
					break
			if overlaps:
				continue
			beacon_bases.append(base)
			if beacon_bases.size() == 6:
				return
			break


static func make_beacon(opacity: float) -> MeshInstance3D:
	var beacon := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = BEACON_RADIUS
	mesh.bottom_radius = BEACON_RADIUS
	mesh.height = BEACON_HEIGHT
	beacon.mesh = mesh
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.albedo_color = Color(1.0, 0.84, 0.16, opacity)
	beacon.material_override = surface
	return beacon


func fanny_pack_bonus(gift_count: int) -> float:
	var value_multiplier := 1.0
	if corrosion:
		var decay := clampf((collapse_clock - golden_phase_start) / CORROSION_VALUE_DURATION, 0.0, 1.0)
		value_multiplier = lerpf(4.0, 1.0, decay)
	# Each pickup already granted its base value. Credit the rest on completion.
	return gift_count * (3.0 * value_multiplier - 1.0)


func mark_fanny_pack_tiles() -> void:
	var counts: Dictionary[Node3D, int] = {}
	for gem in pickups:
		var tile := gem.get_parent() as Node3D
		counts[tile] = counts.get(tile, 0) + 1
	var tiles := counts.keys()
	tiles.shuffle()
	for tile: Node3D in tiles.slice(0, roundi(route_tiles.size() * 0.2)):
		var count: int = counts[tile]
		fanny_pack_tiles[tile] = Vector2i(count, count)
		tint_fanny_pack_tile(tile, golden_gih_color())


func tint_fanny_pack_tile(tile: Node3D, color: Color) -> void:
	for body in tile.get_children():
		if body is StaticBody3D:
			var surface := body.get_child(1) as MeshInstance3D
			surface.set_instance_shader_parameter("fanny_pack_tint", color)


func beacon_contains(world_position: Vector3) -> bool:
	if beacon_open and not beacon_marts.is_empty():
		return beacon_marts[0].overlaps(world_position)
	return beacon_crossed(world_position, world_position)


func beacon_crossed(world_from: Vector3, world_to: Vector3) -> bool:
	if beacon_open and not beacon_marts.is_empty():
		return beacon_marts[0].crossed(world_from, world_to, 0.0)
	return beacon_open and intersects_beacon(to_local(world_from), to_local(world_to))


func mirage_touched(probes: PackedVector3Array) -> int:
	if not beacon_open or not beacon_mirage:
		return -1
	if not beacon_marts.is_empty():
		for i in range(1, beacon_marts.size()):
			for probe in probes:
				if not beacon_marts[0].overlaps(probe) and beacon_marts[i].overlaps(probe):
					return i
		return -1
	for i in beacon_bases.size():
		if i == real_beacon:
			continue
		for probe in probes:
			var point := to_local(probe)
			if segment_in_beacon(beacon_bases[i], point, point):
				return i
	return -1


func intersects_beacon(from: Vector3, to: Vector3, padding := 0.0) -> bool:
	if not beacon_marts.is_empty():
		var center: Vector3 = beacon_marts[0].global_position
		var closest := Geometry3D.get_closest_point_to_segment(center, to_global(from), to_global(to))
		return center.distance_squared_to(closest) <= (beacon_marts[0].radius + padding) ** 2
	var base: Vector3 = $Spawn.position if beacon_bases.is_empty() else beacon_bases[real_beacon]
	return segment_in_beacon(base, from, to, padding)


func segment_in_beacon(base: Vector3, from: Vector3, to: Vector3, padding := 0.0) -> bool:
	var origin := from - base
	var motion := to - from
	var start := 0.0
	var end := 1.0
	# Clip the path to the cylinder's vertical bounds before testing the circular footprint.
	if is_zero_approx(motion.y):
		if origin.y < -padding or origin.y > BEACON_HEIGHT + padding:
			return false
	else:
		var bottom := (-padding - origin.y) / motion.y
		var top := (BEACON_HEIGHT + padding - origin.y) / motion.y
		start = maxf(0.0, minf(bottom, top))
		end = minf(1.0, maxf(bottom, top))
		if start > end:
			return false
	var flat_origin := Vector2(origin.x, origin.z)
	var flat_motion := Vector2(motion.x, motion.z)
	var closest := start
	if not flat_motion.is_zero_approx():
		closest = clampf(-flat_origin.dot(flat_motion) / flat_motion.length_squared(), start, end)
	return (flat_origin + flat_motion * closest).length_squared() <= (BEACON_RADIUS + padding) ** 2



func highest_tile_y() -> float:
	var highest: float = $Spawn.global_position.y
	for tile in $Chunks.get_children():
		if tile.has_meta(&"collapsed"):
			continue
		for part in tile.get_children():
			if part is StaticBody3D:
				var surface := part.get_child(1) as MeshInstance3D
				highest = maxf(highest, (surface.global_transform * surface.get_aabb()).end.y)
	tallest_tile_y = maxf(tallest_tile_y, highest)
	return tallest_tile_y


func is_below_void(world_position: Vector3) -> bool:
	return to_local(world_position).y <= lowest_map_y - VOID_DEPTH


func apply_bell_visuals(wave: float, overtuned: float) -> void:
	var whitening := 1.0 - (1.0 - wave * 0.9) * (1.0 - overtuned)
	tile_material.set_shader_parameter("whitening", whitening)
	gih_material.albedo_color = Color("#211127").lerp(Color.WHITE, whitening)
	var gold := golden_gih_color()
	golden_gih_material.albedo_color = gold.lerp(Color.WHITE, whitening)


func update_closest_gih(origin: Vector3) -> void:
	var nearest := INF
	closest_gih = null
	for gem in pickups:
		if not gem.visible:
			continue
		var distance := origin.distance_squared_to(gem.global_position)
		if distance < nearest:
			closest_gih = gem
			nearest = distance
	highlight.visible = closest_gih != null


func _process(delta: float) -> void:
	if not golden_phase:
		highlight_refresh -= delta
		if highlight_refresh <= 0.0:
			highlight_refresh = 0.1
			var eye := get_viewport().get_camera_3d()
			if eye:
				update_closest_gih(eye.global_position)
		if closest_gih:
			highlight.global_transform = closest_gih.global_transform.scaled_local(Vector3.ONE * GIH_SIZE)
	if not focus_gih_glow:
		return
	glow_refresh -= delta
	if glow_refresh > 0.0:
		return
	glow_refresh = 0.07
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var view := camera.get_camera_transform()
	var forward := -view.basis.z
	const FOCUS_COS_SQUARED := 0.9567727288 # Cosine squared of 12 degrees.
	for gem in pickups:
		if not gem.visible:
			continue
		var offset := gem.global_position - view.origin
		var depth := offset.dot(forward)
		var focused := depth > 0.0 and depth * depth >= FOCUS_COS_SQUARED * offset.length_squared()
		var glow := gem.get_child(0).get_child(0) as MeshInstance3D
		if glow.visible != focused:
			glow.visible = focused

func safe_gih_location() -> Vector3:
	var order := pickups.duplicate()
	order.shuffle()
	for gem in order:
		var nearby := {}
		query_pickup_cells(AABB(gem.global_position,Vector3.ZERO).grow(1.5),nearby)
		var clear := true
		for other in nearby:
			if trihs.has(other) and gem.global_position.distance_squared_to(other.global_position) < 2.25:
				clear = false
				break
		if clear: return gem.global_position
	var point: Vector3 = order[0].global_position
	for mine in trihs.keys():
		if mine.global_position.distance_squared_to(point) < 2.25: remove_trih(mine)
	return point

func scatter_pickups() -> void:
	for gem in pickups:
		var offset := Vector3(randi_range(-100, 100), 0, randi_range(-100, 100)) * 0.005
		gem.set_meta(&"unscattered_position", gem.position)
		gem.global_position += offset
		gem.set_meta(&"rest_position", gem.position)


func set_live_scattered(enabled: bool) -> void:
	if enabled == scattered:
		return
	scattered = enabled
	for gem in pickups:
		var rest: Vector3 = gem.get_meta(&"rest_position")
		var key := pickup_cell(gem.get_parent().to_global(rest))
		if pickup_cells.has(key):
			pickup_cells[key].erase(gem)
		drifting_pickups.erase(gem)
		if enabled:
			gem.set_meta(&"unscattered_position", rest)
			rest += Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))
		else:
			rest = gem.get_meta(&"unscattered_position", rest)
		gem.position = rest
		gem.set_meta(&"rest_position", rest)
		key = pickup_cell(gem.global_position)
		if not pickup_cells.has(key):
			pickup_cells[key] = []
		pickup_cells[key].append(gem)


func update_live_trihs(multiplier: int, size_multiplier: float) -> void:
	if Rules.casual:
		return
	var difference := multiplier - trih_multiplier
	trih_multiplier = multiplier
	trih_scale = size_multiplier
	if difference > 0:
		var candidates := pickups.filter(func(gem): return gem.visible)
		candidates.shuffle()
		for source in candidates.slice(0, roundi((required_gihs + trihs.size()) * 0.05) * difference):
			var gem: Node3D = source.duplicate()
			gem.remove_meta(&"hunger_home")
			gem.remove_meta(&"hunger_active")
			register_hunger_item(gem)
			source.get_parent().add_child(gem)
			gem.position = source.get_meta(&"rest_position") + Vector3.RIGHT * 0.45
			gem.set_meta(&"rest_position", gem.position)
			var visual := gem.get_child(0) as MeshInstance3D
			visual.mesh = trih_mesh
			visual.material_override = trih_material
			visual.get_child(0).material_override = trih_glow
			visual.get_child(0).show()
			trihs[gem] = true
			var cell := pickup_cell(gem.global_position)
			if not pickup_cells.has(cell):
				pickup_cells[cell] = []
			pickup_cells[cell].append(gem)
	elif difference < 0:
		var count := roundi(trihs.size() * float(-difference) / (multiplier - difference))
		var mines := trihs.keys()
		mines.reverse()
		for gem in mines.slice(0, count):
			remove_trih(gem)
	for gem in trihs:
		gem.scale = Vector3.ONE * trih_scale


func update_live_collapse_curses(fragile: bool, lap: bool) -> void:
	if fragile == fragile_gihs and lap == lap_two:
		return
	var old_multiplier := 0.5 if fragile_gihs else (2.0 if lap_two and not beacon_open else 1.0)
	fragile_gihs = fragile
	lap_two = lap
	if not golden_phase:
		return
	var new_multiplier := 0.5 if fragile else (2.0 if lap and not beacon_open else 1.0)
	for i in range(collapse_index, collapse_queue.size()):
		var entry := collapse_queue[i]
		if not entry.get("passage", false):
			entry.at = collapse_clock + (entry.at - collapse_clock) * new_multiplier / old_multiplier
			entry.seconds = 5.0 if fragile else BREAK_SECONDS
	sort_collapse_queue()
	check_beacon_unlock()


static func normal_collapse_duration(level: int) -> float:
	if level >= COLLAPSE_CAP_LEVEL:
		return COLLAPSE_CAP + (level - COLLAPSE_CAP_LEVEL) * COLLAPSE_POST_CAP_PER_LEVEL
	if level <= 5:
		return COLLAPSE_BASE + 5.0 * clampf((level - 1.0) / 4.0, 0.0, 1.0)
	var milestone := floori(level / 5.0)
	var start := COLLAPSE_BASE + 2.5 * milestone * (milestone + 1)
	var next_increase := (milestone + 1) * 5.0
	return start + next_increase * (level % 5) / 5.0


static func adjusted_collapse_duration(level: int) -> float:
	var reduction := maxf(level / 50.0, 0.0)
	var end_second := 1.0 - reduction
	var average_second := (1.0 + end_second) * 0.5
	if end_second < COLLAPSE_MIN_SECOND_DURATION:
		# Integrate the linear ramp until the floor, then the flat remainder.
		var ramp_fraction := (1.0 - COLLAPSE_MIN_SECOND_DURATION) / reduction
		average_second = COLLAPSE_MIN_SECOND_DURATION + ramp_fraction * (1.0 - COLLAPSE_MIN_SECOND_DURATION) * 0.5
	return normal_collapse_duration(level) * average_second


func schedule_collapse(level: int) -> void:
	var ordered := route_tiles.duplicate()
	ordered.sort_custom(func(a: Node3D, b: Node3D): return edge_distance(a) > edge_distance(b))
	if corrosion:
		ordered.reverse()
	var tile_seconds := 5.0 if fragile_gihs else BREAK_SECONDS
	var duration_multiplier := 0.5 if fragile_gihs else (2.0 if lap_two and not beacon_open else 1.0)
	if corrosion:
		duration_multiplier /= CORROSION_SPEED
	var warning_window := maxf(0.0, adjusted_collapse_duration(level) * duration_multiplier - tile_seconds)
	var intervals := maxi(1, ordered.size() - 1)
	for i in ordered.size():
		var warning_start := warning_window * i / intervals
		var tile_delay := CORROSION_TILE_DELAY if corrosion and fanny_pack_tiles.has(ordered[i]) else 0.0
		collapse_queue.append({"tile": ordered[i], "at": collapse_clock + warning_start,
			"seconds": tile_seconds, "extra_seconds": tile_delay})
	sort_collapse_queue()


func can_hold_for_instrument(tile: Node3D) -> bool:
	return is_instance_valid(tile) and not tile.has_meta(&"collapse_started") and not tile.has_meta(&"collapsed")


func hold_for_instrument(tile: Node3D) -> void:
	instrument_holds[tile] = instrument_holds.get(tile, 0) + 1
	deadlines_current = false


func release_instrument_hold(tile: Node3D) -> void:
	if not instrument_holds.has(tile):
		return
	var remaining: int = instrument_holds[tile] - 1
	if remaining > 0:
		instrument_holds[tile] = remaining
		return
	instrument_holds.erase(tile)
	if held_collapses.has(tile):
		var entry: Dictionary = held_collapses[tile]
		held_collapses.erase(tile)
		entry.at = maxf(entry.at, collapse_clock)
		collapse_queue.append(entry)
		sort_collapse_queue()
	deadlines_current = false


func start_collapse_warning(entry: Dictionary) -> void:
	entry.tile.set_meta(&"collapse_started", true)
	collapsing.append(entry)


func predicted_collapse_times() -> Dictionary:
	if deadlines_current:
		return collapse_deadlines
	deadlines_current = true
	collapse_deadlines.clear()
	var regular_end := collapse_clock
	for entry in collapsing:
		var deadline: float = entry.at + entry.seconds
		collapse_deadlines[entry.tile] = deadline + entry.get("extra_seconds", 0.0)
		if not entry.get("passage", false):
			regular_end = maxf(regular_end, deadline)
	for entry: Dictionary in held_collapses.values():
		collapse_deadlines[entry.tile] = collapse_clock + entry.seconds + entry.get("extra_seconds", 0.0)
	for i in range(collapse_index, collapse_queue.size()):
		var entry := collapse_queue[i]
		var start: float = maxf(entry.at, collapse_clock)
		if not entry.get("passage", false):
			# Lap 2 can shrink future waiting times as soon as its beacon opens.
			if lap_two and not beacon_open:
				start = lerpf(collapse_clock, start, 0.5)
			start = minf(start, regular_end)
			if not instrument_holds.has(entry.tile):
				regular_end = maxf(regular_end, start + entry.seconds)
		collapse_deadlines[entry.tile] = start + entry.seconds + entry.get("extra_seconds", 0.0)
	return collapse_deadlines


func tile_survives(tile, seconds: float) -> bool:
	return is_instance_valid(tile) and not tile.has_meta(&"collapsed") \
		and predicted_collapse_times().get(tile, INF) > collapse_clock + seconds


func closest_tile_center(point: Vector3) -> Vector3:
	var center: Vector3 = $Spawn.global_position
	var nearest := INF
	for tile in $Chunks.get_children():
		if not tile.visible or tile.has_meta(&"collapsed"):
			continue
		var bounds := AABB()
		var has_bounds := false
		for body in tile.get_children():
			if not body is StaticBody3D:
				continue
			var mesh := body.get_child(1) as MeshInstance3D
			var surface: AABB = mesh.global_transform * mesh.get_aabb()
			bounds = bounds.merge(surface) if has_bounds else surface
			has_bounds = true
		if has_bounds:
			var distance := point.distance_squared_to(point.clamp(bounds.position, bounds.end))
			if distance < nearest:
				nearest = distance
				center = bounds.get_center()
	return center


func edge_distance(tile: Node3D) -> float:
	return Vector2(tile.position.x, tile.position.z).length_squared()


func sort_collapse_queue() -> void:
	deadlines_current = false
	# Started entries stay out of the active queue when Passage adds new islands.
	collapse_queue = collapse_queue.slice(collapse_index)
	collapse_index = 0
	collapse_queue.sort_custom(func(a: Dictionary, b: Dictionary): return a.at < b.at)


func advance_collapse(delta: float) -> void:
	collapse_clock += delta
	deadlines_current = false
	while collapse_index < collapse_queue.size() and collapse_queue[collapse_index].at <= collapse_clock:
		var entry := collapse_queue[collapse_index]
		collapse_index += 1
		if instrument_holds.has(entry.tile) and not entry.get("vandalism", false):
			held_collapses[entry.tile] = entry
		else:
			start_collapse_warning(entry)
	for i in range(collapsing.size() - 1, -1, -1):
		var entry := collapsing[i]
		var tile: Node3D = entry.tile
		var elapsed: float = collapse_clock - entry.at
		var seconds: float = entry.seconds + entry.get("extra_seconds", 0.0)
		if elapsed + 0.000001 >= seconds:
			collapse_tile(tile)
			collapsing.remove_at(i)
			continue
		show_collapse_warning(tile, elapsed, seconds)
	if lap_two and not beacon_open and route_tiles.is_empty():
		check_beacon_unlock()
	if not collapsing.any(func(entry):
		return not entry.get("passage", false) and collapse_clock < entry.at + entry.seconds):
		for i in range(collapse_index, collapse_queue.size()):
			var entry := collapse_queue[i]
			# Passage islands have a separate lifetime.
			if entry.get("passage", false) or instrument_holds.has(entry.tile):
				continue
			collapse_queue.remove_at(i)
			entry.at = collapse_clock
			start_collapse_warning(entry)
			show_collapse_warning(entry.tile, 0.0, entry.seconds + entry.get("extra_seconds", 0.0))
			break


func show_collapse_warning(tile: Node3D, elapsed: float, seconds: float) -> void:
	for child in tile.get_children():
		if child is StaticBody3D:
			var visual := child.get_child(1) as MeshInstance3D
			visual.set_instance_shader_parameter("breaking_age", elapsed)
			visual.set_instance_shader_parameter("breaking_duration", seconds)


func collapse_tile(tile: Node3D) -> void:
	tile_removed.emit()
	tile.set_meta(&"collapsed", true)
	if is_instance_valid(hollow):
		hollow.index_tile(tile, true)
	route_tiles.erase(tile)
	passage_tiles.erase(tile)
	fanny_pack_tiles.erase(tile)
	var fade := StandardMaterial3D.new()
	fade.albedo_color = Color("#FAFDFE")
	fade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var bounds := AABB()
	var has_surface := false
	for child in tile.get_children():
		if child is StaticBody3D:
			child.collision_layer = 0
			child.collision_mask = 0
			var visual := child.get_child(1) as MeshInstance3D
			var local_bounds: AABB = child.transform * visual.transform * visual.get_aabb()
			bounds = bounds.merge(local_bounds) if has_surface else local_bounds
			has_surface = true
			visual.material_override = fade
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif child is CHANCE_ALTAR:
			child.consume()
			altars.erase(child)
			child.get_child(0).collision_layer = 0
		elif child.has_meta(&"rest_position"):
			var rest: Vector3 = child.get_meta(&"rest_position")
			var cell := pickup_cell(tile.to_global(rest))
			if pickup_cells.has(cell):
				pickup_cells[cell].erase(child)
			drifting_pickups.erase(child)
			trihs.erase(child)
			pickups.erase(child)
			if closest_gih == child:
				closest_gih = null
				highlight.hide()
			child.hide()

	var original := tile.transform
	var pivot := bounds.get_center()
	var tween := tile.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(progress: float):
		var growth := lerpf(1.0, COLLAPSE_END_SCALE, progress)
		var expanded := original.scaled_local(Vector3.ONE * growth)
		expanded.origin += original.basis * (pivot * (1.0 - growth))
		tile.transform = expanded
		fade.albedo_color.a = 1.0 - progress
	, 0.0, 1.0, COLLAPSE_FADE_SECONDS)
	tween.tween_callback(tile.queue_free)


func generate_passage(altar_position: Vector3, oversized := false) -> int:
	var width := PASSAGE_WIDTH * (3.0 if oversized else 1.0)
	var wanted := maxi(1, roundi(route_tiles.size() / 3.0))
	var surfaces: Array[AABB] = []
	var edges := [[], [], [], []]
	var directions := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	for tile in $Chunks.get_children():
		if not tile.visible or tile.has_meta(&"collapsed"):
			continue
		for body in tile.get_children():
			if not body is StaticBody3D:
				continue
			var mesh := body.get_child(1) as MeshInstance3D
			var bounds: AABB = mesh.global_transform * mesh.get_aabb()
			surfaces.append(bounds)
			if not route_tiles.has(tile) or minf(bounds.size.x, bounds.size.z) < 1.0:
				continue
			for i in 4:
				edges[i].append(bounds)
	for i in 4:
		var direction: Vector3 = directions[i]
		edges[i].sort_custom(func(a: AABB, b: AABB): return a.get_center().dot(direction) > b.get_center().dot(direction))
	var built := 0
	var group := 0
	var clusters: Array[Dictionary] = []
	var cursor := [0, 0, 0, 0]
	while built < wanted:
		var added := false
		for i in 4:
			var side := (i + group) % 4
			var outward: Vector3 = directions[side]
			var tangent := outward.cross(Vector3.UP)
			while cursor[side] < edges[side].size():
				var edge: AABB = edges[side][cursor[side]]
				cursor[side] += 1
				var reach := absf(edge.size.dot(outward)) * 0.5
				var anchor := edge.get_center() + outward * (reach + PASSAGE_GAP + width * 0.5)
				anchor.y = edge.end.y
				if not passage_clear(anchor, surfaces, width):
					continue
				var count := mini(wanted - built, randi_range(1, 4))
				var cluster: Array[Node3D] = []
				for j in count:
					var position := anchor + tangent * (float(j) * width)
					if not passage_clear(position, surfaces, width):
						break
					cluster.append(add_passage_tile(position, width))
					built += 1
				var center := anchor + tangent * ((cluster.size() - 1) * width * 0.5)
				clusters.append({"tiles": cluster, "distance": center.distance_squared_to(altar_position)})
				added = true
				break
			if built >= wanted:
				break
		if not added:
			break
		group += 1
	if oversized:
		for tile in passage_tiles:
			collapse_queue.append({"tile": tile, "at": collapse_clock + 30.0, "seconds": BREAK_SECONDS, "passage": true, "vandalism": true})
		sort_collapse_queue()
	else:
		schedule_passage_clusters(clusters)
	return built


func schedule_passage_clusters(clusters: Array[Dictionary]) -> void:
	clusters.sort_custom(func(a: Dictionary, b: Dictionary): return a.distance < b.distance)
	for rank in clusters.size():
		var tiles: Array = clusters[rank].tiles
		var cluster_start := collapse_clock + 10.0 + 2.0 * (rank + 1)
		for i in tiles.size():
			collapse_queue.append({"tile": tiles[i], "at": cluster_start + i * BREAK_SECONDS,
				"seconds": BREAK_SECONDS, "passage": true})
	sort_collapse_queue()


func passage_clear(point: Vector3, surfaces: Array[AABB], width: float) -> bool:
	var half := width * 0.5 - 0.01
	var space := AABB(point + Vector3(-half, -0.46, -half), Vector3(half * 2.0, 2.5, half * 2.0))
	for bounds in surfaces:
		if space.intersects(bounds.grow(0.05)):
			return false
	for bounds in passage_bounds:
		if space.intersects(bounds):
			return false
	return true


func add_passage_tile(world_point: Vector3, width: float) -> Node3D:
	var tile := tile_at("Passage", to_local(world_point) / TILE_FOOT, Vector3.RIGHT)
	slab(tile, 0, 0, WALK_Y, width / TILE_FOOT.x, width / TILE_FOOT.z)
	if is_instance_valid(hollow):
		hollow.index_tile(tile)
	passage_tiles.append(tile)
	passage_bounds.append(AABB(world_point + Vector3(-width * 0.5, -0.46, -width * 0.5), Vector3(width, 2.5, width)))
	tint_fanny_pack_tile(tile, PASSAGE.PILLAR_COLOR)
	for offset in [Vector3.ZERO, Vector3(-0.85, 0, -0.85), Vector3(-0.85, 0, 0.85), Vector3(0.85, 0, -0.85), Vector3(0.85, 0, 0.85)]:
		var gem := gih(tile, offset * (width / PASSAGE_WIDTH) / TILE_FOOT)
		pickups.pop_back()
		gem.set_meta(&"passage_gold", true)
		var visual := gem.get_child(0) as MeshInstance3D
		visual.mesh = golden_gih_mesh
		visual.material_override = golden_gih_material
		var glow := visual.get_child(0) as MeshInstance3D
		glow.material_override = golden_glow
		glow.show()
		var cell := pickup_cell(gem.global_position)
		if not pickup_cells.has(cell):
			pickup_cells[cell] = []
		pickup_cells[cell].append(gem)
	return tile


func prepare_hollow() -> void:
	if not is_instance_valid(hollow):
		hollow = HOLLOW.new()
		add_child(hollow)
		hollow.setup(self)


func hollow_blast(center: Vector3, radius: float) -> void:
	prepare_hollow()
	hollow.blast(center, radius)


func advance_hollow(delta: float, flesh_material: ShaderMaterial) -> void:
	if is_instance_valid(hollow):
		hollow.advance(delta, flesh_material)
