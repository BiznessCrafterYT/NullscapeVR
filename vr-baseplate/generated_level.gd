extends Node3D

signal gihs_changed(total: int)
signal golden_gihs_collected(amount: int)
signal fanny_pack_tile_completed(gift_amount: int)
signal all_golden_gihs_collected
signal beacon_opened(world_position: Vector3)

const CHANCE_ALTAR := preload("res://chance_altar.gd")
const GRID := preload("res://chunk_grid.gd")
const TILE_FOOT := GRID.TILE_FOOT
const LANES := [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]
const GIH_SIZE := GRID.FOOT * 0.72
const BODY_PICKUP_RADIUS := 0.26
const HAND_CONTACT_RADIUS := GIH_SIZE * 0.5 + 0.05
const CONNECTOR_WIDTH := 3.0
const CONNECTOR_DEPTH := 1.0
const WALK_Y := 2.0
const BEACON_RADIUS := 4.0 * GRID.FOOT
const BEACON_HEIGHT := 100.0 * GRID.FOOT
const GIH_TILES := ["straight", "jump", "ceiling", "turn_left", "turn_right", "turn_45"]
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
var first_level := false
var gih_tile_count := 6
var scattered := false
const DUALITY := preload("res://duality_altar.gd")
const PROTECTION := preload("res://protection_altar.gd")
const CHAOS := preload("res://chaos_altar.gd")
const ECHO := preload("res://echo_altar.gd")
const PURGATORY := preload("res://purgatory_altar.gd")
var echo_allowed := false
var duality_eligible := false
var delusions_available := false
var wishes_altar_present := false
var protection_allowed := false
var protection: PROTECTION
var purgatory_allowed := false
var purgatory: PURGATORY
var altar_count := 0
var chaos_spawn := false
var forced_altar := ""
var altars: Array[CHANCE_ALTAR] = []
var route_tiles: Array[Node3D] = []
var intermission_choices: Dictionary = {}
var total := 0
var required_gihs := 0
var golden_gihs_picked_up := 0
var fanny_pack_equipped := false
# Each pair holds the original and remaining Golden Gih counts.
var fanny_pack_tiles: Dictionary[Node3D, Vector2i] = {}
var beacon_open := false
var lowest_map_y := INF
const PICKUP_CELL_SIZE := 2.0
var pickup_cells: Dictionary = {}
var drifting_pickups: Dictionary = {}
var pickups: Array[Node3D] = []
var seams: Array[Dictionary] = []
var focus_gih_glow := false
var glow_refresh := 0.0
var tile_material := ShaderMaterial.new()
var glow_mesh := QuadMesh.new()
var black_glow := ShaderMaterial.new()
var golden_glow := ShaderMaterial.new()
var gih_material: StandardMaterial3D
var golden_gih_material: StandardMaterial3D
var gih_mesh := BoxMesh.new()


