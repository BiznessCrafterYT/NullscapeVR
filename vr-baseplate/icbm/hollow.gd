extends Node3D

const BREAK := preload("res://icbm/ICBMTileBreak.ogg")
const REFORMS := [preload("res://icbm/TileReform1.ogg"), preload("res://icbm/TileReform2.ogg"), preload("res://icbm/TileReform3.ogg")]
const REPAIR_SECONDS := 15.0
const COLLISION_RESOLUTION := 0.16
const MAX_DEPTH := 12
const CELL_SIZE := 16.0
var level: Node3D
var clock := 0.0
var events: Array[Vector4] = []
var pending: Array[Dictionary] = []
var cells := {}
var bounds_by_body := {}
var cached_faces := {}
var changed_bodies := {}
var event_image: Image
var hidden_gems := {}
var event_texture: ImageTexture
var dirty := false
var revision := 0
var material_revisions := {}


func setup(owner_level: Node3D) -> void:
	level = owner_level
	for tile in level.get_node("Chunks").get_children():
		index_tile(tile)


func cell(point: Vector3) -> Vector3i:
	return Vector3i((point / CELL_SIZE).floor())


func index_tile(tile: Node3D, remove := false) -> void:
	if not remove and tile.has_meta(&"collapsed"):
		return
	for body in tile.get_children():
		if not body is StaticBody3D or body.get_child_count() < 2:
			continue
		var visual := body.get_child(1) as MeshInstance3D
		if not visual or not visual.mesh or not body.get_child(0) is CollisionShape3D:
			continue
		var bounds := visual.global_transform * visual.get_aabb()
		if remove:
			cached_faces.erase(body)
			changed_bodies.erase(body)
			bounds_by_body.erase(body)
		else:
			bounds_by_body[body] = bounds
		var first := cell(bounds.position)
		var last := cell(bounds.end)
		for x in range(first.x, last.x + 1):
			for y in range(first.y, last.y + 1):
				for z in range(first.z, last.z + 1):
					var key := Vector3i(x,y,z)
					if remove:
						if cells.has(key):
							cells[key].erase(body)
							if cells[key].is_empty():
								cells.erase(key)
						continue
					if not cells.has(key):
						cells[key] = []
					cells[key].append(body)


func cue(stream: AudioStream, center: Vector3) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = stream
	voice.unit_size = 10.0
	add_child(voice)
	voice.global_position = center
	voice.finished.connect(voice.queue_free)
	voice.play()


func blast(center: Vector3, radius: float) -> void:
	var event := Vector4(center.x, center.y, center.z, radius)
	events.append(event)
	pending.append({"event": event, "at": clock + REPAIR_SECONDS})
	rebuild_region(center, radius)
	update_gems(center, radius)
	dirty = true
	cue(BREAK, center)
	sync_material(level.tile_material)


func advance(delta: float, flesh_material: ShaderMaterial) -> void:
	if not event_texture:
		return
	clock += delta
	if pending.is_empty():
		if event_texture and is_instance_valid(flesh_material):
			sync_material(flesh_material)
		return
	while not pending.is_empty() and float(pending[0].at) <= clock:
		var repair: Vector4 = pending.pop_front().event
		var center := Vector3(repair.x, repair.y, repair.z)
		dirty = true
		cue(REFORMS.pick_random(), center)
		if pending.is_empty():
			events.clear()
			for body in changed_bodies:
				if is_instance_valid(body):
					restore_body(body)
			changed_bodies.clear()
			for gem in hidden_gems.keys():
				if is_instance_valid(gem) and not gem.get_parent().has_meta(&"collapsed"):
					gem.remove_meta(&"hollow_hidden")
					gem.show()
			hidden_gems.clear()
		elif float(pending.back().at) > clock:
			# Repairs override earlier blasts even in their overlapping volume.
			# Retain a repair only while it can mask a still-live earlier cut.
			events.erase(repair)
			events.append(Vector4(repair.x, repair.y, repair.z, -repair.w))
			prune_repairs()
			rebuild_region(center, repair.w)
			update_gems(center, repair.w)
	sync_material(level.tile_material)
	if is_instance_valid(flesh_material):
		sync_material(flesh_material)


