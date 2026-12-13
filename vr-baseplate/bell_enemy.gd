extends Node3D

signal overtuned_changed(enabled: bool)
signal gong_shockwave(origin: Vector3)

enum Contact { NONE, RING, FATAL }

const GRID := preload("res://chunk_grid.gd")
const LAUNCH_SPEED := 7.0 * GRID.CHUNK_SIZE.y
const TELEGRAPH_SECONDS := 1.25
const ACTIVE_SECONDS := 13.35
const OVERTUNED_SECONDS := 20.0
const TUNING_DECAY_SECONDS := 10.0
const GONG_RADIUS := GRID.CHUNK_SIZE.x
const GONG_CUE_LEAD := 0.95
const GONG_PUSH_SPEED := LAUNCH_SPEED * 0.8
const GONG_SOUND := preload("res://bell/Mighty_Gong_Shockwave.ogg")
const VERTICAL_PREDICTION_SECONDS := 0.5
const FRONT_OFFSET := 1.25 * GRID.CHUNK_SIZE.x
const HITBOX := AABB(Vector3(-0.55, 0, -0.55), Vector3(1.1, 1.3, 1.1))
const IDLE_SOUND := preload("res://bell/Bell_Idle.ogg")
const TELEPORT_START := preload("res://bell/Bell_Teleport_Start_Sound.wav")
const TELEPORT_END := preload("res://bell/Bell_Teleport_End_Sound.wav")
const CONTACT_SOUNDS: Array[AudioStream] = [
	preload("res://bell/Bell_Player_Contact_Sound.wav"),
	preload("res://bell/Bell_Player_Contact_2.ogg"),
	preload("res://bell/Bell_Player_Contact_3.ogg"),
]

var sprite := AnimatedSprite3D.new()
var smoke: CPUParticles3D
var idle_audio := AudioStreamPlayer3D.new()
var first_location := Vector3.INF
var destination := Vector3.ZERO
var phase_remaining := 0.0
var active := false
var teleport_pending := false
var touching := false
var mighty_gong := false
var gong_expansion: Tween
var gong_outline: MeshInstance3D
var enemy_touching := false
var teleport_cooldown := ACTIVE_SECONDS
var tuning := 0
var decay_remaining := 0.0
var debuff_duration_multiplier := 1.0
var overtuned_remaining := 0.0
var joined_instrument: Node3D
var joined_hitbox_origin := Vector3.ZERO
var joined_hitbox_delay := 0.0
var joined_teleport_was_active := false


func _ready() -> void:
	sprite.sprite_frames = preload("res://bell/animations.tres")
	sprite.position.y = sprite_height()
	sprite.pixel_size = 0.008 * size_multiplier()
	sprite.animation_finished.connect(sprite.play.bind(&"idle"))
	sprite.hide()
	add_child(sprite)
	setup_smoke()
	idle_audio.stream = looped(IDLE_SOUND)
	idle_audio.volume_db = -15.0
	idle_audio.max_distance = 20.0
	add_child(idle_audio)
	if mighty_gong:
		gong_outline = make_gong_outline()


func set_mighty_gong(enabled: bool) -> void:
	if enabled == mighty_gong:
		return
	mighty_gong = enabled
	sprite.position.y = sprite_height()
	sprite.pixel_size = 0.008 * size_multiplier()
	if enabled:
		gong_outline = make_gong_outline()
	elif is_instance_valid(gong_outline):
		if gong_expansion:
			gong_expansion.kill()
		gong_outline.queue_free()
		gong_outline = null


func size_multiplier() -> float:
	return 1.25 if mighty_gong else 1.0


func sprite_height() -> float:
	return 0.69 * size_multiplier()


func make_gong_outline() -> MeshInstance3D:
	var wire := ImmediateMesh.new()
	wire.surface_begin(Mesh.PRIMITIVE_LINES)
	for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		var start := axis.cross(Vector3.BACK if axis != Vector3.BACK else Vector3.UP)
		for i in 64:
			wire.surface_add_vertex(start.rotated(axis, TAU * i / 64.0))
			wire.surface_add_vertex(start.rotated(axis, TAU * (i + 1) / 64.0))
	wire.surface_end()
	var outline := MeshInstance3D.new()
	outline.mesh = wire
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline.material_override = material
	outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(outline)
	outline.top_level = true
	outline.hide()
	return outline


