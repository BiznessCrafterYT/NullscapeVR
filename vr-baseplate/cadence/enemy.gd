extends Node3D

const Rules := preload("res://modpacks/registry.gd")

signal joined_collected

const FIRST_LEVEL := 15
const TIMER_CAP := 50.0
const ENCORE_INSTRUMENTS := 6
const CURRENT_RANGE := 100.0
const HISTORY_RANGE := 50.0
const HISTORY_INTERVAL := 0.1
const HISTORY_SAMPLES := 101
const ALLURING_SPEED := 2.0
const CLOCK := preload("res://cadence/clock.png")
const EYE := preload("res://cadence/eye.png")
const MOUTH := preload("res://cadence/mouth.png")
const CHAIN := preload("res://cadence/chain.png")
const FACING := preload("res://enemy_facing.gd")
const SPRINGER := preload("res://springer/enemy.gd")
const LEVEL := preload("res://generated_level.gd")
const BELL := preload("res://bell_enemy.gd")
const INSTRUMENTS := [preload("res://cadence/harp.png"), preload("res://cadence/violin.png")]
const INSTRUMENT_LOOPS := [preload("res://cadence/HarpAmbience.ogg"), preload("res://cadence/ViolinAmbience.ogg")]
const COLLECT := [preload("res://cadence/CollectHarp.ogg"), preload("res://cadence/CollectViolin.ogg")]
const TICKS := [preload("res://cadence/Cad_lv1.ogg"), preload("res://cadence/Cad_lv2.ogg"),
	preload("res://cadence/Cad_lv3.ogg"), preload("res://cadence/Cad_lv4.ogg")]

var home := Vector3.ZERO
var candidates: Dictionary
var springers: Array[SPRINGER]
var bells: Array[BELL] = []
var joined_symphony := false
var jumping_instruments := false
var alluring_arrangement := false
var encore := false
var instrument_sequence := 0
var alluring_instrument: Node3D
var player_position := Vector3.ZERO
var history := PackedVector3Array()
var history_elapsed := 0.0
var history_cursor := 0
var timer := TIMER_CAP
var spawn_elapsed := 0.0
var enraged := false
var breakout := 0.0
var tick_tier := -1
var figure: Sprite3D
var smoke: CPUParticles3D
var ticking: AudioStreamPlayer
var instruments: Array[Node3D] = []
var chase_audio: AudioStreamPlayer3D
@onready var level := get_parent() as LEVEL


func _ready() -> void:
	global_position = home
	figure = sprite(CLOCK, 2.6)
	add_child(figure)
	smoke = BELL.make_smoke()
	add_child(smoke)
	smoke.emitting = true
	ticking = AudioStreamPlayer.new()
	add_child(ticking)
	play_at(self, preload("res://cadence/Cadence_Spawn_Alarm.ogg"))


func advance(delta: float, target: Vector3, probes: PackedVector3Array, contacts: Dictionary = {}) -> bool:
	record_player_position(delta, target)
	for instrument in instruments.duplicate():
		update_carrier(instrument)
		update_chain(instrument)
		var point: Vector3 = instrument.global_position
		if instrument.has_meta(&"joined_bell") and not instrument.get_meta(&"bell_unlocked", false):
			var bell := instrument.get_meta(&"joined_bell") as BELL
			if is_instance_valid(bell) and bell.is_joined():
				continue
		for probe in probes:
			if probe.distance_squared_to(point) <= 0.65 ** 2:
				play_at(level, COLLECT[instrument.get_meta(&"kind")], false, point)
				collect_instrument(instrument)
				break
	timer = clampf(timer + (-delta if instruments.size() >= (1 if Rules.extreme else 2) else delta), 0.0, TIMER_CAP)
	if enraged and timer > 0.0:
		set_enraged(false)
	if not enraged:
		if timer <= 0.0:
			set_enraged(true)
		else:
			update_ticks()
			if level.encore_remaining == 0:
				spawn_elapsed += delta
			if level.encore_remaining == 0 and spawn_elapsed >= (30.0 if instruments.size() >= 2 else 25.0):
				spawn_elapsed = 0.0
				spawn_instrument(target, position_ten_seconds_ago(target))
			return false
	var previous := global_position
	breakout += delta
	if breakout < 0.45:
		set_figure(MOUTH if breakout < 0.13 else EYE, 2.6)
		figure.scale = Vector3.ONE * maxf(0.001, smoothstep(0.0, 0.45, breakout))
		return false
	set_figure(EYE, 2.6)
	figure.scale = Vector3.ONE
	global_position = previous.move_toward(target, (60.0 if Rules.extreme else 40.0) * delta)
	for i in probes.size():
		var probe := probes[i]
		if Geometry3D.get_closest_point_to_segment(probe, previous, global_position).distance_squared_to(probe) <= 0.8 ** 2:
			contacts[i] = Vector3.ZERO
	return not contacts.is_empty()