func prune_repairs() -> void:
	for i in range(events.size()-1, -1, -1):
		var mask := events[i]
		if mask.w >= 0.0:
			continue
		var needed := false
		for j in i:
			var cut := events[j]
			if cut.w > 0.0:
				var offset := Vector3(cut.x-mask.x, cut.y-mask.y, cut.z-mask.z)
				if offset.length_squared() <= (cut.w-mask.w) ** 2:
					needed = true
					break
		if not needed:
			events.remove_at(i)


func sync_material(material: ShaderMaterial) -> void:
	if dirty:
		dirty = false
		revision += 1
		if not events.is_empty():
			var grow := not event_image or event_image.get_width() < events.size()
			if grow:
				event_image = Image.create(maxi(4, nearest_po2(events.size())), 1, false, Image.FORMAT_RGBAF)
			for i in events.size():
				var e := events[i]
				event_image.set_pixel(i, 0, Color(e.x, e.y, e.z, e.w))
			if grow:
				event_texture = ImageTexture.create_from_image(event_image)
			else:
				event_texture.update(event_image)
	if material_revisions.get(material, -1) == revision:
		return
	material_revisions[material] = revision
	material.set_shader_parameter("hollow_events", event_texture)
	material.set_shader_parameter("hollow_count", events.size())


func point_cut(point: Vector3) -> bool:
	for i in range(events.size() - 1, -1, -1):
		var e := events[i]
		if point.distance_squared_to(Vector3(e.x, e.y, e.z)) <= e.w * e.w:
			return e.w > 0.0
	return false


func update_gems(center: Vector3, radius: float) -> void:
	var nearby := {}
	level.query_pickup_cells(AABB(center,Vector3.ZERO).grow(radius), nearby)
	for gem: Node3D in nearby:
		if not is_instance_valid(gem) or level.trihs.has(gem) or gem.has_meta(&"passage_gold") or gem.get_parent().has_meta(&"collapsed"):
			continue
		var rest: Vector3 = gem.get_parent().to_global(gem.get_meta(&"rest_position"))
		var cut := point_cut(rest)
		if cut and gem.visible and not hidden_gems.has(gem):
			hidden_gems[gem] = true
			gem.set_meta(&"hollow_hidden", true)
			gem.position = gem.get_meta(&"rest_position")
			level.drifting_pickups.erase(gem)
			gem.hide()
			if level.closest_gih == gem:
				level.closest_gih = null
				level.highlight.hide()
		elif not cut and hidden_gems.has(gem):
			hidden_gems.erase(gem)
			gem.remove_meta(&"hollow_hidden")
			gem.show()
	for gem in hidden_gems.keys():
		if not is_instance_valid(gem) or gem.get_parent().has_meta(&"collapsed"):
			hidden_gems.erase(gem)


func rebuild_region(center: Vector3, radius: float) -> void:
	var first := cell(center - Vector3.ONE * radius)
	var last := cell(center + Vector3.ONE * radius)
	var seen := {}
	var radius_sq := radius * radius
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			for z in range(first.z, last.z + 1):
				var key := Vector3i(x,y,z)
				if not cells.has(key):
					continue
				for body in cells[key]:
					if not is_instance_valid(body) or seen.has(body) or body.get_parent().has_meta(&"collapsed"):
						continue
					seen[body] = true
					var bounds: AABB = bounds_by_body[body]
					if center.distance_squared_to(center.clamp(bounds.position, bounds.end)) > radius_sq:
						continue
					var collision := body.get_child(0) as CollisionShape3D
					if not changed_bodies.has(body):
						changed_bodies[body] = collision.shape
					rebuild_body(body, body.get_child(1), collision, bounds)


func restore_body(body: StaticBody3D) -> void:
	if body.get_parent().has_meta(&"collapsed"):
		return
	var collision := body.get_child(0) as CollisionShape3D
	collision.shape = changed_bodies[body]
	collision.disabled = false


