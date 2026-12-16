extends Node3D

const PROGRESSION := preload("res://progression_events.gd")

const GRID := preload("res://chunk_grid.gd")
const APPLY := preload("res://flesh/Flesh_Effect_Apply.ogg")
const HEAVY := preload("res://flesh/Heavy_fleshed.ogg")
const END := preload("res://flesh/Flesh_Effect_End.ogg")
const ICE := [preload("res://flesh/Flesh_-_ice1.ogg"), preload("res://flesh/Flesh_-_ice2.ogg"), preload("res://flesh/Flesh_-_ice3.ogg")]
var tiles := {}
var pending := {}
var immune_until := {}
var severity := 0
var remaining := 0.0
var immunity := 0.0
var clock := 0.0
var spread_at := 0.0
var shape := SphereShape3D.new()
var query := PhysicsShapeQueryParameters3D.new()
var infected_material := ShaderMaterial.new()
var redwashed_pads := {}
var tile_spread_multiplier := 1.0
var airborne_flesh := false
var mass_infection := false

func _ready() -> void:
	query.shape = shape
	query.collision_mask = 1
	infected_material.shader = preload("res://tile_surface.gdshader")
	infected_material.set_shader_parameter("fleshed", true)
	infected_material.set_shader_parameter("flesh_texture", preload("res://flesh/red.png"))

func nearby(point: Vector3, radius: float, measure_distance := false) -> Dictionary:
	shape.radius = radius
	query.transform.origin = point
	var result := {}
	for hit in get_world_3d().direct_space_state.intersect_shape(query, 256):
		var tile = hit.collider.get_parent()
		if tile.get_parent() == get_parent().get_node("Chunks"):
			if measure_distance:
				var distance := surface_distance_squared(hit.collider, point)
				result[tile] = minf(result.get(tile, INF), distance)
			else:
				result[tile] = true
	return result

func surface_distance_squared(body: StaticBody3D, point: Vector3) -> float:
	var local := body.to_local(point)
	var shape_resource = body.get_child(0).shape
	if shape_resource is BoxShape3D:
		var half_size: Vector3 = shape_resource.size * 0.5
		return local.distance_squared_to(local.clamp(-half_size, half_size))
	# The spawn platform uses a concave mesh with vertices baked to world scale.
	var mesh: Mesh = body.get_child(1).mesh
	if not mesh.has_meta("infection_faces"):
		mesh.set_meta("infection_faces", mesh.get_faces())
	var faces: PackedVector3Array = shape_resource.get_faces() if shape_resource is ConcavePolygonShape3D else mesh.get_meta("infection_faces")
	var center := mesh.get_aabb().get_center()
	var best := INF
	var inside: bool = shape_resource is ConvexPolygonShape3D
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		var normal := (b - a).cross(c - a).normalized()
		var height := normal.dot(local - a)
		if height * normal.dot(center - a) < 0.0:
			inside = false
		var proj := local - normal * height
		if (b-a).cross(proj-a).dot(normal) >= 0 and (c-b).cross(proj-b).dot(normal) >= 0 and (a-c).cross(proj-c).dot(normal) >= 0:
			best = minf(best, height * height)
		else:
			for edge in [[a,b], [b,c], [c,a]]:
				best = minf(best, local.distance_squared_to(Geometry3D.get_closest_point_to_segment(local, edge[0], edge[1])))
	return 0.0 if inside else best

func paint(tile: Node3D, infected: bool) -> void:
	if not is_instance_valid(tile) or tile.has_meta(&"collapsed"):
		return
	if tile is MeshInstance3D:
		var traversal := tile.get_parent()
		var kind: StringName = traversal.entries[tile]
		var clean: StandardMaterial3D = traversal.materials[kind]
		if infected and not redwashed_pads.has(kind):
			var redwashed := clean.duplicate() as StandardMaterial3D
			redwashed.albedo_color = clean.albedo_color.lerp(Color.RED, 0.9)
			redwashed.emission = clean.emission.lerp(Color.RED, 0.9)
			redwashed_pads[kind] = redwashed
		tile.material_override = redwashed_pads[kind] if infected else clean
		return
	for body in tile.get_children():
		if body is StaticBody3D:
			var visual := body.get_child(1) as MeshInstance3D
			var clean_material: Material = null if visual.has_meta(&"spawn_artwork") else get_parent().tile_material
			visual.material_override = infected_material if infected else clean_material

func sound(clip: AudioStream, point: Variant = null) -> void:
	var player = AudioStreamPlayer.new() if point == null else AudioStreamPlayer3D.new()
	player.stream = clip
	add_child(player)
	if point != null:
		player.global_position = point
		player.volume_db = -10
	player.finished.connect(player.queue_free)
	player.play()

func cleanse(point: Vector3, radius: float) -> void:
	var targets := nearby(point, radius)
	for surface in tiles:
		if is_instance_valid(surface) and surface is MeshInstance3D and surface.global_position.distance_squared_to(point) <= radius * radius:
			targets[surface] = true
	for tile in targets:
		if tiles.has(tile) or pending.has(tile):
			immune_until[tile] = clock + 2.0
			pending.erase(tile)
		if tiles.erase(tile):
			paint(tile, false)