func update_gong_outline() -> void:
	if not gong_outline:
		return
	if gong_expansion and gong_expansion.is_running():
		return
	gong_outline.visible = active and phase_remaining <= TELEGRAPH_SECONDS
	if gong_outline.visible:
		var fraction := clampf(phase_remaining / TELEGRAPH_SECONDS, 0.0, 1.0)
		gong_outline.global_position = global_position + Vector3.UP * sprite_height()
		gong_outline.scale = Vector3.ONE * lerpf(0.15, GONG_RADIUS, fraction)
		sprite.scale = Vector3.ONE * lerpf(0.15, 1.0, fraction)


func looped(stream: AudioStreamOggVorbis) -> AudioStreamOggVorbis:
	var loop := stream.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	return loop


func setup_smoke() -> void:
	smoke = make_smoke()
	add_child(smoke)


static func make_smoke() -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.95, 0.95)
	var surface := StandardMaterial3D.new()
	surface.albedo_texture = preload("res://bell/smoke.png")
	surface.vertex_color_use_as_albedo = true
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = surface
	smoke.mesh = quad
	smoke.amount = 30
	smoke.lifetime = 0.55
	smoke.position.y = 0.40
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3(0.36, 0.20, 0.36)
	smoke.direction = Vector3.UP
	smoke.spread = 38.0
	smoke.gravity = Vector3(0, 0.15, 0)
	smoke.initial_velocity_min = 0.40
	smoke.initial_velocity_max = 1.1
	smoke.scale_amount_min = 0.45
	smoke.scale_amount_max = 1.1
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0)])
	smoke.color_ramp = fade
	smoke.emitting = false
	return smoke


func advance(delta: float, target: Vector3, momentum: Vector3, facing: Vector3) -> void:
	tick_tuning(delta)
	joined_hitbox_delay = maxf(0.0, joined_hitbox_delay - delta)
	var previous := phase_remaining
	phase_remaining -= delta
	if mighty_gong and not is_joined() and active and previous > GONG_CUE_LEAD and phase_remaining <= GONG_CUE_LEAD:
		play_world_sound(GONG_SOUND, global_position + Vector3.UP * sprite_height())
	update_gong_outline()
	if phase_remaining > 0.0:
		return
	if not teleport_pending:
		begin_teleport(target, momentum, facing)
	else:
		finish_teleport()


func begin_teleport(target: Vector3, momentum: Vector3, facing: Vector3) -> void:
	joined_hitbox_origin = global_position
	joined_teleport_was_active = active
	joined_hitbox_delay = 0.8 if is_joined() and active else 0.0
	if active:
		play_world_sound(TELEPORT_START, global_position)
		if mighty_gong and not is_joined():
			var center := gong_outline.global_position
			gong_outline.scale = Vector3.ONE * 0.15
			gong_outline.show()
			gong_expansion = create_tween()
			gong_expansion.tween_property(gong_outline, "scale", Vector3.ONE * GONG_RADIUS, 0.16)
			gong_expansion.tween_callback(gong_outline.hide)
			gong_shockwave.emit(center)
	var horizontal := Vector3(momentum.x, 0, momentum.z)
	var forward := Vector3(facing.x, 0, facing.z).normalized()
	if horizontal.length_squared() > 0.01:
		forward = horizontal.normalized()
	if forward.is_zero_approx():
		forward = Vector3.FORWARD
	var right := forward.cross(Vector3.UP)
	destination = first_location if first_location.is_finite() else target + forward * FRONT_OFFSET \
		+ Vector3.UP * (momentum.y * VERTICAL_PREDICTION_SECONDS)
	destination += right * randf_range(-2.0, 2.0) + Vector3.UP * randf_range(-2.0, 2.0)
	if is_joined():
		var angle := randf_range(0.0, TAU)
		var offset := Vector3(cos(angle), randf_range(0.0, 1.0), sin(angle)).normalized()
		destination = joined_instrument.global_position + offset * randf_range(FRONT_OFFSET, FRONT_OFFSET * 2.0)
	first_location = Vector3.INF
	active = false
	teleport_pending = true
	touching = false
	enemy_touching = false
	phase_remaining = TELEGRAPH_SECONDS
	sprite.hide()
	sprite.stop()
	idle_audio.stop()
	global_position = destination
	smoke.restart()
	smoke.emitting = true
	update_gong_outline()


