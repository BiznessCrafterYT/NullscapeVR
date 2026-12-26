extends Node3D

const PROGRESSION := preload("res://progression_events.gd")

const BASE_RADIUS := 12.0
const VANILLA_PLUS_RADIUS := 6.0
var spherical_infection := false
const LIFETIME := 10.0
const ROW_WIDTH := 256
const SAMPLE_STEP := 0.1
const CONTACT_RADIUS := 0.45
const APPLY := preload("res://flesh/Flesh_Effect_Apply.ogg")
const HEAVY := preload("res://flesh/Heavy_fleshed.ogg")
const END := preload("res://flesh/Flesh_Effect_End.ogg")
const ICE := [preload("res://flesh/Flesh_-_ice1.ogg"), preload("res://flesh/Flesh_-_ice2.ogg"), preload("res://flesh/Flesh_-_ice3.ogg")]
var tiles := {}
var immune_until := {}
var severity := 0
var remaining := 0.0
var immunity := 0.0
var clock := 0.0
var spread_at := 0.0
var next_expiry := INF
var shape := SphereShape3D.new()
var query := PhysicsShapeQueryParameters3D.new()
var sphere_image: Image
var sphere_texture: ImageTexture
var dirty := false
var redwashed_pads := {}
const BELL_RADIUS := 16.0
const VANILLA_PLUS_BELL_RADIUS := 8.0
const IMMUNITY := 3.0
var bloodier_meat := 0
var multiplier := 1.0
var lifetime := LIFETIME
var rinses := {}
var airborne_flesh := false
var mass_infection := false

func configure_level(level: int) -> void:
	multiplier = 1.5 if level >= PROGRESSION.unlock(PROGRESSION.STRONGER_FLESH) else 1.0
	lifetime = LIFETIME * multiplier


func infection_radius() -> float:
	return (VANILLA_PLUS_RADIUS if spherical_infection else BASE_RADIUS) * (1 + clampi(bloodier_meat, 0, 2)) * multiplier


func bell_radius() -> float:
	return VANILLA_PLUS_BELL_RADIUS if spherical_infection else BELL_RADIUS


func _ready() -> void:
	query.shape = shape
	query.collision_mask = 1
	get_parent().tile_material.set_shader_parameter("flesh_texture", preload("res://flesh/red.png"))


func nearby(point: Vector3, radius: float) -> Dictionary:
	shape.radius = radius
	query.transform.origin = point
	var result := {}
	var chunks := get_parent().get_node("Chunks")
	var limit := 256
	while true:
		var hits := get_world_3d().direct_space_state.intersect_shape(query, limit)
		for hit in hits:
			var tile: Node = hit.collider.get_parent()
			if tile and tile.get_parent() == chunks and not tile.has_meta(&"collapsed"):
				result[tile] = true
		if hits.size() < limit:
			break
		limit *= 2
	return result


func set_range(tile: Node3D, span: Vector2i) -> void:
	for body in tile.get_children():
		if body is StaticBody3D:
			body.get_child(1).set_instance_shader_parameter(&"flesh_range", span)


func upload() -> void:
	if not dirty:
		return
	dirty = false
	var data := PackedVector4Array()
	for tile in tiles:
		if not is_instance_valid(tile) or tile is MeshInstance3D or tile.has_meta(&"collapsed"):
			continue
		var state: Dictionary = tiles[tile]
		var cuts: Array = rinses.get(tile, [])
		if state.whole_until > clock and cuts.is_empty():
			set_range(tile, Vector2i(0,-1))
			continue
		var start := data.size()
		var patches: Array = state.patches
		# Newest first, so large freshly covered areas exit after one lookup.
		# Negative spheres erase older exposure and any stamps made during immunity.
		var cut := cuts.size() - 1
		for i in range(patches.size()-1,-1,-1):
			while cut >= 0 and cuts[cut].until > patches[i].until:
				data.append(cuts[cut].sphere)
				cut -= 1
			data.append(patches[i].sphere)
		while cut >= 0 and cuts[cut].until > state.whole_until:
			data.append(cuts[cut].sphere)
			cut -= 1
		if state.whole_until > clock:
			data.append(Vector4(0,0,0,1e30))
		set_range(tile, Vector2i(start,data.size()-start))
	if data.is_empty():
		return
	var rows := ceili(float(data.size()) / ROW_WIDTH)
	var grow := not sphere_image or sphere_image.get_height() < rows
	if grow:
		sphere_image = Image.create(ROW_WIDTH,nearest_po2(rows),false,Image.FORMAT_RGBAF)
	for i in data.size():
		var v := data[i]
		@warning_ignore("integer_division")
		sphere_image.set_pixel(i % ROW_WIDTH,i / ROW_WIDTH,Color(v.x,v.y,v.z,v.w))
	if grow:
		sphere_texture = ImageTexture.create_from_image(sphere_image)
		get_parent().tile_material.set_shader_parameter("flesh_spheres",sphere_texture)
	else:
		sphere_texture.update(sphere_image)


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
	set_range(tile, Vector2i(0,-1 if infected else 0))