func _ready() -> void:
	tile_material.shader = preload("res://tile_surface.gdshader")
	black_glow.shader = preload("res://gih_glow.gdshader")
	trih_glow.shader = black_glow.shader
	trih_glow.set_shader_parameter("opacity", 0.5)
	trih_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	update_pickup_colors()
	black_glow.set_shader_parameter("opacity", 0.38)
	golden_glow.shader = black_glow.shader
	glow_mesh.size = Vector2.ONE * 0.62
	gih_material = placeholder_material(null, Color.BLACK)
	gih_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	golden_gih_material = placeholder_material(null, Color("#83eee0") if alternate_colors else Color("#ffdf3d"))
	golden_gih_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	golden_glow.set_shader_parameter("tint", golden_gih_material.albedo_color)
	gih_mesh.size = Vector3.ONE * GIH_SIZE
	$Spawn.position = Vector3(0, (3.0 - WALK_Y) * TILE_FOOT.y, 0)
	generate()
	var altar_order := altars.duplicate()
	altar_order.shuffle()
	if not altar_order.is_empty() and has_duality_slot():
		var pillar: CHANCE_ALTAR = altar_order.pop_back()
		pillar.set_script(DUALITY)
		pillar.setup()
	if not altar_order.is_empty() and (chaos_spawn or forced_altar == "Chaos"):
		var chaos_pillar: CHANCE_ALTAR = altar_order.pop_back()
		chaos_pillar.set_script(CHAOS)
		chaos_pillar.setup()
	if not altar_order.is_empty() and forced_altar in ["Chance", "Echo", "Purgatory", "Protection"]:
		var forced: CHANCE_ALTAR = altar_order.pop_back()
		if forced_altar == "Echo":
			forced.set_script(ECHO)
			forced.setup()
		elif forced_altar == "Protection":
			configure_protection(forced)
		elif forced_altar == "Purgatory":
			forced.set_script(PURGATORY)
			purgatory = forced
			purgatory.setup()
	for altar in altar_order:
		var echo_weight := 2 if echo_allowed else 0
		var purgatory_weight := 3 if purgatory_allowed and not purgatory else 0
		var protection_weight := PROTECTION.WEIGHT if protection_allowed and not protection else 0
		var roll := randi_range(1, 1 + echo_weight + purgatory_weight + protection_weight)
		if roll == 1:
			continue
		if roll <= 1 + echo_weight:
			altar.set_script(ECHO)
			altar.setup()
		elif roll <= 1 + echo_weight + protection_weight:
			configure_protection(altar)
		else:
			altar.set_script(PURGATORY)
			purgatory = altar
			purgatory.setup()
	if scattered:
		scatter_pickups()
	var candidates := pickups.duplicate()
	candidates.shuffle()
	for index in roundi(candidates.size() * 0.05) * trih_multiplier:
		var gem: Node3D = candidates[index]
		pickups.erase(gem)
		gem.scale = Vector3.ONE * trih_scale
		var visual := gem.get_child(0) as MeshInstance3D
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
	if purgatory:
		gihs_changed.connect(purgatory.update_progress.bind(required_gihs))


func placeholder_material(texture: Texture2D, tint: Color) -> StandardMaterial3D:
	var surface := StandardMaterial3D.new()
	surface.albedo_texture = texture
	surface.albedo_color = tint
	surface.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return surface


func has_duality_slot() -> bool:
	return forced_altar == "Duality" or (duality_eligible and (delusions_available or wishes_altar_present))


func configure_protection(altar: CHANCE_ALTAR) -> void:
	altar.set_script(PROTECTION)
	protection = altar
	protection.setup()


func make_tile_plan() -> Array[bool]:
	var bonus_tiles := 0
	if first_level:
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
	var plan := make_tile_plan()
	for attempt in 8:
		if build_routes(plan, attempt == 7):
			return
		for tile in $Chunks.get_children():
			tile.free()
		pickups.clear()
		seams.clear()
		altars.clear()
		route_tiles.clear()
		lowest_map_y = INF