func finish_teleport() -> void:
	active = true
	teleport_pending = false
	phase_remaining = teleport_cooldown
	smoke.emitting = false
	sprite.scale = Vector3.ONE
	sprite.show()
	sprite.play(&"idle")
	idle_audio.play()
	play_world_sound(TELEPORT_END, global_position)


func player_contact(probes: PackedVector3Array, player_overtuned := false, debuff_immune := false) -> Contact:
	if not active and not (is_joined() and teleport_pending and joined_teleport_was_active):
		return Contact.NONE
	var bounds := gift_bounds().grow(0.055)
	var inside := false
	for point in probes:
		if bounds.has_point(point):
			inside = true
			break
	var entered := inside and not touching
	touching = inside
	if not entered:
		return Contact.NONE
	return apply_ring_status(true, player_overtuned, debuff_immune)


func apply_ring_status(direct: bool, player_overtuned := false, debuff_immune := false) -> Contact:
	if is_joined():
		if direct:
			if active:
				sprite.play(&"ring")
				sprite.set_frame_and_progress(0, 0.0)
			play_world_sound(CONTACT_SOUNDS[0], gift_bounds().get_center())
		return Contact.RING
	if player_overtuned or overtuned_remaining > 0.0:
		return Contact.FATAL

	if debuff_immune:
		if direct:
			sprite.play(&"ring")
			sprite.set_frame_and_progress(0, 0.0)
			play_world_sound(CONTACT_SOUNDS[0], global_position)
		return Contact.RING

	if tuning == 0:
		decay_remaining = TUNING_DECAY_SECONDS
	tuning += 1
	if direct:
		sprite.play(&"ring")
		sprite.set_frame_and_progress(0, 0.0)
		play_world_sound(CONTACT_SOUNDS[tuning - 1], global_position)
	if tuning == 3:
		overtuned_remaining = OVERTUNED_SECONDS * debuff_duration_multiplier
		overtuned_changed.emit(true)
	return Contact.RING


func enemy_contact(inside: bool) -> bool:
	var entered := active and inside and not enemy_touching
	enemy_touching = active and inside
	if entered:
		sprite.play(&"ring")
		sprite.set_frame_and_progress(0, 0.0)
		play_world_sound(CONTACT_SOUNDS[0], global_position)
	return entered


func clear_overtuned() -> void:
	if overtuned_remaining <= 0.0:
		return
	overtuned_remaining = 0.0
	tuning = 0
	decay_remaining = 0.0
	overtuned_changed.emit(false)


func tick_tuning(delta: float) -> void:
	if overtuned_remaining > 0.0:
		overtuned_remaining = maxf(0.0, overtuned_remaining - delta)
		if overtuned_remaining == 0.0:
			tuning = 0
			decay_remaining = 0.0
			overtuned_changed.emit(false)
	elif tuning > 0:
		decay_remaining -= delta
		while decay_remaining <= 0.0 and tuning > 0:
			tuning -= 1
			decay_remaining += TUNING_DECAY_SECONDS


func gift_bounds() -> AABB:
	var origin := joined_hitbox_origin if is_joined() and joined_hitbox_delay > 0.0 else global_position
	return AABB(origin + HITBOX.position * size_multiplier(), HITBOX.size * size_multiplier())


func play_world_sound(clip: AudioStream, at: Vector3) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = clip
	player.volume_db = -7.0
	player.max_distance = 32.0
	player.top_level = true
	add_child(player)
	player.global_position = at
	player.finished.connect(player.queue_free)
	player.play()


func _process(_delta: float) -> void:
	preload("res://enemy_facing.gd").update(sprite)


func is_joined() -> bool:
	return is_instance_valid(joined_instrument) and not joined_instrument.is_queued_for_deletion()


func join_instrument(instrument: Node3D) -> void:
	joined_instrument = instrument
	teleport_pending = false
	phase_remaining = 0.0


func unlock_joined_instrument() -> void:
	if is_joined():
		joined_instrument.set_meta(&"bell_unlocked", true)
		# Keep the Bell reserved until the instrument is actually collected.
