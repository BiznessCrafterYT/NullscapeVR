extends Node3D

const Rules := preload("res://modpacks/registry.gd")

const PROGRESSION := preload("res://progression_events.gd")

const GRID := preload("res://chunk_grid.gd")
const MODEL := preload("res://models/model_mesh.gd")
const MINE_MODEL_SIZE := 4.5
const MINE_DEATH_RADIUS := 6.0
const MINE_KNOCKBACK_RADIUS := 12.0
const MINE_FUSE := 1.0
const MINE_CHASE_SPEED := 5.0
const BAROTRAUMA_SCALE := 1.2
const MINE_QUERY_LAYER := 1 << 12
const MINE_ARM := preload("res://sfx/Seamine_-_Arm_1.ogg")
const TRIA_RADIUS := 0.375
const CELL_SIZE := 8.0
const MESH_SCENES := {
	&"jump_pad": preload("res://models/jump_pad.glb"),
	&"grapple_point": preload("res://models/grapple_point.glb"),
	&"tria_orb": preload("res://models/tria_orb.glb"),
	&"seamine": preload("res://models/seamine.glb"),
}
const SIZE := {&"jump_pad": 1.5, &"grapple_point": 0.85, &"tria_orb": 0.75, &"seamine": MINE_MODEL_SIZE}
const COLOR := {
	&"jump_pad": Color("#629cff"), &"grapple_point": Color("#e85155"),
	&"tria_orb": Color("#b1fbff"), &"seamine": Color("#33405a"),
}
var level_number := 1
var better := false
var larger_grapple_points := false
var kinds: Array[StringName] = [&"jump_pad"]
var tiles: Array[Node3D] = []
var spawn_center := Vector3.ZERO
var placement_offsets := {}
var entries: Dictionary[Node3D, StringName] = {}
var hunger_serial := 0
var cells := {}
var armed: Dictionary[Node3D, float] = {}
var touching := {}
var previous_probes := PackedVector3Array()
var meshes := {}
var materials := {}
var mine_core: SphereMesh
var mine_ranges: Array[SphereMesh] = []
var mine_shape := ConcavePolygonShape3D.new()
var mine_core_shape := SphereShape3D.new()
var mine_scale := 1.0
var run_mines := false
var barotrauma := false
var minefield_stacks := 0
var seahorse := false
var mine_flash: StandardMaterial3D
var mine_hot: StandardMaterial3D
var mine_grid := 5


func _ready() -> void:
	for kind in MESH_SCENES:
		meshes[kind] = MODEL.load_mesh(MESH_SCENES[kind])
		materials[kind] = make_material(COLOR[kind])
	update_mine_profile()
	mine_flash = make_material(Color("#ff1919"))
	mine_hot = make_material(Color("#ff8a05"))
	mine_hot.emission_energy_multiplier = 1.2
	mine_grid = 5 + floori(maxi(0, level_number - 10) / 5.0)


func update_mine_profile() -> void:
	mine_ranges.clear()
	var mesh: Mesh = meshes[&"seamine"]
	mine_scale = object_size(&"seamine") / mesh.get_aabb().get_longest_axis_size()
	var faces := mesh.get_faces()
	for i in faces.size():
		faces[i] *= mine_scale
	mine_shape.set_faces(faces)
	mine_shape.backface_collision = true
	mine_core_shape.radius = 0.31 * mine_scale
	# The imported spikes and shell are open geometry. An opaque core closes the gaps.
	mine_core = sphere_mesh(0.31)
	mine_core.material = meshes[&"seamine"].surface_get_material(0)
	var kill_color := Color(0.66, 0.18, 1.0, 0.075) if run_mines else Color(1.0, 0.08, 0.05, 0.075)
	for zone in [[mine_death_radius(), kill_color], [mine_knockback_radius(), Color(1.0, 0.45, 0.08, 0.05)]]:
		var shell := sphere_mesh(zone[0])
		var material := StandardMaterial3D.new()
		material.albedo_color = zone[1]
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		shell.material = material
		mine_ranges.append(shell)