func sound(clip: AudioStream, point: Variant = null) -> void:
	var player = AudioStreamPlayer.new() if point == null else AudioStreamPlayer3D.new()
	player.stream = clip
	add_child(player)
	if point != null:
		player.global_position = point
		player.volume_db = -10
	player.finished.connect(player.queue_free)
	player.play()

func tile_bounds(tile: Node3D) -> AABB:
	var bounds := AABB()
	for body in tile.get_children():
		if body is StaticBody3D:
			var visual := body.get_child(1) as MeshInstance3D
			var part := visual.global_transform * visual.get_aabb()
			bounds = bounds.merge(part) if bounds.has_surface() else part
	return bounds


func cleanse(point: Vector3, traversal: Node3D = null, springers: Array = []) -> void:
	var radius := bell_radius()
	var r2 := radius * radius
	for tile in nearby(point, radius):
		if not spherical_infection:
			immune_until[tile] = clock + IMMUNITY
			rinses.erase(tile)
			if tiles.erase(tile):
				paint(tile, false)
			continue
		var box := tile_bounds(tile)
		if box.has_surface() and ((box.get_center()-point).abs()+box.size*0.5).length_squared() <= r2:
			immune_until[tile] = clock + IMMUNITY
			rinses.erase(tile)
			if tiles.erase(tile):
				paint(tile,false)
			continue
		if not rinses.has(tile):
			rinses[tile] = []
		# Compare expiry times since all exposures in a round have the same lifetime.
		rinses[tile].append({"sphere":Vector4(point.x,point.y,point.z,-r2),
			"until":clock + IMMUNITY + lifetime})
		dirty = true
	if traversal:
		for pad in traversal.pads_touching(point,radius):
			if pad.global_position.distance_squared_to(point) <= r2:
				immune_until[pad] = clock + IMMUNITY
				if tiles.erase(pad):
					paint(pad,false)
	for springer in springers:
		if is_instance_valid(springer) and springer.global_position.distance_squared_to(point) <= r2:
			immune_until[springer] = clock + IMMUNITY
			if springer.infected:
				springer.infected = false
				springer.visual.material_override = null
	upload()


func cleanse_all_tiles() -> void:
	for tile in tiles:
		if is_instance_valid(tile) and not tile.has_meta(&"collapsed"):
			paint(tile, false)
			immune_until[tile] = clock + 2.0
	tiles.clear()


func clear_player() -> bool:
	if severity == 0:
		return false
	severity = 0
	remaining = 0.0
	immunity = IMMUNITY
	sound(END)
	return true

func advance(delta: float, level: int, enemies: Array, probes: PackedVector3Array, traversal: Node3D = null, local_immunity := false, ignore_tiles := false, springers: Array = []) -> void:
	clock += delta
	configure_level(level)
	var duration := multiplier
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
	if clock >= next_expiry or clock >= spread_at:
		expire()
	if clock >= spread_at:
		spread_at = clock + SAMPLE_STEP
		var radius := infection_radius()
		for enemy in enemies:
			var center: Vector3 = enemy.global_position
			if airborne_flesh:
				infect_airborne_contacts(center, radius, traversal, springers)
			var heavy := {}
			if level >= PROGRESSION.unlock(PROGRESSION.HEAVY_FLESH):
				heavy = nearby(center, enemy.RADIUS)
			for tile in nearby(center, radius):
				var rank := 2 if heavy.has(tile) else 1
				if spherical_infection:
					stamp(tile, center, radius, rank)
				else:
					infect_tile(tile, rank)
	upload()
	if immunity > 0:
		return
	if ignore_tiles:
		infect_player(contact, duration)
		return
	var touched := {}
	for point in probes:
		for tile in nearby(point,0.065):
			contact = maxi(contact, rank_at(tile,point))
			touched[tile] = point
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
	# A carrier can spread infection at contact without turning the remainder
	# of a partially covered tile red the instant a player steps into it.
	if severity > 0 and not touched.is_empty():
		for tile in touched:
			if not tiles.has(tile):
				if spherical_infection:
					stamp(tile,touched[tile],CONTACT_RADIUS,severity)
				else:
					infect_tile(tile, severity)
		upload()