func build_routes(plan: Array[bool], safe_layout: bool) -> bool:
	var spawn_tile := tile_at("SpawnPlatform", Vector3.ZERO, Vector3.RIGHT)
	slab(spawn_tile, 0, 0, WALK_Y, 8, 8)
	slab(spawn_tile, 0, 0, 3, 5, 5)
	var lane_order := [0, 1, 2, 3]
	lane_order.shuffle()
	var lane_sizes := [0, 0, 0, 0]
	for i in plan.size():
		lane_sizes[lane_order[i % LANES.size()]] += 1

	var altar_by_lane := [0, 0, 0, 0]
	var normal_slots := maxi(altar_count, 1) if forced_altar in ["Chance", "Echo", "Purgatory", "Protection"] else altar_count
	var extra_chaos_slot := int(chaos_spawn or forced_altar == "Chaos")
	for i in normal_slots + extra_chaos_slot + int(has_duality_slot()):
		altar_by_lane[lane_order[i % LANES.size()]] += 1
	for lane in LANES.size():
		lane_sizes[lane] += altar_by_lane[lane]

	var occupied: Array[Dictionary] = []
	for body in spawn_tile.get_children():
		occupied.append(footprint(body))
	for direction: Vector3 in LANES:
		var branch := tile_at("SpawnBranch", direction * 4.0, direction)
		strip(branch, 0, 2)
		occupied.append(footprint(branch.get_child(0)))
	var plan_index := 0
	var rich_remaining := 4
	var open_exits := []
	for lane in LANES.size():
		var direction: Vector3 = LANES[lane]
		var start := direction * 6.0
		var slots := range(lane_sizes[lane])
		slots.shuffle()
		var altar_slots := slots.slice(0,altar_by_lane[lane])
		for index in lane_sizes[lane]:
			var remaining: int = lane_sizes[lane] - index - 1
			var choices: Array
			if index in altar_slots:
				choices = ["altar"]
			else:
				var has_gihs := plan[plan_index]
				plan_index += 1
				choices = GIH_TILES.duplicate() if has_gihs else EMPTY_TILES.duplicate()
				if first_level and has_gihs and rich_remaining > 0:
					choices = ["ceiling", "jump"]
					rich_remaining -= 1
				choices.shuffle()
				if safe_layout:
					choices = ["ceiling"] if has_gihs else ["long_rise"]
			var placed := false
			for kind: String in choices:
				var pickup_count := pickups.size()
				var previous_low := lowest_map_y
				var end := append_tile(kind, start, direction)
				var candidate := $Chunks.get_child(-1) as Node3D
				var shapes: Array[Dictionary] = []
				for child in candidate.find_children("*", "StaticBody3D", true, false):
					if child is StaticBody3D:
						shapes.append(footprint(child))
				var exit_direction: Vector3 = seams.back().exit_facing
				# Reserve the straight continuation of this route and the unopened spokes.
				var blocked := overlaps_any(shapes, occupied)
				var continuation: Array[Dictionary] = []
				if remaining > 0:
					continuation.append(corridor(end, exit_direction, remaining * 5.0))
					blocked = blocked or overlaps_any(continuation, occupied) or overlaps_any(continuation, shapes)
				for future in range(lane + 1, LANES.size()):
					var ray: Vector3 = LANES[future]
					var reserve: Array[Dictionary] = [corridor(ray * 6.0, ray, lane_sizes[future] * 5.0)]
					blocked = blocked or overlaps_any(shapes, reserve) or overlaps_any(continuation, reserve)
				if blocked:
					lowest_map_y = previous_low
					pickups.resize(pickup_count)
					seams.pop_back()
					candidate.free()
					continue
				route_tiles.append(candidate)
				if kind == "altar":
					altars.append(candidate.get_node("Altar"))
					var center := start + direction*2.5
					var side := direction.cross(Vector3.UP)
					for ray: Vector3 in [side,-side]:
						open_exits.append([center + ray*2.5,ray])
					if remaining == 0: open_exits.append([end,exit_direction])
				occupied.append_array(shapes)
				start = end
				direction = exit_direction
				placed = true
				break
			if not placed:
				return false
	for exit in open_exits:
		var shape := corridor(exit[0],exit[1],5.0)
		if overlaps_any([shape],occupied):
			if not safe_layout: return false
			continue
		var path := tile_at("AltarPath",exit[0],exit[1])
		strip(path,0,5)
		route_tiles.append(path)
		occupied.append(shape)
	return true


