extends AnimatableBody3D

const Rules := preload("res://modpacks/registry.gd")

const LAND_ONE := preload("res://springer/Springer_-_JumpLand1.ogg")
const LAND_TWO := preload("res://springer/Springer_-_Jumpland2.ogg")
const FLASH := preload("res://springer/Springer_-_Flash.ogg")
const MOVE := preload("res://springer/Springer_-_Move.ogg")
const LOCK_ON := preload("res://springer/Springer_-_LockOn.ogg")
const SHOCKWAVE := preload("res://springer/Springer_-_Shockwaved.ogg")
const SPRINGFIRE := preload("res://springer/Springer_-_Springfire.ogg")
const RESONATING_LAND := preload("res://springer/Resonatingspringerlanding.mp3")
const JUMP_SECONDS := 2.75
const MAX_JUMP_DISTANCE := 150.0
const INSTRUMENT_SLOWDOWN := 2.25
const INSTRUMENT_IDLE := 7.0
const WAVE_RADIUS := 2.5 * 2.5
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
var horse_skipping := 0
var jump_speed := 1.0
var idle_multiplier := 1.0
var spots: Dictionary
var spot_points: Array
var tile_survives: Callable
var resonating := false
var carried_instruments: Array[Node3D] = []
var jumps := 0
var idle_time := 0.0
var flight := -1.0
var origin := Vector3.ZERO
var destination := Vector3.ZERO
var landing_tile: Node3D
var arc_height := 6.0
var segment_start := 0.0
var segment_origin := Vector3.ZERO
var marker: Node3D
var marker_material := StandardMaterial3D.new()
var waves: Array[Dictionary] = []
var infected := false
var visual := MeshInstance3D.new()
var mine_target_picker: Callable
var release_mine: Callable
var mine_target: Node3D
var trih_target_picker: Callable
var trih_target: Node3D


func _ready() -> void:
	add_to_group(&"springers")
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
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
		if idle_time >= idle_after(jumps):
			begin_jump()
		return false
	var before := flight
	flight += delta * flight_speed()
	if before < 0.12 and flight >= 0.12:
		play_at(self, MOVE, global_position)
		play_at(self, LOCK_ON, global_position)
	var t := clampf(flight / JUMP_SECONDS, 0.0, 1.0)
	var time_left := (1.0 - t) * JUMP_SECONDS / flight_speed()
	if is_instance_valid(mine_target) and not mine_target.is_queued_for_deletion():
		var moving_target := mine_landing_position(mine_target)
		if origin.distance_squared_to(moving_target) <= MAX_JUMP_DISTANCE ** 2 and tile_survives.call(landing_tile, time_left):
			destination = moving_target
		else:
			release_mine.call(mine_target)
			mine_target = null
			landing_tile = null
	if is_instance_valid(trih_target) and (trih_target.is_queued_for_deletion() or not tile_survives.call(landing_tile, time_left + idle_after(jumps))):
		trih_target = null
	if not is_instance_valid(mine_target) and not tile_survives.call(landing_tile, time_left + idle_after(jumps)):
		var replacement := choose_spot(time_left + idle_after(jumps))
		if replacement.is_finite():
			var old_progress := clampf(before / JUMP_SECONDS, 0.0, 1.0)
			segment_origin = global_position - Vector3.UP * (sin(old_progress * PI) * arc_height)
			segment_start = old_progress
			destination = replacement
			landing_tile = spots[replacement]
		else:
			# The route changed in flight and nothing safe is within range.
			flight = -1.0
			idle_time = idle_after(jumps) - 0.25
			marker.hide()
			return false
	var segment_progress := clampf(inverse_lerp(segment_start, 1.0, t), 0.0, 1.0)
	var point := segment_origin.lerp(destination, segment_progress) + Vector3.UP * (sin(t * PI) * arc_height)
	global_position = origin + (point - origin).limit_length(MAX_JUMP_DISTANCE)
	marker.global_position = destination + Vector3.UP * 0.025
	marker.scale = Vector3.ONE * lerpf(0.55, 1.55, t) * body_scale
	marker_material.albedo_color.a = lerpf(0.18, 1.0, t)
	if t < 1.0:
		return false
	global_position = destination
	marker.hide()
	flight = -1.0
	idle_time = 0.0
	var charged := springloaded and jumps % 2 == 0
	var landing_sound: AudioStream = RESONATING_LAND if resonating else (SPRINGFIRE if charged else (LAND_ONE if randf() < 0.5 else LAND_TWO))
	play_at(get_parent(), landing_sound, destination)
	emit_wave(destination, charged)
	return true


func flight_speed() -> float:
	return jump_speed if carried_instruments.is_empty() else jump_speed / INSTRUMENT_SLOWDOWN


func idle_after(jump_count: int) -> float:
	if not carried_instruments.is_empty():
		return INSTRUMENT_IDLE
	return (1.0 if (jump_count + 1) % 3 < horse_skipping else 3.0) * idle_multiplier


