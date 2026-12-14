extends Node3D

const Rules := preload("res://modpacks/registry.gd")

const RADIUS:= 0.3
const WARNING_FRAMES:= [preload("res://husk/warning0.png"), preload("res://husk/warning1.png")]
var spacing:= 1.2
var base_height:= 0.55
var height_scale:= 1.0
var express:= false
var loop_stream: AudioStream
var clock:= 0.0
var moving:= false
var initialized:= false
var initial:= PackedVector3Array()
var timestamps: Array[float] = []
var pairs: Array[PackedVector3Array] = []
var bodies: Array[MeshInstance3D] = []
var links: Array[MeshInstance3D] = []
var warnings: Array[Sprite3D] = []
var starts: Array[float] = []
var dark:= StandardMaterial3D.new()
const DESTROYER_INTERVAL := 8.0
const DESTROYER_LOCK := 1.0
const DESTROYER_SPEED := 4.0
const DESTROYER_RADIUS := 0.06
const DESTROYER_LASER := preload("res://husk/Husk_Destroyer_Laser.ogg")
const DESTROYER_PROJECTILE := preload("res://husk/Husk_Destroyer_Projectile.ogg")
const DESTROYER_COLLIDE := preload("res://husk/Husk_Destroyer_Collide.ogg")
var destroyer_enabled := false
var destroyer_next := 8.0
var destroyer_locks: Array[Dictionary] = []
var destroyer_shots: Array[Dictionary] = []
var destroyer_shape := SphereShape3D.new()
var destroyer_mesh := SphereMesh.new()
var destroyer_red := StandardMaterial3D.new()
var destroyer_black := StandardMaterial3D.new()

func _ready() -> void :
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color.BLACK
	destroyer_red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	destroyer_red.albedo_color = Color.RED
	destroyer_shape.radius = DESTROYER_RADIUS
	destroyer_mesh.radius = DESTROYER_RADIUS
	destroyer_mesh.height = 2.0 * DESTROYER_RADIUS
	destroyer_black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	destroyer_black.albedo_color = Color.BLACK
	destroyer_mesh.material = destroyer_black

func capsule() -> MeshInstance3D:
	var visual:= MeshInstance3D.new()
	var mesh:= CapsuleMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2
	mesh.radial_segments = 12
	mesh.rings = 4
	visual.mesh = mesh
	visual.material_override = dark
	add_child(visual)
	visual.hide()
	return visual

func oval() -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	visual.mesh = mesh
	visual.material_override = dark
	add_child(visual)
	visual.hide()
	return visual


func oval_body(visual: MeshInstance3D, a: Vector3, b: Vector3, probes: PackedVector3Array, contacts: Dictionary) -> bool:
	var mid := (a + b) * 0.5
	var span := b - a
	# Keep the transform invertible even when the hands coincide.
	var diameter := maxf(span.length(), 0.001)
	var axis := span.normalized() if span.length_squared() > 1e-12 else Vector3.UP
	var radii := Vector3(diameter * 0.25, diameter * 0.5, diameter * 0.25)
	var orientation := Basis(Quaternion(Vector3.UP, axis))
	var shape_basis := (orientation * Basis.from_scale(radii)).scaled(Vector3(1.0, height_scale, 1.0))
	var pose := Transform3D(shape_basis, mid)
	visual.global_transform = pose
	visual.show()
	var to_unit_sphere := pose.affine_inverse()
	var hit := false
	for i in probes.size():
		if (to_unit_sphere * probes[i]).length_squared() <= 1.0:
			contacts[i] = Vector3.ZERO
			hit = true
	return hit


var partners: Array[MeshInstance3D] = []


func add_husk() -> void :
	var start:= 3.5 + spacing * (bodies.size() + 1)
	if not starts.is_empty():
		start = maxf(start, starts.back() + spacing)
	starts.append(maxf(start, clock + spacing))
	bodies.append(oval())
	if Rules.extreme:
		partners.append(oval())
	if express and bodies.size() > 1:
		links.append(capsule())
	var sign:= Sprite3D.new()
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.pixel_size = 0.002
	sign.texture = WARNING_FRAMES[0]
	sign.hide()
	add_child(sign)
	warnings.append(sign)

