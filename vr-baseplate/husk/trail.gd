extends Node3D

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

func _ready() -> void :
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color.BLACK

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


func add_husk() -> void :
	var start:= 3.5 + spacing * (bodies.size() + 1)
	if not starts.is_empty():
		start = maxf(start, starts.back() + spacing)
	starts.append(maxf(start, clock + spacing))
	bodies.append(oval())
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
		if express and i > 0:
			hit = segment(links[i - 1], previous, midpoint, probes, contacts) or hit
		previous = midpoint
	return hit
