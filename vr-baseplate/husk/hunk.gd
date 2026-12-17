extends Node3D

const METER := preload("res://husk/hunk_meter.jpg")
const SPAWN := preload("res://husk/Hunks_actual_spawning_sound.ogg")
const MUSIC := preload("res://husk/Ouroboros_Hunk_Music.ogg")
const ENRAGE := preload("res://husk/Hunk-enrage.ogg")
const RAGE_MUSIC := preload("res://husk/Ouroboros_Hunk_Enraged_Theme.ogg")
const COLLECT := preload("res://husk/Hunk_collected.ogg")
const DEATH := preload("res://husk/Ouroboros_Hunk_Death.ogg")
enum State { WAIT, FOLLOW, ENRAGING, SPRINT, RAGDOLL, CRUSH }
var state := State.WAIT
var next_spawn := 102.0
var elapsed := 0.0
var limit := 25.0
var immunity := 0.0
var crushing := false
var shielded_crush := false
var crush_hands: Array[int] = []
var crush_hand_count := 0
const PIN_SECONDS := 1.0
const HAND_INTERVAL := 2.0
const HAND_CRUSH_SECONDS := 0.5
var crush_elapsed := 0.0
var crush_origin := Vector3.ZERO
var crush_destination := Vector3.ZERO
var hunk: MeshInstance3D
var outline: MeshInstance3D
var glow: OmniLight3D
var meter_back: Sprite3D
var meter_front: Sprite3D
var theme: AudioStreamPlayer
var cue: AudioStreamPlayer
var death_audio: AudioStreamPlayer
var previous_hands := PackedVector3Array()
var rag_velocity := Vector3.ZERO
var follow_delay := 0.0
var hand_ready := false
var black := false

func voice(stream: AudioStream, looping := false) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	if looping:
		var loop := stream.duplicate() as AudioStreamOggVorbis
		loop.loop = true
		player.stream = loop
	else:
		player.stream = stream
	add_child(player)
	player.play()
	if not looping:
		player.finished.connect(player.queue_free)
	return player

func stop_theme() -> void:
	if is_instance_valid(theme):
		theme.queue_free()
	theme = null

func setup(game) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	hunk = MeshInstance3D.new()
	hunk.mesh = sphere
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color.BLACK
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hunk.material_override = dark
	add_child(hunk)
	outline = MeshInstance3D.new()
	outline.mesh = sphere
	var edge := StandardMaterial3D.new()
	edge.albedo_color = Color("#a88de0")
	edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	edge.cull_mode = BaseMaterial3D.CULL_FRONT
	outline.material_override = edge
	hunk.add_child(outline)
	outline.scale = Vector3.ONE * 1.07
	glow = OmniLight3D.new()
	glow.light_color = Color.RED
	glow.omni_range = 5.0
	glow.light_energy = 2.0
	add_child(glow)
	hunk.hide()
	glow.hide()
	meter_back = make_meter(game.wrist_anchors[0])
	meter_front = make_meter(game.wrist_anchors[0])
	meter_front.position.z += 0.002
	meter_back.hide()
	meter_front.hide()

func make_meter(parent: Node3D) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = METER
	s.region_enabled = true
	s.pixel_size = 0.00025
	s.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	s.shaded = false
	parent.add_child(s)
	s.position = Vector3(-0.13, 0.0, 0.0)
	return s

func meter_active() -> bool:
	return state in [State.FOLLOW, State.ENRAGING, State.SPRINT, State.CRUSH]

func present_meter() -> void:
	meter_back.visible = meter_active()
	meter_front.visible = false
	if not meter_active():
		return
	var w := float(METER.get_width()) / 6.0
	var h := float(METER.get_height())
	var progress := clampf(elapsed / limit * 4.0, 0.0, 4.0)
	var frame := mini(4, int(progress))
	if state == State.ENRAGING:
		frame = 4
	elif state in [State.SPRINT, State.CRUSH]:
		frame = 5
	meter_back.region_rect = Rect2(w * frame, 0.0, w, h)
	if state == State.FOLLOW and frame < 4:
		var fill := (progress - frame) * h
		meter_front.region_rect = Rect2(w * (frame+1), h-fill, w, fill)
		meter_front.position.y = -(h-fill) * meter_front.pixel_size * 0.5
		meter_front.visible = fill > 0.0