func corridor(start: Vector3, facing: Vector3, length: float) -> Dictionary:
	var side := facing.cross(Vector3.UP) * CONNECTOR_WIDTH / 2.0
	return {"points": PackedVector2Array([
		horizontal(start - side), horizontal(start + side),
		horizontal(start + facing * length + side), horizontal(start + facing * length - side)]),
		"low": start.y - 1.0, "high": start.y}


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
			if minf(shape.high, other.high) - maxf(shape.low, other.low) < 0.001:
				continue
			for intersection in Geometry2D.intersect_polygons(shape.points, other.points):
				if intersection.size() >= 3 and polygon_area(intersection) > 0.002:
					return true
	return false


func polygon_area(points: PackedVector2Array) -> float:
	var area := 0.0
	for i in points.size():
		area += points[i].cross(points[(i + 1) % points.size()])
	return absf(area) * 0.5


# Origin is the center of the incoming seam on the walk surface, in feet.
# Each tile uses local +X forward and +Z across the walking lane.
func append_tile(kind: String, incoming: Vector3, facing: Vector3) -> Vector3:
	var tile := tile_at(kind, incoming, facing)
	var exit_facing := facing
	var outgoing := Vector3(5, 0, 0)
	match kind:
		"altar":
			strip(tile, 0, STRAIGHT_LENGTH)
			for side in [-2.0, 2.0]:
				slab(tile, 2.5, side, WALK_Y, CONNECTOR_WIDTH, 1.0)
			var altar := CHANCE_ALTAR.new()
			altar.name = "Altar"
			altar.position = Vector3(2.5 * TILE_FOOT.x, 0.0, 0.0)
			tile.add_child(altar)
			slab(altar, 0.0, 0.0, WALK_Y + 3.7, 0.45, 0.45, 3.7)
			altar.get_child(0).get_child(1).material_override = placeholder_material(null, Color.WHITE)
		"straight", "ceiling":
			strip(tile, 0, STRAIGHT_LENGTH)
			gih_trail(tile, [Vector3(0.5, 0, 0), Vector3(4.5, 0, 0)], 6)
			if kind == "ceiling":
				var roof_height := GRID.CHUNK_SIZE.y / TILE_FOOT.y - 1.0
				strip(tile, 0, STRAIGHT_LENGTH, roof_height)
				gih_trail(tile, [Vector3(0.5, roof_height, 0), Vector3(4.5, roof_height, 0)], 6)
		"turn_left", "turn_right", "turn_45":
			var joint := Vector3(3, 0, 0)
			var turn := deg_to_rad(45.0 if kind == "turn_45" else (90.0 if kind == "turn_right" else -90.0))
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
		for vertex_index in [0, 2, 1, 0, 3, 2]:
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


func gih(tile: Node3D, position: Vector3) -> void:
	var gem := Node3D.new()
	var visual := MeshInstance3D.new()
	visual.mesh = gih_mesh
	visual.material_override = gih_material
	gem.add_child(visual)
	gem.position = position * TILE_FOOT + Vector3.UP * (0.60 * GRID.FOOT)
	gem.set_meta(&"rest_position", gem.position)
	gem.rotation = Vector3(0.5, 0.7, 0.5)
	tile.add_child(gem)
	var glow := MeshInstance3D.new()
	glow.visible = not focus_gih_glow
	glow.mesh = glow_mesh
	glow.material_override = black_glow
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(glow)
	pickups.append(gem)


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
	return Color("#83eee0") if alternate_colors else Color("#ffdf3d")


func update_pickup_colors() -> void:
	for tile in fanny_pack_tiles:
		tint_fanny_pack_tile(tile, golden_gih_color())
	black_glow.set_shader_parameter("tint", Color("#ff9f50") if alternate_colors else Color("#a44cff"))
	golden_glow.set_shader_parameter("tint", golden_gih_color())
	trih_glow.set_shader_parameter("tint", Color("#ffdf3d") if alternate_colors else Color("#ff39bd"))
	trih_material.albedo_color = Color("#d7a820") if alternate_colors else Color("#360c50")


func remove_trih(gem: Node3D) -> void:
	pickup_cells[pickup_cell(gem.global_position)].erase(gem)
	trihs.erase(gem)
	gem.hide()
	gem.queue_free()


