extends Node3D

const HALF_WIDTH := 0.05
const GRIP_REACH := 0.05
const RING_MULTIPLIER := 1.015
const MOUNT_SECONDS := 0.22
const CELL := 2.0
const TERRAIN_CELL := 10.0

class Rail:
	var serial: int
	var bar_start: int
	var bar_end: int
	var ring_start: int
	var ring_end: int
	var curve: Curve3D
	var length: float
	var spacing: float
	var last_ring: int

	func frame(distance: float) -> Basis:
		return Basis.looking_at(tangent(distance))

	func tangent(distance: float) -> Vector3:
		return (curve.sample_baked(minf(length, distance + 0.05)) -
			curve.sample_baked(maxf(0.0, distance - 0.05))).normalized()

var rails: Array[Rail] = []
var bar_batch: MultiMesh
var ring_batch: MultiMesh
var segments := {}
var terrain := {}
var riding: Rail
var active_hand := -1
var distance := 0.0
var speed := 0.0
var hand_sample_valid := false
var previous_hand_local := Vector3.ZERO
var hand_velocity := Vector3.ZERO
var mount_elapsed := 0.0
var mount_offset := Vector3.ZERO
var regrab_blocked := [false, false]


func populate(level: int, chunks: Node3D) -> void:
	if level < 10:
		return
	var anchors := PackedVector3Array()
	for tile in chunks.get_children():
		var bounds := AABB()
		var has_surface := false
		for body in tile.get_children():
			if body is not StaticBody3D:
				continue
			var visual := body.get_child(1) as MeshInstance3D
			var box: AABB = visual.global_transform * visual.get_aabb()
			bounds = bounds.merge(box) if has_surface else box
			has_surface = true
		if not has_surface:
			continue
		var center := bounds.get_center()
		center.y = bounds.end.y
		anchors.append(center)
		var first := terrain_cell(bounds.position)
		var last := terrain_cell(bounds.end)
		for x in range(first.x - 1, last.x + 2):
			for z in range(first.y - 1, last.y + 2):
				var key := Vector2i(x, z)
				if not terrain.has(key):
					terrain[key] = []
				terrain[key].append(bounds)
	if anchors.is_empty():
		return
	var bars: Array[Transform3D] = []
	var rings: Array[Transform3D] = []
	var anchors_order := range(anchors.size())
	anchors_order.shuffle()
	for i in level:
		var anchor := anchors[anchors_order[i % anchors_order.size()]]
		var rail := generate_rail(anchor, level)
		rail.serial = i
		rail.bar_start = bars.size()
		rail.ring_start = rings.size()
		rails.append(rail)
		var previous := rail.curve.sample_baked(0.0)
		for segment in ceili(rail.length / 0.25):
			var start := segment * 0.25
			var finish := minf(start + 0.25, rail.length)
			var next := rail.curve.sample_baked(finish)
			var midpoint := previous.lerp(next, 0.5)
			var basis := Basis.looking_at((next - previous).normalized())
			bars.append(Transform3D(basis.scaled_local(Vector3(0.1, 0.1, previous.distance_to(next) + 0.012)), midpoint))
			index_segment(rail, start, finish, previous, next)
			previous = next
		for ring_index in range(1, rail.last_ring + 1):
			var at := ring_index * rail.spacing
			var point := rail.curve.sample_baked(at)
			var frame := rail.frame(at)
			for side in [-1.0, 1.0]:
				rings.append(Transform3D(frame.scaled_local(Vector3(0.25, 0.016, 0.018)), point + frame.y * side * 0.117))
				rings.append(Transform3D(frame.scaled_local(Vector3(0.016, 0.218, 0.018)), point + frame.x * side * 0.117))
		rail.bar_end = bars.size()
		rail.ring_end = rings.size()
	bar_batch = add_batch(bars, Color("#070707"))
	ring_batch = add_batch(rings, Color.WHITE)
	terrain.clear()


func terrain_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / TERRAIN_CELL), floori(p.z / TERRAIN_CELL))