static func fully_inside(mesh: MeshInstance3D, center: Vector3, radius: float) -> bool:
	# Accept enclosed bounds cheaply. Near the boundary, check the actual
	# vertices so empty corners of the box cannot disqualify a rounded mesh.
	var box := mesh.global_transform * mesh.get_aabb()
	var r2 := radius * radius
	if center.distance_squared_to(center.clamp(box.position,box.end)) > r2:
		return false
	if ((box.get_center()-center).abs()+box.size*0.5).length_squared() <= r2:
		return true
	var source := mesh.mesh
	if not source.has_meta(&"flesh_vertices"):
		var vertices := PackedVector3Array()
		for i in source.get_surface_count():
			vertices.append_array(source.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
		source.set_meta(&"flesh_vertices",vertices)
	var points: PackedVector3Array = source.get_meta(&"flesh_vertices")
	var pose := mesh.global_transform
	for vertex in points:
		if center.distance_squared_to(pose * vertex) > r2:
			return false
	return not points.is_empty()


func infect_airborne_contacts(point: Vector3, radius: float, traversal: Node3D, springers: Array) -> void:
	if traversal:
		for pad in traversal.pads_touching(point,radius):
			if immune_until.get(pad,0.0) <= clock and fully_inside(pad,point,radius):
				infect_tile(pad,1)
	for springer in springers:
		if is_instance_valid(springer) and not springer.infected and immune_until.get(springer,0.0) <= clock and fully_inside(springer.visual,point,radius):
			springer.apply_flesh()


var debuff_duration_multiplier := 1.0
var debuff_immune := false

func infect_player(rank: int, duration: float) -> bool:
	if debuff_immune or immunity > 0.0 or rank <= severity:
		return false
	remaining = 6.0 * duration * debuff_duration_multiplier
	severity = rank
	sound(HEAVY if rank == 2 else APPLY)
	return true


func expire() -> void:
	next_expiry = INF
	for tile in rinses.keys():
		var cuts: Array = rinses[tile]
		while not cuts.is_empty() and cuts.front().until <= clock:
			cuts.pop_front()
			dirty = true
		if cuts.is_empty() or not is_instance_valid(tile) or tile.has_meta(&"collapsed"):
			rinses.erase(tile)
	for tile in immune_until.keys():
		if clock >= immune_until[tile]:
			immune_until.erase(tile)
	for tile in tiles.keys():
		if not is_instance_valid(tile) or tile.has_meta(&"collapsed"):
			tiles.erase(tile)
			dirty = true
			continue
		var state: Dictionary = tiles[tile]
		if state.whole_until > 0.0 and state.whole_until <= clock:
			state.whole_until = 0.0
			dirty = true
		while not state.patches.is_empty() and state.patches.front().until <= clock:
			state.patches.pop_front()
			dirty = true
		if state.whole_until > clock:
			next_expiry = minf(next_expiry,state.whole_until)
		if not state.patches.is_empty():
			next_expiry = minf(next_expiry,state.patches.front().until)
		if state.whole_until == 0.0 and state.patches.is_empty():
			tiles.erase(tile)
			paint(tile,false)
		elif mass_infection and state.rank == 1 and clock >= state.infected_at + 2.0:
			state.rank = 2
			sound(HEAVY,tile.global_position)


func rank_at(tile: Node3D, point: Vector3) -> int:
	if not tiles.has(tile):
		return 0
	var state: Dictionary = tiles[tile]
	var cutoff := 0.0
	for cut in rinses.get(tile, []):
		var mask: Vector4 = cut.sphere
		if point.distance_squared_to(Vector3(mask.x,mask.y,mask.z)) <= -mask.w:
			cutoff = cut.until
	if state.whole_until > clock and state.whole_until >= cutoff:
		return state.rank
	var patches: Array = state.patches
	for i in range(patches.size()-1,-1,-1):
		if patches[i].until < cutoff:
			break
		var v: Vector4 = patches[i].sphere
		if point.distance_squared_to(Vector3(v.x,v.y,v.z)) <= v.w:
			return state.rank
	return 0


func state_for(tile: Node3D, rank: int) -> Dictionary:
	if not tiles.has(tile):
		tiles[tile] = {"rank":0,"infected_at":clock,"whole_until":0.0,"patches":[]}
	var state: Dictionary = tiles[tile]
	if rank > state.rank:
		state.rank = rank
		sound(HEAVY if rank == 2 else APPLY,tile.global_position)
		if rank == 1:
			sound(ICE.pick_random(),tile.global_position)
	return state


func stamp(tile: Node3D, center: Vector3, radius: float, rank: int) -> void:
	if immune_until.get(tile,0.0) > clock:
		return
	var state := state_for(tile,rank)
	next_expiry = minf(next_expiry,clock+lifetime)
	# A fresh sphere enclosing the entire tile supersedes all older patches.
	# Cache its bounds only for the lifetime of this infection.
	if not state.has("bounds"):
		state.bounds = tile_bounds(tile)
	var box: AABB = state.bounds
	if box.has_surface() and ((box.get_center()-center).abs()+box.size*0.5).length_squared() <= radius*radius:
		if state.whole_until == 0.0 or rinses.has(tile):
			dirty = true
		state.whole_until = clock + lifetime
		state.patches.clear()
		return
	var sphere := Vector4(center.x,center.y,center.z,radius*radius)
	var patches: Array = state.patches
	if not patches.is_empty() and patches.back().sphere == sphere:
		if rinses.has(tile):
			dirty = true
		patches.back().until = clock + lifetime
		return
	patches.append({"sphere":sphere,"until":clock+lifetime})
	dirty = true


# Explicit whole-object sources: altar effects, Springer landings and pads.
func infect_tile(tile: Node3D, rank: int) -> void:
	if immune_until.get(tile,0.0) > clock:
		return
	var state := state_for(tile,rank)
	state.patches.clear()
	if rinses.has(tile):
		dirty = true
	elif state.whole_until == 0.0:
		paint(tile,true)
	next_expiry = minf(next_expiry,clock+lifetime)
	state.whole_until = clock + lifetime