func set_enraged(active: bool) -> void:
	enraged = active
	breakout = 0.0
	if active:
		ticking.stop()
		tick_tier = -1
		shatter_clock()
		set_figure(MOUTH, 2.6)
		figure.scale = Vector3.ONE * 0.001
		chase_audio = play_at(self, preload("res://cadence/CadenceChase.ogg"), true)
	else:
		if is_instance_valid(chase_audio):
			chase_audio.stop()
			chase_audio.queue_free()
		global_position = home
		set_figure(CLOCK, 2.6)
		figure.scale = Vector3.ONE
		play_at(self, preload("res://cadence/Cadence_ChaseStop.ogg"))


func set_figure(texture: Texture2D, diameter: float) -> void:
	if figure.texture != texture:
		figure.texture = texture
		figure.pixel_size = diameter / texture.get_width()


func update_ticks() -> void:
	var tier := mini(3, int((1.0 - timer / TIMER_CAP) * 4.0))
	if tier != tick_tier:
		tick_tier = tier
		ticking.stream = loop_stream(TICKS[tier])
		ticking.volume_db = -8.0 + tier * 1.5
		ticking.play()


func record_player_position(delta: float, target: Vector3) -> void:
	player_position = target
	if history.is_empty():
		history.resize(HISTORY_SAMPLES)
		history.fill(target)
	history_elapsed += delta
	while history_elapsed >= HISTORY_INTERVAL:
		history_elapsed -= HISTORY_INTERVAL
		history[history_cursor] = target
		history_cursor = (history_cursor + 1) % HISTORY_SAMPLES


func position_ten_seconds_ago(target: Vector3) -> Vector3:
	return target if history.is_empty() else history[history_cursor]


func begin_encore(target: Vector3) -> void:
	if not encore or level.beacon_open or level.encore_remaining > 0:
		return
	player_position = target
	level.encore_remaining = ENCORE_INSTRUMENTS
	spawn_elapsed = 0.0
	var previous := position_ten_seconds_ago(target)
	for i in ENCORE_INSTRUMENTS:
		if not spawn_instrument(target, previous, true):
			var fallback := encore_backup_point(target, i)
			make_instrument(fallback.point, fallback.tile, true)


func encore_backup_point(target: Vector3, index: int) -> Dictionary:
	# Try a nearby floor when the route has too few free instrument spots.
	var offset := Vector3.RIGHT.rotated(Vector3.UP, TAU * index / ENCORE_INSTRUMENTS) * 2.5
	var point := target + offset
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP, point - Vector3.UP * 5.0, 1)
	var ground := get_world_3d().direct_space_state.intersect_ray(ray)
	if not ground.is_empty() and ground.normal.y > 0.5:
		var tile: Node3D = ground.collider.get_parent()
		if tile.get_parent() == level.get_node("Chunks") and level.can_hold_for_instrument(tile):
			return {"point": ground.position + Vector3.UP * 0.65, "tile": tile}
	var spawn: Vector3 = level.get_node("Spawn").global_position
	var platform_point := spawn + offset * 0.6 + Vector3.UP * 0.65
	if platform_point.distance_squared_to(target) <= CURRENT_RANGE ** 2:
		return {"point": platform_point, "tile": null}
	return {"point": point, "tile": null}


func spawn_instrument(target: Vector3, old_target: Vector3, required := false) -> bool:
	var nearby: Array[Vector3] = []
	for point: Vector3 in candidates:
		if point.distance_squared_to(target) > CURRENT_RANGE ** 2 and point.distance_squared_to(old_target) > HISTORY_RANGE ** 2:
			continue
		var tile = candidates[point]
		if not is_instance_valid(tile) or tile.has_meta(&"collapsed") or (encore and not level.can_hold_for_instrument(tile)):
			continue
		if instruments.any(func(instrument): return instrument.global_position.distance_squared_to(point) < 1.0):
			continue
		nearby.append(point)
	if nearby.is_empty():
		return false
	var point: Vector3 = nearby.pick_random()
	make_instrument(point, candidates[point], required)
	return true


