extends Node3D

const Rules := preload("res://modpacks/registry.gd")

const BELL := preload("res://bell_enemy.gd")
const BABY := preload("res://baby/enemy.gd")
const AMBUSH_AUDIO := preload("res://telefragger/Telefragger_Ambush.ogg")
const AMBUSH_WINDUP := 0.5
const AMBUSH_DURATION := 0.5
const RADIUS := 0.36
const AURA_RADIUS := 0.75
const PERIOD := 7.0
const TURN_RATE := 0.55 * 5.0 * 1.75 * 1.5
var remaining := PERIOD
var velocity := Vector3.ZERO
var facing := Vector3.FORWARD
var sprite := Sprite3D.new()
var cue := AudioStreamPlayer.new()
var animation_time := 0.0
var ambush := false
var accurate := false
var ambush_elapsed := -1.0
var dash_start := Vector3.ZERO
var dash_end := Vector3.ZERO
var contact_start := Vector3.ZERO
var dash_marker: MultiMeshInstance3D

func _ready() -> void:
	sprite.texture = preload("res://telefragger/walk.png")
	sprite.hframes = 2
	sprite.pixel_size = 0.006
	add_child(sprite)
	var lens := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * (2.0 * AURA_RADIUS)
	var material := ShaderMaterial.new()
	material.shader = preload("res://telefragger/fisheye.gdshader")
	material.render_priority = -10
	quad.material = material
	lens.mesh = quad
	lens.extra_cull_margin = AURA_RADIUS
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.add_child(lens)
	var walk := AudioStreamPlayer3D.new()
	var loop := preload("res://telefragger/Telefragger_Walk_Patch5.ogg").duplicate() as AudioStreamOggVorbis
	loop.loop = true
	walk.stream = loop
	walk.volume_db = -15
	add_child(walk)
	walk.play()
	cue.stream = preload("res://telefragger/Teleport.mp3")
	add_child(cue)

func advance(delta: float, target: Vector3, forward: Vector3, player_velocity: Vector3) -> void:
	var horizontal := Vector3(forward.x, 0, forward.z)
	if horizontal.length_squared() > 0.0001:
		facing = horizontal.normalized()
	var previous := remaining
	remaining -= delta
	if previous > 0.4 and remaining <= 0.4:
		cue.play()
	contact_start = global_position
	if remaining <= 0.0:
		teleport(target, player_velocity, Rules.extreme or (ambush and randf() < 0.2), accurate and randf() < 0.6)
		remaining += PERIOD
	elif ambush_elapsed >= 0.0:
		advance_ambush(delta)
	else:
		var desired := global_position.direction_to(target)
		var current_speed := move_toward(velocity.length(), 1.5, 0.55 * 2.5 * delta)
		# Turning is independent of movement speed.
		var direction := desired
		if not velocity.is_zero_approx() and not desired.is_zero_approx():
			var heading := velocity.normalized()
			var axis := heading.cross(desired)
			if axis.is_zero_approx():
				axis = heading.cross(Vector3.RIGHT if absf(heading.x) < 0.9 else Vector3.UP)
			direction = heading.rotated(axis.normalized(), minf(heading.angle_to(desired), TURN_RATE * delta))
		velocity = direction * current_speed
		global_position += velocity * delta
		contact_start = global_position
	animation_time = fmod(animation_time + delta, 1.0)
	sprite.frame = int(animation_time * 2)


static func forward_spawn_distance(direction: Vector3, player_velocity: Vector3) -> float:
	return BELL.FRONT_OFFSET + maxf(0.0, direction.dot(player_velocity)) * 0.5


func teleport(target: Vector3, player_velocity: Vector3, do_ambush: bool, predict_vertical: bool) -> void:
	var offset := -facing * BELL.FRONT_OFFSET if do_ambush else facing * forward_spawn_distance(facing, player_velocity)
	if predict_vertical:
		offset.y += player_velocity.y * BELL.VERTICAL_PREDICTION_SECONDS
	global_position = target + offset * (1.25 if Rules.casual else 1.0)
	contact_start = global_position
	velocity = Vector3.ZERO
	if do_ambush:
		dash_start = global_position
		dash_end = dash_start + facing * (2.0 * BELL.FRONT_OFFSET)
		ambush_elapsed = 0.0
		draw_ambush_marker()


func advance_ambush(delta: float) -> void:
	var before := ambush_elapsed
	ambush_elapsed += delta
	if ambush_elapsed < AMBUSH_WINDUP:
		return
	if before < AMBUSH_WINDUP:
		var voice := AudioStreamPlayer3D.new()
		voice.stream = AMBUSH_AUDIO
		voice.unit_size = 7.0
		add_child(voice)
		voice.top_level = true
		voice.global_position = dash_start
		voice.finished.connect(voice.queue_free)
		voice.play()
	var progress := clampf((ambush_elapsed - AMBUSH_WINDUP) / AMBUSH_DURATION, 0.0, 1.0)
	global_position = dash_start.lerp(dash_end, BABY.dash_progress(progress))
	if progress >= 1.0:
		ambush_elapsed = -1.0
		dash_marker.queue_free()


func contact_hits(probes: PackedVector3Array) -> Dictionary:
	var hits := {}
	for i in probes.size():
		var point := probes[i]
		var nearest := Geometry3D.get_closest_point_to_segment(point, contact_start, global_position)
		if nearest.distance_squared_to(point) <= RADIUS ** 2:
			hits[i] = Vector3.ZERO
	return hits


func draw_ambush_marker() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.026
	mesh.height = 0.052
	mesh.radial_segments = 6
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color.WHITE
	mesh.material = material
	var dots := MultiMesh.new()
	dots.transform_format = MultiMesh.TRANSFORM_3D
	dots.mesh = mesh
	dots.instance_count = maxi(2, ceili(dash_start.distance_to(dash_end) / 0.18) + 1)
	for i in dots.instance_count:
		var point := dash_start.lerp(dash_end, float(i) / (dots.instance_count - 1))
		dots.set_instance_transform(i, Transform3D(Basis.IDENTITY, point - dash_start))
	dash_marker = MultiMeshInstance3D.new()
	dash_marker.multimesh = dots
	dash_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dash_marker)
	dash_marker.top_level = true
	dash_marker.global_transform = Transform3D(Basis.IDENTITY, dash_start)


func _process(_delta: float) -> void:
	preload("res://enemy_facing.gd").update(sprite)
