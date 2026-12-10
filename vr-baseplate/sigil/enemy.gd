extends Node3D

signal heat_wave_fired(origin: Vector3, target: Vector3)

const FIRST_LEVEL := 20
const SHOP_CAP := 1
const STACK_CAP := 2
const REPOSITION_RADIUS := 25.0
const DASH_SPEED := 20.0
const MIN_TURN_SPEED := deg_to_rad(10.0)
const TURN_SPEED_PER_METER := deg_to_rad(1.0)
const CHARGE_SECONDS := 3.0
const FIRE_SECONDS := 3.0
const BEAM_RADIUS := 1.0
const GOLD := Color("#ffe337")
const BLUE := Color("#42adff")
const ART := preload("res://sigil/sigil.png")
const ALT_ART := preload("res://sigil/sigil_alt.png")
const AMBIENCE := preload("res://sigil/Sigil_Ambience.ogg")
const REPOSITION := preload("res://sigil/Sigil_Reposition.ogg")
const WARNING := preload("res://sigil/Sigil_Warning.ogg")
const CHARGE := preload("res://sigil/Sigil_Laser_Charge.ogg")
const FIRE := preload("res://sigil/Sigil_Laser_Firing.ogg")
const GLYPHS := preload("res://sigil/glyph_orbit.gd")

enum Phase { IDLE, DASH, CHARGING, FIRING }

var alternate_colors := false
var beam_radius := BEAM_RADIUS
var sagittarius := false
var phase := Phase.IDLE
var remaining := 0.0
var destination := Vector3.ZERO
var direction := Vector3.FORWARD
var beam_length := 50.0
var sprite := Sprite3D.new()
var beam := Node3D.new()
var beam_core := StandardMaterial3D.new()
var beam_halo := StandardMaterial3D.new()
var orbit := GLYPHS.new()
var attack_audio: AudioStreamPlayer3D
var warning_audio: AudioStreamPlayer3D
var clearance := SphereShape3D.new()


func _ready() -> void:
	sprite.pixel_size = 0.017
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(sprite)
	clearance.radius = 0.6

	add_child(beam)
	add_beam_mesh(beam_radius * 0.72, beam_core)
	add_beam_mesh(beam_radius, beam_halo)
	beam_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.hide()
	add_child(orbit)
	apply_colors(alternate_colors)
	attack_audio = make_voice(0.0)
	warning_audio = make_voice(0.0)
	var ambient := AMBIENCE.duplicate() as AudioStreamOggVorbis
	ambient.loop = true
	var voice := make_voice(-9.0)
	voice.stream = ambient
	voice.play()
	remaining = randf_range(1.0, 2.5)


func apply_colors(enabled: bool) -> void:
	alternate_colors = enabled
	sprite.texture = ALT_ART if enabled else ART
	var color := BLUE if enabled else GOLD
	beam_core.albedo_color = color
	beam_halo.albedo_color = Color(color, 0.28)
	orbit.tint = color


func set_beam_radius(radius: float) -> void:
	if is_equal_approx(radius, beam_radius):
		return
	beam_radius = radius
	for i in beam.get_child_count():
		var cylinder := beam.get_child(i).mesh as CylinderMesh
		var width := radius * 0.72 if i == 0 else radius
		cylinder.top_radius = width
		cylinder.bottom_radius = width


func add_beam_mesh(radius: float, material: StandardMaterial3D) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = 1.0
	cylinder.radial_segments = 16
	cylinder.rings = 0
	var visual := MeshInstance3D.new()
	visual.mesh = cylinder
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.rotate_x(PI * 0.5)
	visual.position.z = -0.5
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.add_child(visual)


func advance(delta: float, target: Vector3, player_right: Vector3,
		probes: PackedVector3Array, contacts: Dictionary) -> void:
	while delta > 0.0:
		var step := minf(delta, remaining)
		remaining -= step
		delta -= step
		match phase:
			Phase.DASH:
				global_position = global_position.move_toward(destination, DASH_SPEED * step)
			Phase.CHARGING, Phase.FIRING:
				beam_length = maxf(50.0, 2.0 * global_position.distance_to(target))
				var previous := direction
				var target_offset := target - global_position
				var turn_speed := tracking_speed(target_offset, probes)
				direction = turn_toward(previous, target_offset, turn_speed * step)
				if phase == Phase.CHARGING:
					orbit.advance(step, target)
				else:
					for i in probes.size():
						if swept_beam_hits(probes[i] - global_position, previous, direction):
							contacts[i] = direction
		if remaining > 0.0:
			break
		match phase:
			Phase.IDLE:
				begin_dash(target, player_right)
			Phase.DASH:
				begin_charge(target)
			Phase.CHARGING:
				orbit.finish()
				warning_audio.stop()
				attack_audio.stream = FIRE
				attack_audio.play()
				beam.show()
				phase = Phase.FIRING
				remaining = FIRE_SECONDS
			Phase.FIRING:
				beam.hide()
				attack_audio.stop()
				phase = Phase.IDLE
				remaining = randf_range(12.0, 18.0)
				if sagittarius:
					heat_wave_fired.emit(global_position, target)
	update_beam()


