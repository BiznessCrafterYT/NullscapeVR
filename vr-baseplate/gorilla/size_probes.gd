extends RefCounted

# Keep old point probes at 1x; resized players also test their physical surfaces.
static func surface_points(center: Vector3, radius: float, include_y := true) -> PackedVector3Array:
	var points := PackedVector3Array([center])
	for direction in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		points.append(center + direction * radius)
	if include_y:
		points.append(center + Vector3.UP * radius)
		points.append(center + Vector3.DOWN * radius)
	return points

static func body(points: PackedVector3Array, size: float, depth: float) -> PackedVector3Array:
	if is_equal_approx(size, 1.0):
		return points.duplicate()
	var result := points.duplicate()
	var radius := minf(0.15 * size, (depth + 0.05 * size) * 0.5)
	# Samples at the axis and at both ends of the actual capsule.
	var bottom := points[2] + Vector3.UP * radius
	var top := points[0] + Vector3.UP * (0.05 * size - radius)
	for center in [bottom, points[1], top]:
		var samples := surface_points(center, radius, false)
		result.append_array(samples)
	return result

static func hand(point: Vector3, size: float) -> PackedVector3Array:
	return PackedVector3Array([point]) if is_equal_approx(size, 1.0) else surface_points(point, 0.05 * size)
