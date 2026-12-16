extends Node3D

const Rules := preload("res://modpacks/registry.gd")

const FACING := preload("res://enemy_facing.gd")
const IDLE := preload("res://baby/idle.png")
const LOCK := preload("res://baby/lock.png")
const FEINT := preload("res://baby/feint.png")
const TRANSITION := preload("res://baby/transition.png")
const DASH := preload("res://baby/dash.png")
const SCREAM := preload("res://baby/scream.ogg")
const ALARM := preload("res://baby/alarm.ogg")
const PROBLEM_WARN := preload("res://baby/ProblemWarn.ogg")
const PROBLEM_ATTACK := preload("res://baby/ProblemAttack.ogg")
const RADIUS := 0.42
const DASH_LENGTH := 10.0
const VOID_DASH_LENGTH := 15.0
const VOID_DASH_SPEED_MULTIPLIER := 2.5
const FIRST_DASH_GRACE := 3.0
const BASE_IDLE := 1.0
const VOID_IDLE_MULTIPLIER := 0.25
const IDLE_STAGGER := 0.175
enum Phase { IDLE, LOCK, FEINT, DASH }

const VOID_ART := {
	IDLE: [preload("res://voidbound/baby/idle.webp"), 18],
	LOCK: [preload("res://voidbound/baby/lock.webp"), 7],
	FEINT: [preload("res://voidbound/baby/feint.webp"), 7],
	TRANSITION: [preload("res://voidbound/baby/transition.webp"), 4],
	DASH: [preload("res://voidbound/baby/dash.webp"), 6],
}
const VOID_AUDIO := {
	ALARM: preload("res://voidbound/baby/Shadow_Baby_Alarm.ogg"),
	SCREAM: preload("res://voidbound/baby/Shadow_Baby_Scream.ogg"),
	PROBLEM_WARN: preload("res://voidbound/baby/ShadowProblemWarns.mp3"),
	PROBLEM_ATTACK: preload("res://voidbound/baby/ShadowFeintDash.ogg"),
}
var attack_rng: RandomNumberGenerator
var voidbound := false
var tantrum_enabled := false
var tantrum_remaining := 0.0
var tantrum_idle: AudioStreamPlayer3D
const TANTRUM_START := preload("res://baby/TantrumStart.ogg")
const TANTRUM_IDLE := preload("res://baby/TantrumIdle.ogg")
const TANTRUM_END := preload("res://baby/TantrumEnd.ogg")
var art_frames := 1
var transitioning := false
var big := 0
var problem_child := false
var baby_steps := 0
var phase := Phase.IDLE
var remaining := BASE_IDLE
var duration := BASE_IDLE
var spawn_slot := 0
var completed_attacks := 0
var plans: Array[Dictionary] = []
var markers: Array[MeshInstance3D] = []
var start := Vector3.ZERO
var finish := Vector3.ZERO
var feinting := false
var dash_index := 0
var sprite := Sprite3D.new()
var line_material := StandardMaterial3D.new()
var feint_material := StandardMaterial3D.new()


func _ready() -> void:
	add_child(sprite)
	sprite.shaded = false
	sprite.pixel_size = 0.010 * size_factor()
	set_art(IDLE, 8)
	change_phase(Phase.IDLE, FIRST_DASH_GRACE + idle_for_slot(spawn_slot))
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.albedo_color = Color("#f53a57")
	line_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	feint_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	feint_material.albedo_color = Color("#ec53ff")
	feint_material.cull_mode = BaseMaterial3D.CULL_DISABLED


func _process(_delta: float) -> void:
	FACING.update(sprite)


func size_factor() -> float:
	return 1.2 * (1.0 + 0.25 * big)


func set_art(texture: Texture2D, frames: int) -> void:
	sprite.frame = 0
	if voidbound:
		var art: Array = VOID_ART[texture]
		art_frames = art[1]
		sprite.hframes = 8
		sprite.vframes = ceili(art_frames / 8.0)
		sprite.texture = art[0]
		sprite.pixel_size = 0.010 * size_factor() * 120.0 / 192.0
	else:
		art_frames = frames
		sprite.hframes = frames
		sprite.texture = texture


func advance(delta: float, aim: Vector3, probes: PackedVector3Array,
		contacts: Dictionary = {}, group_size := 1) -> bool:
	update_tantrum(delta, aim)
	var hit := touches(global_position, global_position, probes, contacts)
	while delta > 0.0:
		var step := minf(delta, remaining)
		remaining = maxf(0.0, remaining - step)
		delta -= step
		var progress := 1.0 - remaining / duration
		var before := global_position
		if phase == Phase.DASH:
			var plan := plans[dash_index]
			global_position = plan.start.lerp(plan.finish, dash_progress(progress))
			hit = touches(before, global_position, probes, contacts) or hit
		elif phase == Phase.LOCK and remaining <= 0.15 and not transitioning:
			transitioning = true
			set_art(TRANSITION, 4)
		sprite.frame = mini(art_frames - 1, int(progress * art_frames))
		if remaining > 0.0:
			continue
		match phase:
			Phase.IDLE:
				start = global_position
				begin_lock(aim)
			Phase.LOCK:
				if feinting:
					replace_trajectory(aim, feint_material)
					set_art(FEINT, 7)
					play_cue(PROBLEM_WARN, start)
					change_phase(Phase.FEINT, 0.5)
				else:
					finish_plan(aim)
			Phase.FEINT:
				finish_plan(aim)
			Phase.DASH:
				markers[dash_index].queue_free()
				dash_index += 1
				if dash_index < plans.size():
					begin_dash()
				else:
					plans.clear()
					markers.clear()
					set_art(IDLE, 8)
					completed_attacks += 1
					var slot := posmod(spawn_slot - completed_attacks, group_size)
					change_phase(Phase.IDLE, idle_for_slot(slot))
	return hit