func make_instrument(point: Vector3, tile: Node3D, required: bool) -> void:
	var index := randi_range(0, INSTRUMENTS.size() - 1)
	var instrument := Node3D.new()
	instrument.set_meta(&"kind", index)
	level.add_child(instrument)
	instrument.add_to_group(&"cadence_instrument")
	instrument.global_position = point
	instrument.add_child(sprite(INSTRUMENTS[index], 1.1))
	var mist := BELL.make_smoke()
	instrument.add_child(mist)
	mist.emitting = true
	play_at(instrument, preload("res://cadence/Cadence_Instrument_Spawn.ogg"))
	play_at(instrument, INSTRUMENT_LOOPS[index], true)
	var chain := sprite(CHAIN, 1.4)
	chain.name = "Chain"
	chain.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	instrument.add_child(chain)
	var sparks := MeshInstance3D.new()
	sparks.name = "Sparks"
	var mesh := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.BLACK
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
	for side in [-1.0, 1.0]:
		var last := Vector3.ZERO
		for i in range(1, 29):
			var next := Vector3(side * randf_range(0.025, 0.14), i / 28.0, randf_range(-0.08, 0.08)) if i < 28 else Vector3.UP
			mesh.surface_add_vertex(last)
			mesh.surface_add_vertex(next)
			last = next
	mesh.surface_end()
	sparks.mesh = mesh
	instrument.add_child(sparks)
	instruments.append(instrument)
	instrument.set_meta(&"encore_required", required)
	instrument_sequence += 1
	var carrier := choose_carrier()
	if is_instance_valid(carrier):
		carrier.carried_instruments.append(instrument)
		instrument.set_meta(&"springer_carrier", carrier)
		update_carrier(instrument)
	elif encore and level.can_hold_for_instrument(tile):
		level.hold_for_instrument(tile)
		instrument.set_meta(&"held_tile", tile)
	if alluring_arrangement and not is_instance_valid(alluring_instrument):
		alluring_instrument = instrument
	if joined_symphony and not is_instance_valid(carrier):
		join_bell(instrument)
	update_chain(instrument)


func choose_carrier() -> SPRINGER:
	if not jumping_instruments or instrument_sequence % 3 != 0:
		return null
	var carrier: SPRINGER
	for springer in springers:
		if not is_instance_valid(carrier) or springer.carried_instruments.size() < carrier.carried_instruments.size():
			carrier = springer
	return carrier


func update_carrier(instrument: Node3D) -> void:
	if instrument.has_meta(&"springer_carrier"):
		var carrier := instrument.get_meta(&"springer_carrier") as SPRINGER
		if is_instance_valid(carrier):
			instrument.global_position = carrier.instrument_position(instrument)


func collect_instrument(instrument: Node3D) -> void:
	if instrument.has_meta(&"joined_bell"):
		var bell := instrument.get_meta(&"joined_bell") as BELL
		if is_instance_valid(bell) and bell.joined_instrument == instrument:
			bell.joined_instrument = null
			bell.joined_hitbox_delay = 0.0
		if instrument.get_meta(&"bell_unlocked", false):
			joined_collected.emit()
	if instrument.has_meta(&"springer_carrier"):
		var carrier := instrument.get_meta(&"springer_carrier") as SPRINGER
		if is_instance_valid(carrier):
			carrier.carried_instruments.erase(instrument)
	if instrument.has_meta(&"held_tile"):
		level.release_instrument_hold(instrument.get_meta(&"held_tile"))
	if alluring_instrument == instrument:
		alluring_instrument = null
	if instrument.get_meta(&"encore_required", false):
		level.encore_remaining -= 1
		level.check_beacon_unlock()
	instruments.erase(instrument)
	instrument.queue_free()


func clear_encore() -> void:
	var had_required := false
	for instrument in instruments:
		if instrument.has_meta(&"held_tile"):
			level.release_instrument_hold(instrument.get_meta(&"held_tile"))
			instrument.remove_meta(&"held_tile")
		if instrument.get_meta(&"encore_required", false):
			had_required = true
			instrument.set_meta(&"encore_required", false)
	if had_required:
		level.encore_remaining = 0
		level.check_beacon_unlock()


func instrument_pull(target: Vector3) -> Vector3:
	if not is_instance_valid(alluring_instrument):
		return Vector3.ZERO
	return (alluring_instrument.global_position - target).normalized() * ALLURING_SPEED