func generate_rail(anchor: Vector3, level: int) -> Rail:
	var rail := Rail.new()
	rail.curve = Curve3D.new()
	rail.curve.bake_interval = 0.20
	rail.spacing = randf_range(0.4, 0.6)
	var heading := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var right := heading.cross(Vector3.UP)
	var count := randi_range(3, 6)
	var points := PackedVector3Array()
	var intended_length := lerpf(10.0, level * 4.0, randf() ** 2.0)
	for i in count:
		var weight := float(i) / (count - 1)
		var side := right * randf_range(-0.18, 0.18) * intended_length if i > 0 and i < count - 1 else Vector3.ZERO
		points.append(heading * intended_length * (weight - 0.5) + side)
	var smoothness := randf_range(0.08, 0.30)
	for i in count:
		var tangent := (points[mini(i + 1, count - 1)] - points[maxi(i - 1, 0)]) * smoothness
		rail.curve.add_point(points[i], -tangent, tangent)
	var scale_factor := intended_length / rail.curve.get_baked_length()
	for i in count:
		rail.curve.set_point_position(i, anchor + points[i] * scale_factor)
		rail.curve.set_point_in(i, rail.curve.get_point_in(i) * scale_factor)
		rail.curve.set_point_out(i, rail.curve.get_point_out(i) * scale_factor)
	var height := anchor.y
	for point in rail.curve.get_baked_points():
		for bounds: AABB in terrain.get(terrain_cell(point), []):
			var nearest := Vector2(clampf(point.x, bounds.position.x, bounds.end.x), clampf(point.z, bounds.position.z, bounds.end.z))
			if nearest.distance_squared_to(Vector2(point.x, point.z)) <= 4.0:
				height = maxf(height, bounds.end.y)
	var lift := Vector3.UP * (height + 5.0 + HALF_WIDTH - anchor.y)
	for i in count:
		rail.curve.set_point_position(i, rail.curve.get_point_position(i) + lift)
	rail.length = rail.curve.get_baked_length()
	rail.last_ring = floori(rail.length / rail.spacing)
	return rail


func index_segment(rail: Rail, start: float, finish: float, a: Vector3, b: Vector3) -> void:
	var padding := Vector3.ONE * (HALF_WIDTH + GRIP_REACH)
	var first := Vector3i(((a.min(b) - padding) / CELL).floor())
	var last := Vector3i(((a.max(b) + padding) / CELL).floor())
	var entry := [rail, start, finish, a, b]
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			for z in range(first.z, last.z + 1):
				var key := Vector3i(x, y, z)
				if not segments.has(key):
					segments[key] = []
				segments[key].append(entry)


func add_batch(transforms: Array[Transform3D], color: Color) -> MultiMesh:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var box := BoxMesh.new()
	box.material = material
	box.size = Vector3.ONE
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = box
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i, transforms[i])
	var visual := MultiMeshInstance3D.new()
	visual.multimesh = batch
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	return batch


func overlaps_sphere(rail: Rail, point: Vector3, radius: float) -> bool:
	var points := rail.curve.get_baked_points()
	for i in range(1, points.size()):
		if point.distance_squared_to(Geometry3D.get_closest_point_to_segment(point, points[i - 1], points[i])) <= (radius + 0.125) ** 2:
			return true
	return false


func consume_rail(rail: Rail) -> void:
	if riding == rail:
		detach()
	rails.erase(rail)
	for key in segments.keys():
		segments[key] = segments[key].filter(func(entry): return entry[0] != rail)
		if segments[key].is_empty():
			segments.erase(key)
	for i in range(rail.bar_start, rail.bar_end):
		bar_batch.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.000001), Vector3.ZERO))
	for i in range(rail.ring_start, rail.ring_end):
		ring_batch.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.000001), Vector3.ZERO))


func is_near_rail(point: Vector3) -> bool:
	return not nearest_segment(point).is_empty()