func pose(pair: PackedVector3Array) -> void:
	var span := pair[1] - pair[0]
	var d := maxf(0.15, span.length()) * 1.5
	var axis := span.normalized() if span.length_squared() > 0.000001 else Vector3.UP
	hunk.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, axis)) * Basis.from_scale(Vector3(d*0.25,d*0.5,d*0.25)), (pair[0]+pair[1])*0.5)
	glow.global_position = hunk.global_position

func advance(delta: float, game, trail, force_spawn := false) -> void:
	immunity = maxf(0.0, immunity-delta)
	next_spawn -= delta
	var current := PackedVector3Array([game.hands[0].position, game.hands[1].position])
	var velocities := PackedVector3Array([Vector3.ZERO,Vector3.ZERO])
	if hand_ready:
		for i in 2:
			velocities[i] = game.hands[i].global_basis.orthonormalized() * Vector3.ZERO + (current[i]-previous_hands[i])/maxf(delta,0.000001)
			velocities[i] = game.hands[i].get_parent().global_basis.orthonormalized() * velocities[i]
	previous_hands = current
	hand_ready = true
	if state == State.WAIT:
		if (force_spawn or next_spawn <= 0.0) and not trail.timestamps.is_empty():
			var count := 0
			for body in trail.bodies:
				if body.visible:
					count += 1
			if force_spawn:
				count = maxi(1, count)
			if count > 0:
				next_spawn = 102.0
				limit = 25.0 + maxf(0.0, count-5)
				elapsed = 0.0
				follow_delay = trail.spacing * count
				pose(trail.pair_at(trail.clock-follow_delay))
				hunk.show()
				glow.show()
				state = State.FOLLOW
				voice(SPAWN)
				theme = voice(MUSIC,true)
	elif state in [State.FOLLOW,State.ENRAGING,State.SPRINT]:
		if state == State.FOLLOW:
			elapsed += delta
			pose(trail.pair_at(trail.clock-follow_delay))
		var threshold := minf(30.0,5.0+elapsed)
		for i in 2:
			# Locomotion contributes a quarter of player speed to punch strength.
			if not game.hand_visuals[i].visible or velocities[i].length() + game.rig.velocity.length() * 0.25 < threshold:
				continue
			var point: Vector3 = game.hand_visuals[i].global_position
			var local := hunk.to_local(point)
			var previous := hunk.to_local(point-velocities[i]*delta)
			if Geometry3D.get_closest_point_to_segment(Vector3.ZERO,previous,local).length_squared() <= 1.2:
				collect(velocities[i])
				present_meter()
				return
		if state == State.FOLLOW and elapsed >= limit:
			state = State.ENRAGING
			stop_theme()
			cue = voice(ENRAGE)
		elif state == State.ENRAGING and not is_instance_valid(cue):
			state = State.SPRINT
			theme = voice(RAGE_MUSIC,true)
		elif state == State.SPRINT:
			var target: Vector3 = game.head.global_position - Vector3.UP * game.body_depth * 0.5
			hunk.global_position = hunk.global_position.move_toward(target,150.0*delta)
			glow.global_position = hunk.global_position
			if hunk.global_position.distance_squared_to(target) <= 0.5 ** 2:
				begin_crush(game)
	elif state == State.RAGDOLL:
		elapsed += delta
		rag_velocity += Vector3.DOWN*9.8*delta
		hunk.global_position += rag_velocity*delta
		hunk.rotate_x(delta*5.0)
		glow.global_position = hunk.global_position
		if elapsed >= 12.0 or game.geometry.is_below_void(hunk.global_position):
			state = State.WAIT
			hunk.hide()
			glow.hide()
	present_meter()

func collect(velocity: Vector3) -> void:
	stop_theme()
	if is_instance_valid(cue):
		cue.queue_free()
	voice(COLLECT)
	state = State.RAGDOLL
	elapsed = 0.0
	immunity = 12.0
	rag_velocity = velocity