func update_chain(instrument: Node3D) -> void:
	update_bell_chain(instrument)
	var anchor := player_position if instrument == alluring_instrument else global_position
	var span := anchor - instrument.global_position
	if span.length_squared() < 0.0001:
		return
	var along := span.normalized()
	var camera := get_viewport().get_camera_3d()
	var side := along.cross(camera.global_position - instrument.global_position).normalized() if camera else along.cross(Vector3.FORWARD).normalized()
	if side.is_zero_approx():
		side = along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.UP).normalized()
	var frame := Basis(side, along, side.cross(along))
	var chain := instrument.get_node("Chain") as Sprite3D
	chain.transform = Transform3D(frame.scaled_local(Vector3(1.0, span.length() / (CHAIN.get_height() * chain.pixel_size), 1.0)), span * 0.5)
	instrument.get_node("Sparks").basis = frame.scaled_local(Vector3(1.0, span.length(), 1.0))


func shatter_clock() -> void:
	var region := CLOCK.get_size() / Vector2(8, 7)
	var view := figure.global_basis.orthonormalized()
	for row in 7:
		for column in 8:
			var texture := AtlasTexture.new()
			texture.atlas = CLOCK
			texture.region = Rect2(Vector2(column, row) * region, region)
			var shard := sprite(texture, region.x * figure.pixel_size)
			level.add_child(shard)
			var offset := (Vector2(column + 0.5, row + 0.5) * region - CLOCK.get_size() * 0.5) * figure.pixel_size
			shard.global_transform = Transform3D(view, global_position + view * Vector3(offset.x, -offset.y, 0.0))
			var fall := create_tween().set_parallel()
			fall.tween_property(shard, "global_position", shard.global_position + Vector3(offset.x * 1.7, -randf_range(3.5, 7.0), randf_range(-1.5, 1.5)), 1.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			fall.tween_property(shard, "rotation", shard.rotation + Vector3(randf(), randf(), randf()) * 3.0, 1.05)
			fall.chain().tween_callback(shard.queue_free)


func _process(_delta: float) -> void:
	FACING.update(figure)
	for instrument in instruments:
		FACING.update(instrument.get_child(0))
		update_chain(instrument)


func sprite(texture: Texture2D, width: float) -> Sprite3D:
	var visual := Sprite3D.new()
	visual.texture = texture
	visual.pixel_size = width / texture.get_width()
	return visual


func loop_stream(stream: AudioStreamOggVorbis) -> AudioStreamOggVorbis:
	var loop := stream.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	return loop


func play_at(parent: Node3D, stream: AudioStreamOggVorbis, looping := false, point := Vector3.INF) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = loop_stream(stream) if looping else stream
	voice.max_distance = 100.0
	voice.unit_size = 7.0
	parent.add_child(voice)
	if point != Vector3.INF:
		voice.global_position = point
	if not looping:
		voice.finished.connect(voice.queue_free)
	voice.play()
	return voice


func join_bell(instrument: Node3D) -> void:
	var available: Array[BELL] = []
	for bell in bells:
		if is_instance_valid(bell) and not bell.is_joined():
			available.append(bell)
	if available.is_empty():
		return
	var bell: BELL = available.pick_random()
	instrument.set_meta(&"joined_bell", bell)
	instrument.set_meta(&"bell_unlocked", false)
	bell.join_instrument(instrument)
	var chain := sprite(CHAIN, 1.4)
	chain.name = "BellChain"
	chain.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	instrument.add_child(chain)


func update_bell_chain(instrument: Node3D) -> void:
	var chain := instrument.get_node_or_null("BellChain") as Sprite3D
	if not is_instance_valid(chain):
		return
	var bell := instrument.get_meta(&"joined_bell") as BELL
	if not is_instance_valid(bell) or instrument.get_meta(&"bell_unlocked", false):
		chain.hide()
		return
	var span := bell.global_position + Vector3.UP * bell.sprite_height() - instrument.global_position
	if span.length_squared() < 0.0001:
		chain.hide()
		return
	chain.show()
	var along := span.normalized()
	var camera := get_viewport().get_camera_3d()
	var side := along.cross(camera.global_position - instrument.global_position).normalized() if camera else along.cross(Vector3.FORWARD).normalized()
	if side.is_zero_approx():
		side = along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.UP).normalized()
	var frame := Basis(side, along, side.cross(along))
	chain.transform = Transform3D(frame.scaled_local(Vector3(1.0, span.length() / (CHAIN.get_height() * chain.pixel_size), 1.0)), span * 0.5)


func collect_joined_bell(bell: BELL) -> bool:
	var instrument := bell.joined_instrument
	if not is_instance_valid(instrument) or not instruments.has(instrument):
		return false
	play_at(level, COLLECT[instrument.get_meta(&"kind")], false, instrument.global_position)
	collect_instrument(instrument)
	return true
