extends Node3D

const BREAK := preload("res://icbm/ICBMTileBreak.ogg")
const REFORMS := [preload("res://icbm/TileReform1.ogg"), preload("res://icbm/TileReform2.ogg"), preload("res://icbm/TileReform3.ogg")]
const REPAIR_SECONDS := 15.0
const COLLISION_RESOLUTION := 0.16
const MAX_DEPTH := 12
var level: Node3D
var clock := 0.0
var events: Array[Vector4] = []
var pending: Array[Dictionary] = []
var changed_bodies := {}
var hidden_gems := {}
var event_texture: ImageTexture
var dirty := false
var revision := 0
var material_revisions := {}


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
	update_gems()
	dirty = true
	cue(BREAK, center)
	sync_material(level.tile_material)


func advance(delta: float, flesh_material: ShaderMaterial) -> void:
	clock += delta
	while not pending.is_empty() and float(pending[0].at) <= clock:
		var repair: Vector4 = pending.pop_front().event
		events.append(Vector4(repair.x, repair.y, repair.z, -repair.w))
		var center := Vector3(repair.x, repair.y, repair.z)
		rebuild_region(center, repair.w)
		update_gems()
		dirty = true
		cue(REFORMS.pick_random(), center)
	if pending.is_empty() and not events.is_empty():
		events.clear()
		for body in changed_bodies.keys():
			if is_instance_valid(body):
				restore_body(body)
		changed_bodies.clear()
		update_gems()
		dirty = true
	sync_material(level.tile_material)
	if is_instance_valid(flesh_material):
		sync_material(flesh_material)


func sync_material(material: ShaderMaterial) -> void:
	if dirty:
		dirty = false
		revision += 1
		var image := Image.create(maxi(1, events.size()), 1, false, Image.FORMAT_RGBAF)
		for i in events.size():
			var e := events[i]
			image.set_pixel(i, 0, Color(e.x, e.y, e.z, e.w))
		event_texture = ImageTexture.create_from_image(image)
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


func update_gems() -> void:
	for gem: Node3D in level.pickups:
		if not is_instance_valid(gem) or gem.get_parent().has_meta(&"collapsed"):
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
	var area := AABB(center - Vector3.ONE * radius, Vector3.ONE * radius * 2.0)
	for tile in level.get_node("Chunks").get_children():
		if tile.has_meta(&"collapsed"):
			continue
		for body in tile.get_children():
			if not body is StaticBody3D or body.get_child_count() < 2:
				continue
			var visual := body.get_child(1) as MeshInstance3D
			var collision := body.get_child(0) as CollisionShape3D
			if not visual or not collision or not visual.mesh:
				continue
			var bounds: AABB = visual.global_transform * visual.get_aabb()
			if not area.intersects(bounds.grow(0.001)):
				continue
			if not changed_bodies.has(body):
				changed_bodies[body] = collision.shape
			rebuild_body(body, visual, collision, bounds)


func restore_body(body: StaticBody3D) -> void:
	if body.get_parent().has_meta(&"collapsed"):
		return
	var collision := body.get_child(0) as CollisionShape3D
	collision.shape = changed_bodies[body]
	collision.disabled = false


func rebuild_body(body: StaticBody3D, visual: MeshInstance3D, collision: CollisionShape3D, bounds: AABB) -> void:
	var local_events: Array[Vector4] = []
	for e in events:
		var center := Vector3(e.x, e.y, e.z)
		if center.distance_squared_to(center.clamp(bounds.position, bounds.end)) <= e.w * e.w:
			local_events.append(e)
	if local_events.is_empty():
		restore_body(body)
		return
	var original := visual.mesh.get_faces()
	var faces := PackedVector3Array()
	for i in range(0, original.size(), 3):
		clip_triangle(visual.to_global(original[i]), visual.to_global(original[i+1]), visual.to_global(original[i+2]), local_events, faces, 0)
	if faces.is_empty():
		collision.disabled = true
		return
	for i in faces.size():
		faces[i] = body.to_local(faces[i])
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
		var closest := closest_on_triangle(center, a, b, c)
		if closest.distance_squared_to(center) > radius_squared:
			continue
		if a.distance_squared_to(center) <= radius_squared and b.distance_squared_to(center) <= radius_squared and c.distance_squared_to(center) <= radius_squared:
			if e.w < 0.0:
				output.append_array(PackedVector3Array([a,b,c]))
			return
		var longest := maxf(a.distance_squared_to(b), maxf(b.distance_squared_to(c), c.distance_squared_to(a)))
		if depth >= MAX_DEPTH or longest <= COLLISION_RESOLUTION ** 2:
			# Do not leave an invisible collidable sliver on a cut boundary.
			if e.w < 0.0 and not point_cut((a+b+c)/3.0):
				output.append_array(PackedVector3Array([a,b,c]))
			return
		var ab := (a+b)*0.5
		var bc := (b+c)*0.5
		var ca := (c+a)*0.5
		clip_triangle(a, ab, ca, cuts, output, depth+1)
		clip_triangle(ab, b, bc, cuts, output, depth+1)
		clip_triangle(ca, bc, c, cuts, output, depth+1)
		clip_triangle(ab, bc, ca, cuts, output, depth+1)
		return
	output.append_array(PackedVector3Array([a,b,c]))


static func closest_on_triangle(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var n := (b-a).cross(c-a)
	if n.length_squared() > 0.000000001:
		var projected := p - n * ((p-a).dot(n)/n.length_squared())
		if (b-a).cross(projected-a).dot(n) >= 0.0 and (c-b).cross(projected-b).dot(n) >= 0.0 and (a-c).cross(projected-c).dot(n) >= 0.0:
			return projected
	var best := Geometry3D.get_closest_point_to_segment(p,a,b)
	for edge in [[b,c],[c,a]]:
		var q := Geometry3D.get_closest_point_to_segment(p,edge[0],edge[1])
		if q.distance_squared_to(p) < best.distance_squared_to(p):
			best = q
	return best