func begin_dash(target: Vector3, player_right: Vector3) -> void:
	var side := Vector3(player_right.x, 0.0, player_right.z).normalized()
	if side.is_zero_approx():
		side = Vector3.RIGHT
	side *= -1.0 if randf() < 0.5 else 1.0
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = clearance
	query.collision_mask = 1
	for sign_value: float in [1.0, -1.0]:
		for attempt in 8:
			var offset := (side * sign_value).rotated(Vector3.UP, randf_range(-0.7, 0.7))
			offset = (offset + Vector3.UP * randf_range(0.13, 0.42)).normalized()
			var radius := lerpf(REPOSITION_RADIUS, 15.0, attempt / 7.0)
			var candidate := target + offset * radius
			var travel := candidate - global_position
			if travel.length_squared() < 1.0:
				continue
			query.transform = Transform3D(Basis.IDENTITY, candidate)
			if not space.intersect_shape(query, 1).is_empty():
				continue
			query.transform.origin = global_position
			query.motion = travel
			if space.cast_motion(query)[0] < 1.0:
				continue
			destination = candidate
			phase = Phase.DASH
			remaining = travel.length() / DASH_SPEED
			attack_audio.stream = REPOSITION
			attack_audio.play()
			return
	# Retry if neither flank has a clear approach from this position.
	remaining = 0.5


func begin_charge(target: Vector3) -> void:
	global_position = destination
	var aim := global_position.direction_to(target)
	if not aim.is_zero_approx():
		direction = aim
	orbit.begin(target)
	warning_audio.stream = WARNING
	warning_audio.play()
	attack_audio.stream = CHARGE
	attack_audio.play()
	phase = Phase.CHARGING
	remaining = CHARGE_SECONDS


func update_beam() -> void:
	var up := Vector3.UP if absf(direction.y) < 0.99 else Vector3.RIGHT
	beam.basis = Basis.looking_at(direction, up).scaled_local(Vector3(1.0, 1.0, beam_length))


func tracking_speed(target_offset: Vector3, probes: PackedVector3Array) -> float:
	var distance_squared := beam_distance_squared(target_offset, direction)
	for probe in probes:
		distance_squared = minf(distance_squared, beam_distance_squared(probe - global_position, direction))
	var gap := maxf(0.0, sqrt(distance_squared) - beam_radius)
	return MIN_TURN_SPEED + gap * TURN_SPEED_PER_METER


func beam_distance_squared(offset: Vector3, along: Vector3) -> float:
	var reach := clampf(offset.dot(along), 0.0, beam_length)
	return offset.distance_squared_to(along * reach)


static func turn_toward(from: Vector3, offset: Vector3, radians: float) -> Vector3:
	if offset.is_zero_approx():
		return from
	var aim := offset.normalized()
	var angle := from.angle_to(aim)
	if angle <= radians:
		return aim
	var axis := from.cross(aim).normalized()
	if axis.is_zero_approx():
		axis = from.cross(Vector3.UP if absf(from.y) < 0.99 else Vector3.RIGHT).normalized()
	return from.rotated(axis, radians).normalized()


func swept_beam_hits(offset: Vector3, from: Vector3, to: Vector3) -> bool:
	# Test the closest ray on the arc swept this physics step, as well as the end ray.
	var nearest := to
	var axis := from.cross(to)
	if axis.length_squared() > 0.00000001:
		var tangent := axis.normalized().cross(from)
		var angle := atan2(offset.dot(tangent), offset.dot(from))
		if angle < 0.0 or angle > from.angle_to(to):
			nearest = from if offset.dot(from) > offset.dot(to) else to
		else:
			nearest = from.rotated(axis.normalized(), angle)
	return beam_distance_squared(offset, nearest) <= beam_radius ** 2


func make_voice(volume: float) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.volume_db = volume
	voice.unit_size = 10.0
	add_child(voice)
	return voice
