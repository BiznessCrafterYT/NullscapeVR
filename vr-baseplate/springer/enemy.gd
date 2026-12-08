extends AnimatableBody3D

const LAND_ONE := preload("res://springer/Springer_-_JumpLand1.ogg")
const LAND_TWO := preload("res://springer/Springer_-_Jumpland2.ogg")
const FLASH := preload("res://springer/Springer_-_Flash.ogg")
const MOVE := preload("res://springer/Springer_-_Move.ogg")
const LOCK_ON := preload("res://springer/Springer_-_LockOn.ogg")
const SHOCKWAVE := preload("res://springer/Springer_-_Shockwaved.ogg")
const SPRINGFIRE := preload("res://springer/Springer_-_Springfire.ogg")
const JUMP_SECONDS := 2.75
const WAVE_SECONDS := 0.25
const WAVE_HEIGHT := 0.2
const MODEL := preload("res://springer/Springer.obj")
const GRID := preload("res://chunk_grid.gd")
# The widest horizontal span of the model's bottom contact surface.
const MODEL_BASE_WIDTH := 7.90
const BASE_WIDTH := 1.5 * GRID.TILE_FOOT.x
const MODEL_SCALE := BASE_WIDTH / MODEL_BASE_WIDTH

var body_scale := 1.0
var springloaded := false
var horse_skipping := false
var jump_speed := 1.0
var idle_multiplier := 1.0
var spots := PackedVector3Array()
var jumps := 0
var idle_time := 0.0
var flight := -1.0
var origin := Vector3.ZERO
var destination := Vector3.ZERO
var marker: Node3D
var marker_material := StandardMaterial3D.new()
var waves: Array[Dictionary] = []
var infected := false
var mine_target_picker: Callable
var mine_target: Node3D


func _ready() -> void:
	add_to_group(&"springers")
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	var visual := MeshInstance3D.new()
	visual.mesh = MODEL
	var model_scale := MODEL_SCALE * body_scale
	visual.scale = Vector3.ONE * model_scale
	var collider := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	var faces := MODEL.get_faces()
	for i in faces.size():
		faces[i] *= model_scale
	shape.set_faces(faces)
	shape.backface_collision = true
	collider.shape = shape
	add_child(collider)
	add_child(visual)
	marker = Node3D.new()
	get_parent().add_child(marker)
	marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker_material.albedo_color = Color(1, 0.3, 0.56, 0.2)
	for angle in [0.0, PI * 0.5]:
		var line := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.75, 0.012, 0.038)
		line.mesh = mesh
		line.rotation.y = angle
		line.material_override = marker_material
		marker.add_child(line)
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.outer_radius = 0.394
	ring_mesh.inner_radius = 0.356
	ring_mesh.rings = 32
	ring_mesh.ring_segments = 8
	ring.mesh = ring_mesh
	ring.material_override = marker_material
	marker.add_child(ring)
	marker.hide()


# Returns true only on the frame the Springer lands.
func advance(delta: float) -> bool:
	if flight < 0.0:
		idle_time += delta
		var pause := (1.0 if horse_skipping and (jumps + 1) % 3 == 0 else 3.0) * idle_multiplier
		if idle_time >= pause and not spots.is_empty():
			begin_jump()
		return false
	var before := flight
	flight += delta * jump_speed
	if before < 0.12 and flight >= 0.12:
		play_at(self, MOVE, global_position)
		play_at(self, LOCK_ON, global_position)
	var t := clampf(flight / JUMP_SECONDS, 0.0, 1.0)
	if is_instance_valid(mine_target) and not mine_target.is_queued_for_deletion():
		destination = mine_target.global_position + Vector3.UP * float(mine_target.get_meta(&"landing_height"))
		marker.global_position = destination + Vector3.UP * 0.025
	global_position = origin.lerp(destination, t) + Vector3.UP * (sin(t * PI) * 6.0)
	marker.scale = Vector3.ONE * lerpf(0.55, 1.55, t) * body_scale
	marker_material.albedo_color.a = lerpf(0.18, 1.0, t)
	if t < 1.0:
		return false
	global_position = destination
	marker.hide()
	flight = -1.0
	idle_time = 0.0
	var charged := springloaded and jumps % 2 == 0
	play_at(get_parent(), SPRINGFIRE if charged else (LAND_ONE if randf() < 0.5 else LAND_TWO), destination)
	emit_wave(destination, charged)
	return true


func begin_jump(allow_mine := true) -> void:
	jumps += 1
	origin = global_position
	var choice := randi_range(0, spots.size() - 1)
	destination = spots[choice]
	if destination.is_equal_approx(origin) and spots.size() > 1:
		destination = spots[(choice + 1) % spots.size()]
	mine_target = mine_target_picker.call(origin) if allow_mine and mine_target_picker.is_valid() else null
	if is_instance_valid(mine_target):
		destination = mine_target.global_position + Vector3.UP * float(mine_target.get_meta(&"landing_height"))
	flight = 0.0
	marker.global_position = destination + Vector3.UP * 0.025
	marker.scale = Vector3.ONE * 0.55 * body_scale
	marker_material.albedo_color.a = 0.18
	marker.show()
	play_at(get_parent(), FLASH, origin)
	if springloaded and jumps % 2 == 0:
		emit_wave(origin, false)


func emit_wave(point: Vector3, charged: bool) -> void:
	if not charged:
		play_at(get_parent(), SHOCKWAVE, point)
	var maximum := 2.5 * body_scale * (2.0 if charged else 1.0)
	var mesh := TorusMesh.new()
	mesh.outer_radius = maximum
	mesh.inner_radius = maximum * 0.86
	mesh.rings = 24
	mesh.ring_segments = 8
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color("#ff774d") if charged else Color("#ebdaff")
	visual.material_override = material
	get_parent().add_child(visual)
	visual.global_position = point + Vector3.UP * WAVE_HEIGHT * 0.5
	visual.scale = Vector3(0.01, WAVE_HEIGHT / (maximum * 0.14), 0.01)
	waves.append({"point": point, "radius": maximum, "age": 0.0, "hit": false,
		"strength": body_scale * (2.5 if charged else 1.0), "visual": visual})


func advance_waves(delta: float, probes: PackedVector3Array) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	for wave in waves.duplicate():
		wave.age += delta
		var progress := clampf(wave.age / WAVE_SECONDS, 0.0, 1.0)
		var visual: MeshInstance3D = wave.visual
		visual.scale.x = maxf(0.01, progress)
		visual.scale.z = visual.scale.x
		visual.material_override.albedo_color.a = 1.0 - progress
		if not wave.hit:
			for point in probes:
				var offset: Vector3 = point - wave.point
				if offset.y >= -0.06 and offset.y <= WAVE_HEIGHT and Vector2(offset.x, offset.z).length() <= wave.radius * progress:
					wave.hit = true
					hits.append(wave)
					break
		if progress >= 1.0:
			waves.erase(wave)
			visual.queue_free()
	return hits


func impact_contains(point: Vector3) -> bool:
	var offset := point - global_position
	return offset.y >= -0.08 and offset.y <= 0.30 * body_scale and Vector2(offset.x, offset.z).length() <= BASE_WIDTH * 0.5 * body_scale


static func play_at(level: Node3D, clip: AudioStream, point: Vector3) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = clip
	voice.unit_size = 7.0
	voice.max_distance = 60.0
	level.add_child(voice)
	voice.global_position = point
	voice.finished.connect(voice.queue_free)
	voice.play()
