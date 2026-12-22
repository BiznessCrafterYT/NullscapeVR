extends Node3D

const SIZE := 6.0
const MAX_RADIUS := SIZE * 0.5
const SPAWN_INTERVAL := 0.05
const GROW_TIME := 0.25
const LIFETIME := 0.5
const POOL_SIZE := 11
const AURA_SHADER := preload("res://celestial/aura.gdshader")
var circles: Array[MeshInstance3D] = []
var ages := PackedFloat32Array()
var locations := PackedVector2Array()
var candidates: Array[Dictionary] = []
var spawn_clock := 0.0
var cursor := 0
var rng := RandomNumberGenerator.new()

func setup(image: Image, region: Rect2i, height: float) -> void:
	rng.randomize()
	var pixel_size := height / region.size.y
	var center := Vector2(region.position) + Vector2(region.size) * 0.5
	var stride := maxi(1, roundi(0.42 * height / 5.0 / pixel_size))
	# Keep the centers anchored to the actual silhouette. The six-meter
	# disc is allowed to extend up to its three-meter radius from that center.
	for y in range(region.position.y, region.end.y, stride):
		for x in range(region.position.x, region.end.x, stride):
			if image.get_pixel(x,y).a < 0.25:
				continue
			var point := (Vector2(x,y) - center) * pixel_size * Vector2(1,-1)
			var samples := PackedVector2Array()
			var weights := PackedFloat32Array()
			for sx in range(-2,3):
				for sy in range(-2,3):
					var offset := Vector2(sx, sy) * 0.40 * MAX_RADIUS
					if offset.length_squared() > MAX_RADIUS * MAX_RADIUS:
						continue
					var sample := point + offset
					var ip := Vector2i(center + sample * Vector2(1,-1) / pixel_size)
					var opacity := image.get_pixelv(ip).a if Rect2i(Vector2i.ZERO,image.get_size()).has_point(ip) else 0.0
					samples.append(sample)
					weights.append(1.0 - opacity * 0.85)
			candidates.append({point=point,samples=samples,weights=weights})
	if candidates.is_empty():
		candidates.append({point=Vector2.ZERO,samples=PackedVector2Array([Vector2.ZERO]),weights=PackedFloat32Array([1.0])})
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * SIZE
	var material := ShaderMaterial.new()
	material.shader = AURA_SHADER
	material.render_priority = -2
	for i in POOL_SIZE:
		var circle := MeshInstance3D.new()
		circle.mesh = quad
		circle.material_override = material
		circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(circle)
		circle.hide()
		circles.append(circle)
		ages.append(LIFETIME)
		locations.append(Vector2.ZERO)

func radius_at(age: float) -> float:
	return clampf(1.0 - absf(age - GROW_TIME) / GROW_TIME, 0.0, 1.0)

func choose_location() -> Vector2:
	var best := -INF
	var result := Vector2.ZERO
	for candidate in candidates:
		var score := 0.0
		for index in candidate.samples.size():
			var covered := false
			for i in circles.size():
				var radius := radius_at(ages[i]) * MAX_RADIUS
				if radius > 0.0 and candidate.samples[index].distance_squared_to(locations[i]) <= radius * radius:
					covered = true
					break
			if not covered:
				score += candidate.weights[index]
		score += rng.randf() * 0.05
		if score > best:
			best = score
			result = candidate.point
	return result

func advance(delta: float) -> void:
	# Process each emission at the correct relative age even after a slow frame.
	spawn_clock += delta
	for i in circles.size():
		ages[i] += delta
	while spawn_clock >= SPAWN_INTERVAL:
		spawn_clock -= SPAWN_INTERVAL
		var location := choose_location()
		ages[cursor] = spawn_clock
		locations[cursor] = location
		circles[cursor].position = Vector3(location.x,location.y,-0.035)
		cursor = (cursor + 1) % POOL_SIZE
	for i in circles.size():
		var radius := radius_at(ages[i])
		circles[i].visible = radius > 0.0
		circles[i].scale = Vector3.ONE * maxf(radius,0.0001)