func update_mine_curses(run: bool, bigger: bool, stacks: int) -> void:
	if run_mines != run or barotrauma != bigger:
		run_mines = run
		barotrauma = bigger
		update_mine_profile()
		for mine in entries:
			if entries[mine] != &"seamine":
				continue
			mine.scale = Vector3.ONE * mine_scale
			mine.set_meta(&"landing_height", mine.mesh.get_aabb().end.y * mine_scale)
			var solid: StaticBody3D = mine.get_meta(&"mine_body")
			var index := 0
			for child in solid.get_children():
				if child is MeshInstance3D:
					child.mesh = mine_ranges[index]
					index += 1
	if stacks != minefield_stacks:
		var factor := (1.0 + 0.5 * stacks) / (1.0 + 0.5 * minefield_stacks)
		minefield_stacks = stacks
		if factor > 1.0:
			add_seamines(factor - 1.0)
		else:
			var mines := entries.keys().filter(func(node): return entries[node] == &"seamine")
			mines.reverse()
			for mine in mines.slice(0, roundi(mines.size() * (1.0 - factor))):
				remove_object(mine)


func sphere_mesh(radius: float) -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 32
	sphere.rings = 16
	return sphere


func make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.4
	return material


func populate() -> void:
	var order := tiles.duplicate()
	order.shuffle()
	var spare_tiles: Array[Node3D] = []
	for tile in order:
		var placed := false
		if better:
			if randf() < 0.4:
				placed = place_one(tile, kinds.pick_random())
		else:
			for kind in kinds:
				if randf() < 0.1:
					placed = place_one(tile, kind) or placed
		if not placed:
			spare_tiles.append(tile)
		if level_number >= PROGRESSION.unlock(PROGRESSION.SEAMINES) and randf() < 0.1 * (1.0 + 0.5 * minefield_stacks):
			place_one(tile, &"seamine")
	if not entries.values().has(&"jump_pad"):
		for tile in spare_tiles if better else order:
			if place_one(tile, &"jump_pad"):
				break


func points_for(kind: StringName) -> PackedVector3Array:
	var mine := kind == &"seamine"
	if placement_offsets.has(mine):
		return placement_offsets[mine]
	var points := PackedVector3Array()
	var half_steps := better and not mine
	var count := mine_grid if mine else (7 if half_steps else 3)
	var height_count := count if mine else (9 if half_steps else 4)
	for x in count:
		for y in height_count:
			for z in count:
				var index := Vector3(x, y, z) * 0.5 + Vector3.ONE * 0.5 if half_steps else Vector3(x, y, z) + Vector3.ONE
				if not mine and index == Vector3(2, 1, 2):
					continue
				var offset := index - Vector3(0.5, 1.0, 2.0)
				if mine:
					var middle := (mine_grid + 1) * 0.5
					offset = index - Vector3(middle - 1.5, 1.0, middle)
				var local := offset * GRID.CHUNK_SIZE / 3.0
				local.y += object_size(kind) * 0.5 + 0.12 if mine else 0.38
				points.append(local)
	placement_offsets[mine] = points
	return points