func pair_at(t: float) -> PackedVector3Array:
	var hi:= clampi(timestamps.bsearch(t), 0, timestamps.size() - 1)
	var lo:= maxi(0, hi - 1)
	var weight:= clampf((t - timestamps[lo]) / maxf(1e-06, timestamps[hi] - timestamps[lo]), 0, 1)
	return PackedVector3Array([pairs[lo][0].lerp(pairs[hi][0], weight), pairs[lo][1].lerp(pairs[hi][1], weight)])

func segment(visual: MeshInstance3D, a: Vector3, b: Vector3, probes: PackedVector3Array, contacts: Dictionary = {}) -> bool:

	var stretch:= Vector3(1, base_height * height_scale / (2.0 * RADIUS), 1)
	var mid:= (a + b) * 0.5
	var half:= (b - a) * 0.5 / stretch
	var axis:= half.normalized() if half.length_squared() > 1e-06 else Vector3.UP
	var mesh:= visual.mesh as CapsuleMesh
	mesh.height = half.length() * 2.0 + RADIUS * 2.0
	visual.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, axis)).scaled(stretch), mid)
	visual.show()
	var hit := false
	for i in probes.size():
		var local := (probes[i] - mid) / stretch
		var nearest:= axis * clampf(local.dot(axis), - half.length(), half.length())
		if local.distance_squared_to(nearest) <= RADIUS * RADIUS:
			contacts[i] = Vector3.ZERO
			hit = true
	return hit

func sound(at: Node3D, stream: AudioStream, looping: bool) -> void :
	var audio:= AudioStreamPlayer3D.new()
	audio.stream = stream
	audio.volume_db = -12
	at.add_child(audio)
	if not looping:
		audio.finished.connect(audio.queue_free)
	audio.play()

func advance(delta: float, head: Vector3, left: Vector3, right: Vector3, probes: PackedVector3Array, contacts: Dictionary = {}) -> bool:
	if not initialized:
		initial = PackedVector3Array([head, left, right])
		initialized = true
	if not moving:
		moving = head.distance_to(initial[0]) > 0.015 or left.distance_to(initial[1]) > 0.015 or right.distance_to(initial[2]) > 0.015
		if not moving:
			return false
	clock += delta
	timestamps.append(clock)
	pairs.append(PackedVector3Array([left, right]))
	var cutoff:= timestamps.bsearch(clock - spacing * bodies.size() - spacing)
	if cutoff > 256:
		timestamps = timestamps.slice(cutoff - 1)
		pairs = pairs.slice(cutoff - 1)
	var hit:= false
	var previous:= Vector3.ZERO
	for i in bodies.size():
		var body:= bodies[i]
		var warning:= warnings[i]
		if clock < starts[i] - spacing:
			continue
		var pair:= pair_at(maxf(starts[i], clock) - spacing * (i + 1))
		var midpoint:= (pair[0] + pair[1]) * 0.5
		if clock < starts[i]:
			if not warning.visible:
				warning.global_position = midpoint
				warning.show()
				sound(warning, preload("res://husk/Husk_Spawn.ogg"), false)
			warning.texture = WARNING_FRAMES[int(clock * 4) % 2]
			continue
		if not body.visible:
			warning.hide()
			sound(body, loop_stream, true)
		hit = oval_body(body, pair[0], pair[1], probes, contacts) or hit
		if i < partners.size():
			var span := pair[1] - pair[0]
			var side := Vector3(span.x, 0, span.z).normalized()
			if side.is_zero_approx():
				side = Vector3.RIGHT
			var offset := side * span.length() * 0.85
			hit = oval_body(partners[i], pair[0] + offset, pair[1] + offset, probes, contacts) or hit
		if express and i > 0:
			hit = segment(links[i - 1], previous, midpoint, probes, contacts) or hit
		previous = midpoint
	if destroyer_enabled:
		hit = advance_destroyer(delta, head, probes, contacts) or hit
	return hit


