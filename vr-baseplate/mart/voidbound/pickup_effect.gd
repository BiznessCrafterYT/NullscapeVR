extends RefCounted

const GROWTH_PER_PICKUP := 0.005
const FAR_SPEED := 2.0
const NEAR_SPEED := 5.0
const NEAR_GAP := 0.5

static func in_range(center: Vector3, radius: float, point: Vector3) -> bool:
	return radius > 0.0 and center.distance_squared_to(point) <= (radius * 4.0) ** 2

static func advance(center: Vector3, radius: float, point: Vector3, delta: float) -> Vector3:
	if not in_range(center, radius, point):
		return point
	var gap := center.distance_to(point) - radius
	if gap <= 0.0:
		return point
	# Spend only the time needed to cross the 0.5m threshold at 2m/s,
	# then use the remaining frame time at 5m/s.
	var slow_distance := minf(maxf(0.0, gap - NEAR_GAP), FAR_SPEED * delta)
	var fast_time := maxf(0.0, delta - slow_distance / FAR_SPEED)
	return point.move_toward(center, minf(gap, slow_distance + NEAR_SPEED * fast_time))

static func music_gain(distance: float, gravity_radius: float) -> float:
	if gravity_radius <= 0.0:
		return 1.0
	return lerpf(0.2, 1.0, clampf(distance / gravity_radius, 0.0, 1.0))

static func fanny_after_eaten(counts: Vector2i) -> Vector2i:
	# Both eligible bonus count and remaining completion count decrease.
	return Vector2i(maxi(0, counts.x - 1), maxi(0, counts.y - 1))