func place_one(tile: Node3D, kind: StringName) -> bool:
	if kind == &"seamine" and level_number < PROGRESSION.unlock(PROGRESSION.SEAMINES):
		return false
	if not is_instance_valid(tile) or not tile.visible or tile.has_meta(&"collapsed"):
		return false
	var radius: float = object_size(kind) * 0.5
	var points := points_for(kind)
	var shuffled := range(points.size())
	shuffled.shuffle()
	var body := SphereShape3D.new()
	body.radius = radius if kind == &"seamine" else minf(0.36, radius)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 1
	var space := get_world_3d().direct_space_state
	var best := Vector3.ZERO
	var score := -INF
	for i in shuffled:
		var point := tile.to_global(points[i])
		if kind == &"seamine" and point.distance_squared_to(spawn_center) <= 6.25 ** 2:
			continue
		var nearest := INF
		for existing in nearby(point, 8.0):
			nearest = minf(nearest, sqrt(existing.global_position.distance_squared_to(point)) - object_size(entries[existing]) * 0.5)
		if nearest < radius + 0.12:
			continue
		query.transform = Transform3D(Basis.IDENTITY, point)
		if not space.intersect_shape(query, 1).is_empty():
			continue
		var ray := PhysicsRayQueryParameters3D.create(point, point - Vector3.UP * (radius + 0.9), 1)
		var down := space.intersect_ray(ray)
		var above := PhysicsRayQueryParameters3D.create(point, point + Vector3.UP * 10.0, 1)
		var ceiling := space.intersect_ray(above)
		if ceiling.has("collider") and tile.is_ancestor_of(ceiling.collider):
			if not down.has("collider") or not tile.is_ancestor_of(down.collider):
				continue
		var has_ground := not down.is_empty()
		var preference := (0.0 if has_ground else 1.0) + (minf(nearest, 5.0) if better and kind != &"seamine" else 0.0)
		if preference > score:
			best = point
			score = preference
		if not has_ground and (not better or kind == &"seamine" or nearest >= 5.0):
			break
	if score == -INF:
		return false
	add_object(kind, best).set_meta(&"placement_tile", tile)
	return true


func cell_for(point: Vector3) -> Vector3i:
	return Vector3i((point / CELL_SIZE).floor())


func nearby(point: Vector3, radius: float) -> Array[Node3D]:
	var first := cell_for(point - Vector3.ONE * radius)
	var last := cell_for(point + Vector3.ONE * radius)
	var result: Array[Node3D] = []
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			for z in range(first.z, last.z + 1):
				var key := Vector3i(x, y, z)
				if cells.has(key):
					result.append_array(cells[key])
	return result


func object_size(kind: StringName) -> float:
	if kind == &"seamine" and barotrauma:
		return MINE_MODEL_SIZE * BAROTRAUMA_SCALE
	return SIZE[kind] * (1.25 if kind == &"grapple_point" and larger_grapple_points else 1.0)


func pads_touching(point: Vector3, radius: float) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for object in nearby(point, radius + SIZE[&"jump_pad"] * 0.5):
		var kind: StringName = entries[object]
		if kind in [&"jump_pad", &"grapple_point"] and object.global_position.distance_squared_to(point) <= (radius + object_size(kind) * 0.5) ** 2:
			result.append(object)
	return result


func add_object(kind: StringName, point: Vector3) -> Node3D:
	var visual := MeshInstance3D.new()
	visual.mesh = meshes[kind]
	visual.material_override = materials[kind]
	var size := object_size(kind)
	if kind == &"seamine":
		size = mine_scale
		visual.material_override = null
		var core := MeshInstance3D.new()
		core.name = "OpaqueCore"
		core.mesh = mine_core
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(core)
		var solid := StaticBody3D.new()
		solid.collision_layer = 1 | MINE_QUERY_LAYER
		solid.collision_mask = 0
		var collider := CollisionShape3D.new()
		collider.shape = mine_shape
		solid.add_child(collider)
		var core_collider := CollisionShape3D.new()
		core_collider.shape = mine_core_shape
		solid.add_child(core_collider)
		add_child(solid)
		solid.global_position = point
		for mesh in mine_ranges:
			var shell := MeshInstance3D.new()
			shell.mesh = mesh
			shell.hide()
			shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			solid.add_child(shell)
		visual.set_meta(&"mine_body", solid)
		visual.set_meta(&"landing_height", visual.mesh.get_aabb().end.y * mine_scale)
	visual.scale = Vector3.ONE * size
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	visual.global_position = point
	visual.set_meta(&"hunger_id", hunger_serial)
	hunger_serial += 1
	entries[visual] = kind
	var cell := cell_for(point)
	if not cells.has(cell):
		cells[cell] = []
	cells[cell].append(visual)
	return visual