func nearest_segment(point: Vector3) -> Array:
	var best := INF
	var nearest_rail: Rail
	var nearest_distance := 0.0
	for entry in segments.get(Vector3i((point / CELL).floor()), []):
		var a: Vector3 = entry[3]
		var b: Vector3 = entry[4]
		var closest := Geometry3D.get_closest_point_to_segment(point, a, b)
		var frame := Basis.looking_at((b - a).normalized())
		var local := frame.transposed() * (point - closest)
		var edge := Vector3(maxf(absf(local.x) - HALF_WIDTH, 0.0), maxf(absf(local.y) - HALF_WIDTH, 0.0), local.z)
		var separation := point.distance_squared_to(closest)
		if edge.length_squared() <= GRIP_REACH ** 2 and separation < best:
			best = separation
			nearest_rail = entry[0]
			nearest_distance = lerpf(entry[1], entry[2], a.distance_to(closest) / a.distance_to(b))
	return [nearest_rail, nearest_distance] if nearest_rail else []


var hand_anchor := Vector3.ZERO
var jump_gripped := false
var auto_grab_delay := 0.0


func try_grab(hand: int, point: Vector3, velocity: Vector3, grab_pressed: bool) -> bool:
	if not grab_pressed and (regrab_blocked[hand] or not is_zero_approx(auto_grab_delay)):
		return false
	var nearest := nearest_segment(point)
	if nearest.is_empty():
		return false
	auto_grab_delay = 0.0
	regrab_blocked[hand] = false
	riding = nearest[0]
	active_hand = hand
	jump_gripped = false
	distance = nearest[1]
	hand_anchor = point
	speed = velocity.dot(riding.tangent(distance))
	if is_zero_approx(speed):
		speed = 0.05 if randf() < 0.5 else -0.05
	mount_elapsed = 0.0
	hand_sample_valid = false
	hand_velocity = Vector3.ZERO
	return true


func advance(delta: float, rig: CharacterBody3D, hand_position: Vector3) -> void:
	var direction := signf(speed)
	if mount_elapsed == 0.0:
		mount_offset = hand_position - riding.curve.sample_baked(distance)
	mount_elapsed = minf(mount_elapsed + delta, MOUNT_SECONDS)
	var mount_weight := mount_elapsed / MOUNT_SECONDS
	var ring := floori(distance / riding.spacing + 0.0001) + 1 if direction > 0.0 else ceili(distance / riding.spacing - 0.0001) - 1
	var end := riding.length if direction > 0.0 else 0.0
	while ring >= 1 and ring <= riding.last_ring:
		var target := ring * riding.spacing
		var travel_time := absf(target - distance) / absf(speed)
		if travel_time > delta:
			break
		distance = target
		delta -= travel_time
		speed *= RING_MULTIPLIER
		ring += int(direction)
	distance = clampf(distance + speed * delta, 0.0, riding.length)
	var tangent := riding.tangent(distance)
	var point := riding.curve.sample_baked(distance)
	if mount_weight < 1.0:
		# Ease the hand onto the rail without carrying across-rail momentum.
		point += mount_offset * (1.0 - smoothstep(0.0, 1.0, mount_weight))
	hand_anchor = point
	rig.velocity = tangent * speed
	var collision := rig.move_and_collide(point - hand_position)
	if collision or is_equal_approx(distance, end):
		detach()


func detach(grip_release := false) -> void:
	auto_grab_delay = 1.0 if grip_release else 0.0
	if active_hand >= 0:
		# Manual releases use a timed lockout instead of requiring a new overlap.
		regrab_blocked[active_hand] = not grip_release
	active_hand = -1
	riding = null

func sample_hand_motion(local: Vector3, tracking_basis: Basis, delta: float) -> void:
	if hand_sample_valid:
		var measured := tracking_basis * ((local - previous_hand_local) / delta)
		hand_velocity = hand_velocity.lerp(measured, 1.0 - exp(-delta * 35.0))
	previous_hand_local = local
	hand_sample_valid = true


func launch_velocity() -> Vector3:
	return riding.tangent(distance) * speed + release_impulse()


func release_impulse() -> Vector3:
	# Pushing the held hand down or back adds the opposite velocity to the rider.
	return (-hand_velocity).limit_length(8.0)