func remove_all_trihs() -> void:
	for gem in trihs.keys():
		remove_trih(gem)


func trigger_trihs(body_probes: PackedVector3Array, hands: PackedVector3Array) -> int:
	var candidates := {}
	var hits := 0
	for index in 2:
		var probes := body_probes if index == 0 else hands
		var radius := (BODY_PICKUP_RADIUS if index == 0 else HAND_CONTACT_RADIUS) + GIH_SIZE * 0.5 * (trih_scale - 1.0)
		for probe: Vector3 in probes:
			candidates.clear()
			query_pickup_cells(AABB(probe, Vector3.ZERO).grow(radius), candidates)
			for gem: Node3D in candidates:
				if trihs.has(gem) and gem.global_position.distance_squared_to(probe) <= radius * radius:
					remove_trih(gem)
					hits += 1
	return hits


func collect_near(body_probes: PackedVector3Array, hands: PackedVector3Array,
		radius_multiplier: float, delta: float, magnet_bonus := 0.0) -> void:
	var base_radius := GIH_SIZE * 1.1
	var multiplier := maxf(0.0, radius_multiplier)
	var radius := base_radius * (multiplier + magnet_bonus)
	var trigger_radius := base_radius * (1.5 * multiplier + magnet_bonus)
	var candidates := drifting_pickups.duplicate()
	for hand in hands:
		query_pickup_cells(AABB(hand, Vector3.ZERO).grow(maxf(trigger_radius, HAND_CONTACT_RADIUS)), candidates)
	for probe in body_probes:
		query_pickup_cells(AABB(probe, Vector3.ZERO).grow(BODY_PICKUP_RADIUS), candidates)
	collect_matching(candidates, func(gem: Node3D) -> bool:
		var rest: Vector3 = gem.get_meta(&"rest_position")
		var anchor := gem.get_parent() as Node3D
		var center := anchor.to_global(rest)
		var nearest := Vector3.ZERO
		var nearest_squared := trigger_radius * trigger_radius
		for hand in hands:
			var offset := hand - center
			var distance_squared := offset.length_squared()
			if distance_squared < nearest_squared:
				nearest = offset
				nearest_squared = distance_squared
		var target := center
		if radius > 0.0 and not nearest.is_zero_approx():
			var strength := 1.0
			if nearest_squared > radius * radius:
				strength -= smoothstep(radius, trigger_radius, nearest.length())
			target += nearest.limit_length(radius) * (0.8 * strength)
		var eased := gem.global_position.lerp(target, 1.0 - exp(-18.0 * delta))
		gem.global_position = center + (eased - center).limit_length(radius)
		if target == center and gem.global_position.distance_squared_to(center) < 0.000001:
			gem.position = rest
			drifting_pickups.erase(gem)
		elif gem.global_position != center:
			drifting_pickups[gem] = true
		for hand in hands:
			if gem.global_position.distance_squared_to(hand) <= HAND_CONTACT_RADIUS * HAND_CONTACT_RADIUS:
				return true
		for probe in body_probes:
			if gem.global_position.distance_squared_to(probe) <= BODY_PICKUP_RADIUS * BODY_PICKUP_RADIUS:
				return true
		return false)


func collect_in_bounds(bounds: AABB) -> void:
	var candidates := drifting_pickups.duplicate()
	query_pickup_cells(bounds.grow(GIH_SIZE), candidates)
	collect_matching(candidates, func(gem: Node3D) -> bool:
		return bounds.intersects(gem.global_transform * gih_mesh.get_aabb()))