func idle_for_slot(slot: int) -> float:
	var assigned := BASE_IDLE + IDLE_STAGGER * slot
	return assigned * VOID_IDLE_MULTIPLIER if voidbound else assigned / (3.0 if tantrum_remaining > 0.0 else 1.0)


static func dash_progress(progress: float) -> float:
	# Integrate logarithmic speed so the dash covers its full marked distance.
	var x := 10.0 - 9.0 * clampf(progress, 0.0, 1.0)
	var initial := 10.0 * log(10.0) - 10.0
	return (initial - (x * log(x) - x)) / (initial + 1.0)


func touches(from: Vector3, to: Vector3, probes: PackedVector3Array, contacts: Dictionary = {}) -> bool:
	var hit := false
	for i in probes.size():
		var point := probes[i]
		if point.distance_squared_to(Geometry3D.get_closest_point_to_segment(point, from, to)) <= (RADIUS * size_factor()) ** 2:
			contacts[i] = Vector3.ZERO
			hit = true
	return hit


func begin_lock(aim: Vector3) -> void:
	transitioning = false
	feinting = problem_child and (attack_rng.randf() if attack_rng else randf()) < 0.4
	var marker := MeshInstance3D.new()
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	marker.top_level = true
	markers.append(marker)
	replace_trajectory(aim, line_material)
	set_art(LOCK, 15)
	play_cue(ALARM, start)
	change_phase(Phase.LOCK, 0.75)


func replace_trajectory(aim: Vector3, material: StandardMaterial3D) -> void:
	var direction := start.direction_to(aim)
	if direction.is_zero_approx():
		direction = Vector3.FORWARD
	var length := (VOID_DASH_LENGTH if voidbound else DASH_LENGTH) * (1.0 + 0.5 * big) + (10.0 if tantrum_remaining > 0.0 else 0.0)
	finish = start + direction * length
	var marker := markers.back() as MeshInstance3D
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	marker.global_transform = Transform3D(Basis.looking_at(direction, up), start)
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for distance in range(ceili(length)):
		var a := -float(distance)
		var b := maxf(-length, a - 0.74)
		var side := Vector3.RIGHT * 0.15
		for vertex in [Vector3(0, 0, a) - side, Vector3(0, 0, b) - side, Vector3(0, 0, b) + side,
			Vector3(0, 0, a) - side, Vector3(0, 0, b) + side, Vector3(0, 0, a) + side]:
			mesh.surface_add_vertex(vertex)
	mesh.surface_end()
	marker.mesh = mesh


func finish_plan(aim: Vector3) -> void:
	plans.append({"start": start, "finish": finish, "feint": feinting})
	if plans.size() <= baby_steps + int(Rules.extreme):
		start = finish
		begin_lock(aim)
	else:
		dash_index = 0
		begin_dash()


func begin_dash() -> void:
	var plan := plans[dash_index]
	set_art(DASH, 13)
	play_cue(PROBLEM_ATTACK if plan.feint else SCREAM, plan.start)
	var dash_seconds := 0.5 if plan.feint else 1.0
	if voidbound:
		# The longer Voidbound path needs proportionally more time at the same speed.
		dash_seconds *= VOID_DASH_LENGTH / (DASH_LENGTH * VOID_DASH_SPEED_MULTIPLIER)
	elif tantrum_remaining > 0.0:
		dash_seconds /= 3.0
	change_phase(Phase.DASH, dash_seconds)


func update_tantrum(delta: float, aim: Vector3) -> void:
	if voidbound:
		return
	var distant := global_position.distance_squared_to(aim) >= 10000.0
	if tantrum_remaining > 0.0:
		var before := tantrum_remaining
		tantrum_remaining = maxf(0.0, tantrum_remaining - delta)
		# Renew at the midpoint, without restarting the rage audio or state.
		if tantrum_enabled and distant and before > 5.0 and tantrum_remaining <= 5.0:
			tantrum_remaining = 10.0
		if tantrum_remaining == 0.0 or not tantrum_enabled:
			tantrum_remaining = 0.0
			sprite.modulate = Color.WHITE
			if is_instance_valid(tantrum_idle):
				tantrum_idle.queue_free()
			if phase == Phase.IDLE:
				remaining *= 3.0
				duration *= 3.0
			play_cue(TANTRUM_END, global_position)
		return
	if not tantrum_enabled or not distant:
		return
	tantrum_remaining = 10.0
	sprite.modulate = Color(1.0, 0.15, 0.15)
	if phase == Phase.IDLE:
		remaining /= 3.0
		duration /= 3.0
	play_cue(TANTRUM_START, global_position)
	tantrum_idle = AudioStreamPlayer3D.new()
	var loop := TANTRUM_IDLE.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	tantrum_idle.stream = loop
	tantrum_idle.unit_size = 7.0
	add_child(tantrum_idle)
	tantrum_idle.play()


func change_phase(next: Phase, seconds: float) -> void:
	phase = next
	duration = seconds
	remaining = seconds


func play_cue(stream: AudioStream, point: Vector3) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = VOID_AUDIO.get(stream, stream) if voidbound else stream
	voice.unit_size = 7.0
	add_child(voice)
	voice.top_level = true
	voice.global_position = point
	voice.finished.connect(voice.queue_free)
	voice.play()