func begin_crush(game) -> void:
	state = State.CRUSH
	crushing = true
	crush_elapsed = 0.0
	game.pain_haptics.pin_started()
	stop_theme()
	if game.grindrails:
		game.grindrails.detach()
	crush_origin = game.rig.global_position
	var feet: Vector3 = game.head.global_position - Vector3.UP*game.body_depth
	var space := get_world_3d().direct_space_state
	var best := INF
	crush_destination = crush_origin
	for tile in game.geometry.get_node("Chunks").get_children():
		if tile.has_meta(&"collapsed"):
			continue
		for body in tile.get_children():
			if not body is StaticBody3D:
				continue
			var visual := body.get_child(1) as MeshInstance3D
			if not visual:
				continue
			var bounds: AABB = visual.global_transform * visual.get_aabb()
			var p := feet.clamp(bounds.position,bounds.end)
			var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x,bounds.end.y+0.1,p.z),Vector3(p.x,bounds.position.y-0.1,p.z),1)
			var hit := space.intersect_ray(ray)
			if not hit.is_empty() and hit.normal.y > 0.5:
				var dist: float = feet.distance_squared_to(hit.position)
				if dist < best:
					best = dist
					crush_destination = crush_origin + hit.position-feet
	game.port.reset_motion()
	game.rig.velocity = Vector3.ZERO
	shielded_crush = game.shield_blocks_hit()
	crush_hands.clear()
	crush_hand_count = 0
	var split: bool = game.traversal_upgrades.has(&"nano_fiber")
	var tolerate: bool = game.traversal_upgrades.has(&"high_pain_tolerance")
	for i in 2:
		if game.port.lost_hands[i]:
			continue
		var protected_hand: bool = game.shield_blocks_hit(i) if split else shielded_crush
		if not protected_hand and (not shielded_crush or tolerate):
			crush_hands.append(i)
	crush_hands.shuffle()
	crush_hand_count = crush_hands.size()
	if not shielded_crush:
		game.start_death_audio(&"")
		death_audio = voice(DEATH)

func advance_crush(delta: float, game) -> void:
	crush_elapsed += delta
	game.pain_haptics.pin_progress(clampf(crush_elapsed / PIN_SECONDS, 0.0, 1.0))
	game.rig.velocity = Vector3.ZERO
	var progress := clampf(crush_elapsed/PIN_SECONDS,0.0,1.0)
	game.rig.global_position = crush_origin.lerp(crush_destination,progress*progress)
	hunk.global_position = game.head.global_position
	glow.global_position = hunk.global_position
	# Start each removal two seconds after the previous one, once pinned.
	var performed := crush_hand_count - crush_hands.size()
	while not crush_hands.is_empty() and crush_elapsed >= PIN_SECONDS + HAND_INTERVAL * (performed + 1):
		var index: int = crush_hands.pop_front()
		if not game.port.lost_hands[index]:
			animate_hand_crush(game, index)
		performed += 1
	if shielded_crush:
		var release_at := PIN_SECONDS + HAND_INTERVAL * crush_hand_count + (HAND_CRUSH_SECONDS if crush_hand_count > 0 else 0.0)
		if crush_elapsed >= release_at:
			var impact_audio := voice(DEATH)
			impact_audio.play(maxf(0.0, DEATH.get_length() - 8.0))
			game.port.reset_motion()
			game.rig.velocity = Vector3.UP * 50.0 - game.head.global_basis.z.normalized() * 10.0
			crushing = false
			shielded_crush = false
			state = State.WAIT
			hunk.hide()
			glow.hide()
			present_meter()
		return
	var impact := maxf(0.0,DEATH.get_length()-8.0)
	if crush_elapsed >= impact:
		game.death_quad.material_override.set_shader_parameter("operator_flash",0.0)
		game.death_quad.material_override.set_shader_parameter("opacity",1.0)
		game.death_quad.show()
	if crush_elapsed >= impact+4.0:
		crushing = false
		game.end_run(&"",true)
		# Skip the normal spoken death quote; retain the remaining death audio.
		game.death_black_remaining = 4.0
		game.death_fade_in_elapsed = 1.0

func _exit_tree() -> void:
	for node in [meter_back,meter_front]:
		if is_instance_valid(node):
			node.queue_free()


# The player hands are abstract game meshes; animate a detached copy without
# altering the tracking rig or the original mesh resource.
func animate_hand_crush(game, index: int) -> void:
	var hand: MeshInstance3D = game.hand_visuals[index]
	var prop := MeshInstance3D.new()
	prop.mesh = hand.mesh
	prop.material_override = hand.material_override
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(prop)
	prop.top_level = true
	prop.global_transform = hand.global_transform
	var start := prop.global_position
	var target := hunk.global_position + Vector3.DOWN * 0.25
	var original_scale := prop.scale
	game.lose_hand(index, &"hunk", Vector3.ZERO, null)
	var animation := create_tween()
	animation.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	animation.tween_property(prop, "global_position", target, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	animation.tween_property(prop, "scale", original_scale * Vector3(1.25, 0.03, 1.25), 0.12)
	animation.tween_property(prop, "scale", Vector3.ZERO, 0.1)
	animation.tween_callback(prop.queue_free)