func collect_matching(candidates: Dictionary, matches: Callable) -> void:
	var collected := 0
	var completed_tiles: Array[int] = []
	for gem in candidates:
		if gem.visible and not trihs.has(gem) and matches.call(gem):
			gem.hide()
			drifting_pickups.erase(gem)
			collected += 1
			if beacon_open:
				var tile := gem.get_parent() as Node3D
				if fanny_pack_tiles.has(tile):
					var counts: Vector2i = fanny_pack_tiles[tile]
					counts.y -= 1
					if counts.y == 0:
						fanny_pack_tiles.erase(tile)
						tint_fanny_pack_tile(tile, Color("#353535"))
						completed_tiles.append(counts.x)
					else:
						fanny_pack_tiles[tile] = counts

	if collected == 0:
		return
	if beacon_open:
		golden_gihs_picked_up += collected
		golden_gihs_collected.emit(collected)
		for gift_amount in completed_tiles:
			fanny_pack_tile_completed.emit(gift_amount)
		if golden_gihs_picked_up == required_gihs:
			all_golden_gihs_collected.emit()
		return
	total += collected
	gihs_changed.emit(total)
	if total == required_gihs:
		open_beacon()


func open_beacon() -> void:
	if beacon_open:
		return
	beacon_open = true
	drifting_pickups.clear()
	for gem in pickups:
		gem.position = gem.get_meta(&"rest_position")
		var visual := gem.get_child(0) as MeshInstance3D
		visual.material_override = golden_gih_material
		visual.get_child(0).material_override = golden_glow
		gem.show()
	if fanny_pack_equipped:
		mark_fanny_pack_tiles()

	var beacon := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = BEACON_RADIUS
	mesh.bottom_radius = BEACON_RADIUS
	mesh.height = BEACON_HEIGHT
	beacon.mesh = mesh
	beacon.position = $Spawn.position + Vector3.UP * BEACON_HEIGHT * 0.5
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.albedo_color = Color(1.0, 0.84, 0.16, 0.25)
	beacon.material_override = surface
	add_child(beacon)
	beacon_opened.emit($Spawn.global_position)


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
	return beacon_crossed(world_position, world_position)


func beacon_crossed(world_from: Vector3, world_to: Vector3) -> bool:
	return beacon_open and intersects_beacon(to_local(world_from), to_local(world_to))


func intersects_beacon(from: Vector3, to: Vector3, padding := 0.0) -> bool:
	var base: Vector3 = $Spawn.position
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



func is_below_void(world_position: Vector3) -> bool:
	return to_local(world_position).y <= lowest_map_y - VOID_DEPTH


func apply_bell_visuals(wave: float, overtuned: float) -> void:
	var whitening := 1.0 - (1.0 - wave * 0.9) * (1.0 - overtuned)
	tile_material.set_shader_parameter("whitening", whitening)
	gih_material.albedo_color = Color.BLACK.lerp(Color.WHITE, whitening)
	var gold := golden_gih_color()
	golden_gih_material.albedo_color = gold.lerp(Color.WHITE, whitening)


func _process(delta: float) -> void:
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
	var surfaces := {}
	for gem in pickups:
		if randf() >= 0.8: continue
		var tile := gem.get_parent()
		if not surfaces.has(tile):
			var shapes := []
			for child in tile.get_children():
				if child is StaticBody3D: shapes.append(footprint(child))
			surfaces[tile] = shapes
		var start := to_local(gem.global_position) / TILE_FOOT
		var ray: Vector3 = LANES.pick_random()
		var distance := randf_range(0,1.5)
		for shape in surfaces[tile]:
			if absf(shape.high - (start.y - 0.60*GRID.FOOT/TILE_FOOT.y)) > 0.05: continue
			if not Geometry2D.is_point_in_polygon(horizontal(start),shape.points): continue
			var low := 0.0
			var high := distance
			for step_index in 9:
				var test := (low+high)*0.5
				var endpoint := horizontal(start+ray*(test+GIH_SIZE*0.5)/TILE_FOOT.x)
				if Geometry2D.is_point_in_polygon(endpoint,shape.points): low = test
				else: high = test
			gem.global_position += ray*low
			gem.set_meta(&"rest_position",gem.position)
			break