func instrument_position(instrument: Node3D) -> Vector3:
	var model_top := MODEL.get_aabb().end.y * MODEL_SCALE * body_scale
	return global_position + Vector3.UP * (model_top + 0.45 + 0.8 * carried_instruments.find(instrument))


func choose_spot(horizon: float) -> Vector3:
	if spot_points.is_empty():
		return Vector3.INF
	var offset := randi_range(0, spot_points.size() - 1)
	for i in spot_points.size():
		var point: Vector3 = spot_points[(offset + i) % spot_points.size()]
		if not point.is_equal_approx(origin) and point.distance_squared_to(origin) <= MAX_JUMP_DISTANCE ** 2 and tile_survives.call(spots[point], horizon):
			return point
	return Vector3.INF


func mine_landing_position(mine: Node3D) -> Vector3:
	return mine.global_position + Vector3.UP * float(mine.get_meta(&"landing_height"))


func begin_jump(allow_mine := true) -> void:
	origin = global_position
	var duration := JUMP_SECONDS / flight_speed()
	trih_target = null
	mine_target = null
	var trih_landing: Dictionary = {}
	if (jumps + 1) % 2 == 0 and trih_target_picker.is_valid():
		trih_landing = trih_target_picker.call(origin, duration + idle_after(jumps + 1))
	if not trih_landing.is_empty():
		trih_target = trih_landing.mine
		destination = trih_landing.point
		landing_tile = trih_landing.tile
	elif allow_mine and mine_target_picker.is_valid():
		mine_target = mine_target_picker.call(origin, duration)
	if is_instance_valid(trih_target):
		pass # War Horse takes priority over Seahorse on even jumps.
	elif is_instance_valid(mine_target):
		destination = mine_landing_position(mine_target)
		landing_tile = mine_target.get_meta(&"placement_tile")
	else:
		destination = choose_spot(duration + idle_after(jumps + 1))
		if not destination.is_finite():
			idle_time = idle_after(jumps) - 0.25
			return
		landing_tile = spots[destination]
	jumps += 1
	arc_height = 6.0 + origin.distance_to(destination) * 0.08
	segment_origin = origin
	segment_start = 0.0
	flight = 0.0
	marker.global_position = destination + Vector3.UP * 0.025
	marker.scale = Vector3.ONE * 0.55 * body_scale
	marker_material.albedo_color.a = 0.18
	marker.show()
	play_at(get_parent(), FLASH, origin)
	if springloaded and jumps % 2 == 0:
		emit_wave(origin, false)


func apply_flesh() -> void:
	if infected:
		return
	infected = true
	var material := StandardMaterial3D.new()
	material.albedo_texture = preload("res://flesh/red.png")
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * MODEL_SCALE * body_scale / 1.3716
	visual.material_override = material


func emit_wave(point: Vector3, charged: bool) -> void:
	if not charged:
		play_at(get_parent(), SHOCKWAVE, point)
	var maximum := WAVE_RADIUS * (1.25 if Rules.extreme else 1.0) * body_scale * (2.0 if charged else 1.0)
	var mesh := TorusMesh.new()
	mesh.outer_radius = maximum
	mesh.inner_radius = maximum * 0.86
	mesh.rings = 24
	mesh.ring_segments = 8
	var wave_mesh := MeshInstance3D.new()
	wave_mesh.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color("#ff774d") if charged else Color("#ebdaff")
	wave_mesh.material_override = material
	get_parent().add_child(wave_mesh)
	wave_mesh.global_position = point + Vector3.UP * WAVE_HEIGHT * 0.5
	wave_mesh.scale = Vector3(0.01, WAVE_HEIGHT / (maximum * 0.14), 0.01)
	waves.append({"point": point, "radius": maximum, "age": 0.0, "hit": false, "infected": infected,
		"strength": (2.0 if Rules.extreme else 1.0) * body_scale * (2.5 if charged else 1.0), "wave_mesh": wave_mesh})


func advance_waves(delta: float, probes: PackedVector3Array) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	for wave in waves.duplicate():
		wave.age += delta
		var progress := clampf(wave.age / WAVE_SECONDS, 0.0, 1.0)
		var wave_mesh: MeshInstance3D = wave.wave_mesh
		wave_mesh.scale.x = maxf(0.01, progress)
		wave_mesh.scale.z = wave_mesh.scale.x
		wave_mesh.material_override.albedo_color.a = 1.0 - progress
		if not wave.hit:
			for point in probes:
				if wave_contains(point, wave):
					wave.hit = true
					hits.append(wave)
					break
		if progress >= 1.0:
			waves.erase(wave)
			wave_mesh.queue_free()
	return hits


static func wave_contains(point: Vector3, wave: Dictionary) -> bool:
	var offset: Vector3 = point - wave.point
	var radius: float = wave.radius * clampf(wave.age / WAVE_SECONDS, 0.0, 1.0)
	return offset.y >= -0.06 and offset.y <= WAVE_HEIGHT and Vector2(offset.x, offset.z).length_squared() <= radius ** 2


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