func remove_object(object: Node3D) -> void:
	var cell := cell_for(object.global_position)
	cells[cell].erase(object)
	entries.erase(object)
	armed.erase(object)
	touching.erase(object)
	if object.has_meta(&"mine_body"):
		var solid: StaticBody3D = object.get_meta(&"mine_body")
		solid.collision_layer = 0
		solid.queue_free()
	object.queue_free()


func remove_jump_pads(fraction: float) -> int:
	var pads := entries.keys().filter(func(object): return entries[object] == &"jump_pad")
	pads.shuffle()
	var count := roundi(pads.size() * fraction)
	for pad in pads.slice(0, count):
		remove_object(pad)
	return count


func add_seamines(fraction: float) -> int:
	var requested := roundi(entries.values().count(&"seamine") * fraction)
	var count := 0
	var order := tiles.duplicate()
	order.shuffle()
	for tile in order:
		if count == requested:
			break
		if place_one(tile, &"seamine"):
			count += 1
	return count


func collect_mine_contacts(probes: PackedVector3Array, player_collider: CollisionShape3D, guarded: PackedByteArray) -> Dictionary:
	var contacts := {}
	if not entries.values().has(&"seamine"):
		return contacts
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = MINE_QUERY_LAYER
	query.margin = 0.025
	if player_collider:
		query.shape = player_collider.shape
		query.transform = player_collider.global_transform
		for hit in space.intersect_shape(query):
			contacts[hit.collider] = -1 if guarded.is_empty() or not guarded[0] else -2
	var swept := CapsuleShape3D.new()
	swept.radius = 0.10
	query.shape = swept
	for i in probes.size():
		var from := previous_probes[i] if previous_probes.size() == probes.size() else probes[i]
		var motion := probes[i] - from
		var axis := motion.normalized() if motion.length_squared() > 0.000001 else Vector3.UP
		var side := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.FORWARD).normalized()
		swept.height = motion.length() + 2.0 * swept.radius
		query.transform = Transform3D(Basis(side, axis, side.cross(axis)), from.lerp(probes[i], 0.5))
		for hit in space.intersect_shape(query):
			if guarded.is_empty() or not guarded[i]:
				contacts[hit.collider] = i
			elif not contacts.has(hit.collider):
				contacts[hit.collider] = -2
	return contacts


static func mine_fuse() -> float:
	if Rules.casual:
		return 1.5
	return 0.75 if Rules.extreme else MINE_FUSE