func rebuild_body(body: StaticBody3D, visual: MeshInstance3D, collision: CollisionShape3D, bounds: AABB) -> void:
	var local_events: Array[Vector4] = []
	var fully_cut := false
	for e in events:
		var center := Vector3(e.x, e.y, e.z)
		if center.distance_squared_to(center.clamp(bounds.position, bounds.end)) > e.w * e.w:
			continue
		# A sphere containing the farthest box corner contains every triangle.
		var farthest := (bounds.get_center() - center).abs() + bounds.size * 0.5
		fully_cut = farthest.length_squared() <= e.w * e.w
		if fully_cut:
			local_events.clear()
		if e.w > 0.0 or not local_events.is_empty():
			local_events.append(e)
	if local_events.is_empty():
		restore_body(body)
		changed_bodies.erase(body)
		return
	if fully_cut:
		collision.disabled = true
		return
	if not cached_faces.has(body):
		# Keep the cache bounded on long rounds with many scattered impacts.
		if cached_faces.size() >= 64:
			cached_faces.erase(cached_faces.keys()[0])
		cached_faces[body] = visual.global_transform * visual.mesh.get_faces()
	var original: PackedVector3Array = cached_faces[body]
	var faces := PackedVector3Array()
	for i in range(0, original.size(), 3):
		clip_triangle(original[i], original[i+1], original[i+2], local_events, faces, 0)
	if faces.is_empty():
		collision.disabled = true
		return
	faces = body.global_transform.affine_inverse() * faces
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	collision.shape = shape
	collision.disabled = false


# Classify whole triangles whenever possible; subdivide only where a sphere
# intersects a triangle. Retain a conservative, sub-16cm collision boundary.
func clip_triangle(a: Vector3, b: Vector3, c: Vector3, cuts: Array[Vector4], output: PackedVector3Array, depth: int) -> void:
	for i in range(cuts.size() - 1, -1, -1):
		var e := cuts[i]
		var center := Vector3(e.x, e.y, e.z)
		var radius_squared := e.w * e.w
		var inside_a := a.distance_squared_to(center) <= radius_squared
		var inside_b := b.distance_squared_to(center) <= radius_squared
		var inside_c := c.distance_squared_to(center) <= radius_squared
		if not (inside_a or inside_b or inside_c):
			var nearest := center.clamp(a.min(b).min(c), a.max(b).max(c))
			if nearest.distance_squared_to(center) > radius_squared:
				continue
			if closest_on_triangle(center,a,b,c).distance_squared_to(center) > radius_squared:
				continue
		if inside_a and inside_b and inside_c:
			if e.w < 0.0:
				output.append(a)
				output.append(b)
				output.append(c)
			return
		var longest := maxf(a.distance_squared_to(b), maxf(b.distance_squared_to(c), c.distance_squared_to(a)))
		if depth >= MAX_DEPTH or longest <= COLLISION_RESOLUTION ** 2:
			# Do not leave an invisible collidable sliver on a cut boundary.
			if e.w < 0.0 and not point_cut((a+b+c)/3.0):
				output.append(a)
				output.append(b)
				output.append(c)
			return
		var ab := (a+b)*0.5
		var bc := (b+c)*0.5
		var ca := (c+a)*0.5
		clip_triangle(a, ab, ca, cuts, output, depth+1)
		clip_triangle(ab, b, bc, cuts, output, depth+1)
		clip_triangle(ca, bc, c, cuts, output, depth+1)
		clip_triangle(ab, bc, ca, cuts, output, depth+1)
		return
	output.append(a)
	output.append(b)
	output.append(c)


static func closest_on_triangle(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var n := (b-a).cross(c-a)
	if n.length_squared() > 0.000000001:
		var projected := p - n * ((p-a).dot(n)/n.length_squared())
		if (b-a).cross(projected-a).dot(n) >= 0.0 and (c-b).cross(projected-b).dot(n) >= 0.0 and (a-c).cross(projected-c).dot(n) >= 0.0:
			return projected
	var best := Geometry3D.get_closest_point_to_segment(p,a,b)
	var q := Geometry3D.get_closest_point_to_segment(p,b,c)
	if q.distance_squared_to(p) < best.distance_squared_to(p):
		best = q
	q = Geometry3D.get_closest_point_to_segment(p,c,a)
	return q if q.distance_squared_to(p) < best.distance_squared_to(p) else best