func destroyer_sound(stream: AudioStream, point: Vector3) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = stream
	voice.unit_size = 7.0
	add_child(voice)
	voice.top_level = true
	voice.global_position = point
	voice.finished.connect(voice.queue_free)
	voice.play()


func advance_destroyer(delta: float, aim: Vector3, probes: PackedVector3Array, contacts: Dictionary) -> bool:
	var space := get_world_3d().direct_space_state
	var hit := false
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = destroyer_shape
	query.collision_mask = 1
	for i in range(destroyer_shots.size() - 1, -1, -1):
		var shot := destroyer_shots[i]
		var bullet := shot.body as MeshInstance3D
		var start := bullet.global_position
		var motion: Vector3 = shot.velocity * minf(delta, shot.time)
		query.transform = Transform3D(Basis.IDENTITY, start)
		query.motion = Vector3.ZERO
		var inside := not space.intersect_shape(query, 1).is_empty()
		query.motion = motion
		var sweep := space.cast_motion(query) if not inside else PackedFloat32Array([0.0, 0.0])
		var fraction := sweep[0] if sweep.size() >= 2 else 1.0
		var finish := start + motion * fraction
		var touched := false
		if not inside:
			for j in probes.size():
				var point := probes[j]
				var closest := Geometry3D.get_closest_point_to_segment(point, start, finish)
				if point.distance_squared_to(closest) <= DESTROYER_RADIUS ** 2:
					if closest.is_equal_approx(point) or space.intersect_ray(PhysicsRayQueryParameters3D.create(closest, point, 1)).is_empty():
						contacts[j] = shot.velocity
						touched = true
		hit = hit or touched
		shot.time -= delta
		if touched or fraction < 1.0 or shot.time <= 0.0:
			if touched or fraction < 1.0:
				destroyer_sound(DESTROYER_COLLIDE, finish)
			bullet.queue_free()
			destroyer_shots.remove_at(i)
		else:
			bullet.global_position = finish
	for i in range(destroyer_locks.size() - 1, -1, -1):
		var lock := destroyer_locks[i]
		var body := lock.body as MeshInstance3D
		var line := lock.line as MeshInstance3D
		var start := body.global_position
		var target: Vector3 = lock.target
		var endpoint := target
		var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(start, target, 1))
		if not wall.is_empty():
			endpoint = wall.position
		var mesh := ImmediateMesh.new()
		mesh.surface_begin(Mesh.PRIMITIVE_LINES, destroyer_red)
		mesh.surface_add_vertex(start)
		mesh.surface_add_vertex(endpoint)
		mesh.surface_end()
		line.mesh = mesh
		lock.time -= delta
		if lock.time <= 0.0:
			var direction := start.direction_to(target)
			if not direction.is_zero_approx():
				spawn_destroyer_shot(start, direction)
			line.queue_free()
			destroyer_locks.remove_at(i)
	if clock >= destroyer_next:
		destroyer_next = clock + DESTROYER_INTERVAL
		var nearest := bodies.filter(func(body): return body.visible)
		nearest.sort_custom(func(a, b): return a.global_position.distance_squared_to(aim) < b.global_position.distance_squared_to(aim))
		for body in nearest.slice(0, 20):
			var line := MeshInstance3D.new()
			add_child(line)
			line.top_level = true
			line.global_transform = Transform3D.IDENTITY
			destroyer_locks.append({"body": body, "line": line, "target": aim, "time": DESTROYER_LOCK})
	return hit


func spawn_destroyer_shot(start: Vector3, direction: Vector3) -> void:
	destroyer_sound(DESTROYER_LASER, start)
	var bullet := MeshInstance3D.new()
	bullet.mesh = destroyer_mesh
	bullet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bullet)
	bullet.top_level = true
	bullet.global_position = start
	var voice := AudioStreamPlayer3D.new()
	var loop := DESTROYER_PROJECTILE.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	voice.stream = loop
	voice.unit_size = 7.0
	bullet.add_child(voice)
	voice.play()
	destroyer_shots.append({"body": bullet, "velocity": direction * DESTROYER_SPEED, "time": 4.0})