func cleanse_all_tiles() -> void:
	for tile in tiles:
		if is_instance_valid(tile) and not tile.has_meta(&"collapsed"):
			paint(tile, false)
			immune_until[tile] = clock + 2.0
	tiles.clear()
	pending.clear()


func clear_player() -> bool:
	if severity == 0:
		return false
	severity = 0
	remaining = 0.0
	immunity = 2.0
	sound(END)
	return true

func advance(delta: float, level: int, enemies: Array, probes: PackedVector3Array, traversal: Node3D = null, local_immunity := false, ignore_tiles := false) -> void:
	clock += delta
	var duration := 1.5 if level >= PROGRESSION.unlock(PROGRESSION.STRONGER_FLESH) else 1.0
	if severity > 0:
		remaining -= delta
		if remaining <= 0:
			clear_player()
	else:
		immunity = maxf(0, immunity - delta)
	var contact := 0
	for enemy in enemies:
		for point in probes:
			if enemy.global_position.distance_squared_to(point) <= enemy.RADIUS ** 2:
				contact = 2
	if clock >= spread_at:
		spread_at = clock + 0.1
		for tile in tiles.keys():
			if not is_instance_valid(tile) or tiles[tile].until <= clock:
				tiles.erase(tile)
				if is_instance_valid(tile):
					paint(tile, false)
			elif mass_infection and tiles[tile].rank == 1 and clock >= float(tiles[tile].infected_at) + 2.0:
				tiles[tile].rank = 2
				sound(HEAVY, tile.global_position)
		var exposed := {}
		var heavy := {}
		for enemy in enemies:
			if airborne_flesh:
				infect_airborne_contacts(enemy.global_position, enemy.RADIUS, traversal, duration)
			var distances := nearby(enemy.global_position, tile_spread_radius(level), true)
			for tile in distances:
				exposed[tile] = minf(exposed.get(tile, INF), distances[tile])
				if level >= PROGRESSION.unlock(PROGRESSION.HEAVY_FLESH) and distances[tile] <= enemy.RADIUS ** 2:
					heavy[tile] = true
		for tile in pending.keys():
			if not exposed.has(tile):
				pending.erase(tile)
		for tile in immune_until.keys():
			if clock >= immune_until[tile]:
				immune_until.erase(tile)
		for tile in exposed:
			if tiles.has(tile):
				if heavy.has(tile):
					infect_tile(tile, 2, duration)
			elif not immune_until.has(tile) and not pending.has(tile):
				pending[tile] = clock + randf_range(2.0, 3.0)
		var ordered := pending.keys()
		ordered.sort_custom(func(a, b): return exposed[a] < exposed[b])
		for tile in ordered:
			if clock < pending[tile]:
				break
			infect_tile(tile, 2 if heavy.has(tile) else 1, duration)
	if immunity > 0:
		return
	if ignore_tiles:
		infect_player(contact, duration)
		return
	var touched := {}
	for point in probes:
		touched.merge(nearby(point, 0.065))
	for tile in touched:
		if tiles.has(tile):
			contact = maxi(contact, tiles[tile].rank)
	if airborne_flesh and traversal:
		var pads: Dictionary = traversal.touching
		if local_immunity:
			pads = {}
			for point in probes:
				for pad in traversal.pads_touching(point, 0.0):
					pads[pad] = true
		for pad in pads:
			if tiles.has(pad):
				contact = maxi(contact, tiles[pad].rank)
	infect_player(contact, duration)
	if severity > 0:
		for tile in touched:
			if immune_until.get(tile, 0.0) <= clock:
				infect_tile(tile, severity, duration)

func tile_spread_radius(level: int) -> float:
	return GRID.CHUNK_SIZE.x * (3.0 if level >= PROGRESSION.unlock(PROGRESSION.STRONGER_FLESH) else 1.5) * tile_spread_multiplier


func infect_airborne_contacts(point: Vector3, radius: float, traversal: Node3D, duration: float) -> void:
	if traversal:
		for pad in traversal.pads_touching(point, radius):
			if immune_until.get(pad, 0.0) <= clock:
				infect_tile(pad, 1, duration)
	shape.radius = radius
	query.transform.origin = point
	for hit in get_world_3d().direct_space_state.intersect_shape(query, 256):
		if hit.collider.is_in_group(&"springers"):
			hit.collider.apply_flesh()


var debuff_duration_multiplier := 1.0
var debuff_immune := false

func infect_player(rank: int, duration: float) -> bool:
	if debuff_immune or immunity > 0.0 or rank <= severity:
		return false
	if severity == 0:
		remaining = 6.0 * duration * debuff_duration_multiplier
	severity = rank
	sound(HEAVY if rank == 2 else APPLY)
	return true


func infect_tile(tile: Node3D, rank: int, duration: float) -> void:
	if tiles.has(tile) and tiles[tile].rank >= rank:
		return
	pending.erase(tile)
	paint(tile, true)
	tiles[tile] = {"rank": rank, "until": clock + 10 * duration, "infected_at": clock}
	sound(HEAVY if rank == 2 else APPLY, tile.global_position)
	if rank == 1:
		sound(ICE.pick_random(), tile.global_position)