func contact_step(delta: float, probes: PackedVector3Array, boosting: bool, player_collider: CollisionShape3D = null,
		guarded := PackedByteArray()) -> Dictionary:
	var next_touching := {}
	var contacts: Array[StringName] = []
	var explosions := PackedVector3Array()
	var bonk_probe := -2
	var mine_contacts := collect_mine_contacts(probes, player_collider, guarded)
	for object in nearby(probes[0], 9.0):
		var kind: StringName = entries[object]
		var radius: float = object_size(kind) * 0.5 + 0.10
		var mine_hit := kind == &"seamine" and mine_contacts.has(object.get_meta(&"mine_body"))
		for i in probes.size():
			var previous := previous_probes[i] if previous_probes.size() == probes.size() else probes[i]
			var nearest := Geometry3D.get_closest_point_to_segment(object.global_position, previous, probes[i])
			if kind == &"seamine":
				if not mine_hit:
					break
			elif nearest.distance_squared_to(object.global_position) > radius * radius:
				continue
			next_touching[object] = true
			if kind == &"seamine":
				if boosting:
					armed[object] = 0.0
					var contact_probe: int = mine_contacts[object.get_meta(&"mine_body")]
					if contact_probe >= -1:
						bonk_probe = contact_probe
				elif not armed.has(object):
					armed[object] = mine_fuse()
					show_mine_ranges(object)
					var warning := AudioStreamPlayer3D.new()
					warning.stream = MINE_ARM
					warning.unit_size = mine_death_radius()
					warning.max_distance = mine_knockback_radius() * 2.0
					object.add_child(warning)
					warning.play()
			elif kind != &"tria_orb" and not touching.has(object):
				contacts.append(kind)
			break
	for mine in armed.keys():
		var fuse: float = armed[mine] - delta
		if run_mines and armed[mine] > 0.0:
			move_armed_mine(mine, probes[0], minf(delta, armed[mine]))
		armed[mine] = fuse
		if fuse <= 0.000001:
			explosions.append(mine.global_position)
			next_touching.erase(mine)
			remove_object(mine)
		elif fuse < 0.78:
			mine.material_override = mine_hot
		else:
			mine.material_override = mine_flash if int(fuse * 14.0) % 2 == 0 else null
		if fuse > 0.000001:
			mine.get_node("OpaqueCore").material_override = mine.material_override
	touching = next_touching
	previous_probes = probes
	return {"contacts": contacts, "explosions": explosions, "bonk": bonk_probe >= -1, "bonk_probe": bonk_probe}


func tria_at(point: Vector3) -> Node3D:
	for object in nearby(point, TRIA_RADIUS):
		if entries[object] == &"tria_orb" and object.global_position.distance_squared_to(point) <= TRIA_RADIUS * TRIA_RADIUS:
			return object
	return null

func mine_death_radius() -> float:
	return MINE_DEATH_RADIUS * (BAROTRAUMA_SCALE if barotrauma else 1.0)


func mine_knockback_radius() -> float:
	return MINE_KNOCKBACK_RADIUS * (BAROTRAUMA_SCALE if barotrauma else 1.0)


func mine_knockback_speed(distance: float) -> float:
	var falloff := clampf(inverse_lerp(mine_death_radius(), mine_knockback_radius(), distance), 0.0, 1.0)
	return lerpf(40.0, 30.0, falloff) * (2.0 if barotrauma else 1.0)


func show_mine_ranges(mine: Node3D) -> void:
	for child in mine.get_meta(&"mine_body").get_children():
		if child is MeshInstance3D:
			child.show()


func move_armed_mine(mine: Node3D, target: Vector3, delta: float) -> void:
	var old_cell := cell_for(mine.global_position)
	var point := mine.global_position.move_toward(target, MINE_CHASE_SPEED * delta)
	var new_cell := cell_for(point)
	if new_cell != old_cell:
		cells[old_cell].erase(mine)
		if not cells.has(new_cell):
			cells[new_cell] = []
		cells[new_cell].append(mine)
	mine.global_position = point
	mine.get_meta(&"mine_body").global_position = point


func reserve_seahorse_mine(origin: Vector3, duration: float, tile_survives: Callable) -> Node3D:
	if not seahorse or randf() >= 0.25:
		return null
	var candidates := nearby(origin, 20.0)
	candidates.shuffle()
	for mine in candidates:
		if entries[mine] == &"seamine" and not armed.has(mine) and not mine.has_meta(&"seahorse_targeted") and mine.global_position.distance_squared_to(origin) <= 400.0:
			if not mine.has_meta(&"placement_tile") or not tile_survives.call(mine.get_meta(&"placement_tile"), duration):
				continue
			mine.set_meta(&"seahorse_targeted", true)
			show_mine_ranges(mine)
			return mine
	return null


func release_seahorse_mine(mine: Node3D) -> void:
	mine.remove_meta(&"seahorse_targeted")
	if armed.has(mine):
		return
	for child in mine.get_meta(&"mine_body").get_children():
		if child is MeshInstance3D:
			child.hide()

