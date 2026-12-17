extends Node3D

const RIFT := preload("res://oblivion/rift.png")
const PARTICLES := preload("res://oblivion/particles.png")
const METER_EMPTY := preload("res://oblivion/meter_empty.png")
const METER_FULL := preload("res://oblivion/meter_full.png")
const ATTACK := preload("res://oblivion/attacking.ogg")
const DEATH := preload("res://oblivion/death.ogg")
const AMBIENCE := preload("res://oblivion/ambience.ogg")
const ACTIVE_SECONDS := 30.0
const INACTIVE_SECONDS := 120.0
const GRACE_SECONDS := 2.0
const EXPOSURE_SECONDS := 3.0
const RECOVERY_SECONDS := 6.0
const IMPACT_SECONDS := 3.0
var remaining := 0.0
var active := false
var grace := 0.0
var meter := 0.0
var hand_meters := [0.0, 0.0]
const PARTICLE_SCROLL_SPEED := 3.0
var killing := false
var death_elapsed := 0.0
var hover_position := Vector3.ZERO
var rift: MeshInstance3D
var overlay: MeshInstance3D
var overlay_mat: ShaderMaterial
var particle_scroll := 0.0
var meter_back: Sprite3D
var meter_front: Sprite3D
var ambience: AudioStreamPlayer
var attack: AudioStreamPlayer
var death: AudioStreamPlayer
var rail_columns: Dictionary = {}
var glow_hands: Array[MeshInstance3D] = []


func global_audio(stream: AudioStream) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.stream = stream
	add_child(voice)
	return voice


func setup(game) -> void:
	remaining = randf_range(60.0, 150.0)
	ambience = global_audio(AMBIENCE)
	attack = global_audio(ATTACK)
	attack.pitch_scale = ATTACK.get_length() / EXPOSURE_SECONDS
	death = global_audio(DEATH)
	var loop := AMBIENCE.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	loop.loop_offset = 13.0
	ambience.stream = loop
	rift = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(500.0, 500.0)
	rift.mesh = plane
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.albedo_texture = RIFT
	rift.material_override = surface
	rift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rift)
	rift.global_position = game.geometry.to_global(Vector3(0.0, game.geometry.lowest_map_y - game.geometry.VOID_DEPTH, 0.0))
	rift.hide()
	overlay = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(3.0, 3.0)
	overlay.mesh = quad
	overlay_mat = ShaderMaterial.new()
	overlay_mat.shader = preload("res://oblivion/particles.gdshader")
	overlay_mat.set_shader_parameter("particle_texture", PARTICLES)
	overlay_mat.render_priority = 110
	overlay.material_override = overlay_mat
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.head.add_child(overlay)
	overlay.position = Vector3(0.0, 0.0, -0.7)
	overlay.hide()
	meter_back = make_meter(game.wrist_anchors[0], METER_EMPTY)
	meter_front = make_meter(game.wrist_anchors[0], METER_FULL)
	meter_front.region_enabled = true
	meter_front.centered = false
	meter_front.position.z += 0.002
	meter_back.hide()
	meter_front.hide()
	for hand in game.hand_visuals:
		var shell := MeshInstance3D.new()
		shell.mesh = hand.mesh
		var shine := StandardMaterial3D.new()
		shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shine.albedo_color = Color(1.0, 0.8, 1.0)
		shine.emission_enabled = true
		shine.emission = Color(1.0, 0.6, 1.0)
		shell.material_override = shine
		shell.scale = Vector3.ONE * 1.03
		hand.add_child(shell)
		shell.hide()
		glow_hands.append(shell)
	if game.grindrails:
		for rail in game.grindrails.rails:
			var points: PackedVector3Array = rail.curve.get_baked_points()
			for i in range(1, points.size()):
				var a := points[i - 1]
				var b := points[i]
				var lo := Vector2i((Vector2(minf(a.x,b.x), minf(a.z,b.z)) - Vector2.ONE).floor())
				var hi := Vector2i((Vector2(maxf(a.x,b.x), maxf(a.z,b.z)) + Vector2.ONE).floor())
				for x in range(lo.x, hi.x + 1):
					for z in range(lo.y, hi.y + 1):
						var cell := Vector2i(x,z)
						if not rail_columns.has(cell):
							rail_columns[cell] = []
						rail_columns[cell].append([a,b])


func make_meter(parent: Node3D, texture: Texture2D) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.pixel_size = 0.00065
	sprite.shaded = false
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	parent.add_child(sprite)
	sprite.position = Vector3(-0.13, 0.0, 0.0)
	return sprite


func covered(game, point: Vector3) -> bool:
	if game.grindrails and game.grindrails.riding:
		return true
	var bottom := rift.global_position.y
	if point.y <= bottom:
		return false
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(point, Vector3(point.x, bottom, point.z), 1)
	var chunks: Node = game.geometry.get_node("Chunks")
	for i in 16:
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			break
		if chunks.is_ancestor_of(hit.collider):
			var tile: Node = hit.collider
			while tile.get_parent() != chunks:
				tile = tile.get_parent()
			if not tile.has_meta(&"collapsed"):
				return true
		var excluded := ray.exclude
		excluded.append(hit.rid)
		ray.exclude = excluded
	if game.traversal:
		for object in game.traversal.entries:
			if not is_instance_valid(object) or object.is_queued_for_deletion():
				continue
			var kind: StringName = game.traversal.entries[object]
			if kind not in [&"jump_pad", &"grapple_point", &"seamine"]:
				continue
			var p: Vector3 = object.global_position
			var radius: float = game.traversal.object_size(kind) * 0.5
			if point.y >= p.y - radius and Vector2(point.x - p.x, point.z - p.z).length_squared() <= radius * radius:
				return true
	var cell := Vector2i(Vector2(point.x,point.z).floor())
	for segment in rail_columns.get(cell, []):
		var a: Vector3 = segment[0]
		var b: Vector3 = segment[1]
		var h := Vector2(b.x-a.x,b.z-a.z)
		var t := clampf(Vector2(point.x-a.x,point.z-a.z).dot(h) / maxf(h.length_squared(),0.000001),0.0,1.0)
		var p := a.lerp(b,t)
		if point.y >= p.y - 0.25 and Vector2(point.x-p.x,point.z-p.z).length_squared() <= 0.25 ** 2:
			return true
	return false


func present(game, exposed: bool) -> void:
	var shift: bool = is_instance_valid(game.hunk) and game.hunk.meter_active()
	meter_back.position.x = move_toward(meter_back.position.x, 0.13 if shift else -0.13, 2.6 * get_physics_process_delta_time())
	meter_back.visible = active or meter > 0.0
	meter_front.visible = meter_back.visible and meter > 0.0
	var size := METER_FULL.get_size()
	var filled := size.y * meter
	meter_front.region_rect = Rect2(0.0, size.y-filled, size.x, filled)
	meter_front.position.x = meter_back.position.x - size.x * meter_front.pixel_size * 0.5
	meter_front.position.y = meter_back.position.y - size.y * meter_front.pixel_size * 0.5 + filled * meter_front.pixel_size
	overlay.visible = exposed or killing
	overlay_mat.set_shader_parameter("opacity", lerpf(0.3, 0.9, meter) if exposed else 0.0)


func set_active(game, enabled: bool) -> void:
	active = enabled
	rift.visible = enabled
	game.player_sky.material_override.set_shader_parameter("darkness", 0.25 if enabled else 0.0)
	if enabled:
		grace = GRACE_SECONDS
		ambience.play()
	else:
		ambience.stop()
		attack.stop()


func advance(delta: float, game) -> bool:
	advance_particles(delta)
	remaining -= delta
	if remaining <= 0.0:
		set_active(game, not active)
		remaining = ACTIVE_SECONDS if active else INACTIVE_SECONDS
	grace = maxf(0.0, grace - delta)
	var feet: Vector3 = game.head.global_position - Vector3.UP * game.body_depth
	var exposed := active and grace <= 0.0 and not covered(game, feet)
	if exposed:
		if not attack.playing:
			attack.play(meter * ATTACK.get_length())
		meter = minf(1.0, meter + delta / EXPOSURE_SECONDS)
	else:
		attack.stop()
		meter = maxf(0.0, meter - delta / RECOVERY_SECONDS)
	advance_hand_exposure(delta, game)
	present(game, exposed)
	if meter < 1.0:
		return false
	attack.stop()
	if game.shield_blocks_hit():
		death.play(IMPACT_SECONDS)
		meter = 0.0
		present(game, false)
		return false
	killing = true
	death_elapsed = 0.0
	hover_position = game.rig.global_position
	game.rig.velocity = Vector3.ZERO
	game.port.gravity_scale = 0.0
	if game.grindrails:
		game.grindrails.detach()
	for shell in glow_hands:
		shell.show()
	death.play()
	return true


func advance_death(delta: float, game) -> void:
	advance_particles(delta)
	death_elapsed += delta
	game.port.gravity_scale = 0.0
	game.rig.velocity = Vector3.ZERO
	game.rig.global_position = hover_position + Vector3.UP * minf(0.5, death_elapsed / IMPACT_SECONDS * 0.5)
	overlay.show()
	overlay_mat.set_shader_parameter("opacity", lerpf(0.9, 1.0, clampf(death_elapsed / IMPACT_SECONDS,0.0,1.0)))
	if death_elapsed >= IMPACT_SECONDS:
		killing = false
		# Keep the original global death audio playing through the death screen.
		game.end_run(&"")


func hide_effects(game) -> void:
	set_active(game, false)
	overlay.hide()
	meter_back.hide()
	meter_front.hide()
	for shell in glow_hands:
		shell.hide()


func _exit_tree() -> void:
	for node in [overlay, meter_back, meter_front]:
		if is_instance_valid(node):
			node.queue_free()
	for shell in glow_hands:
		if is_instance_valid(shell):
			shell.queue_free()


func advance_particles(delta: float) -> void:
	particle_scroll = fposmod(particle_scroll + delta * PARTICLE_SCROLL_SPEED, 1.0)
	overlay_mat.set_shader_parameter("scroll_offset", particle_scroll)


func advance_hand_exposure(delta: float, game) -> void:
	if not game.traversal_upgrades.has(&"high_pain_tolerance"):
		hand_meters.fill(0.0)
		return
	for i in 2:
		if game.port.lost_hands[i]:
			hand_meters[i] = 0.0
			continue
		var exposed: bool = active and grace <= 0.0 and game.hand_visuals[i].visible and not covered(game, game.hand_visuals[i].global_position)
		if exposed:
			hand_meters[i] = minf(1.0, hand_meters[i] + delta / EXPOSURE_SECONDS)
		else:
			hand_meters[i] = maxf(0.0, hand_meters[i] - delta / RECOVERY_SECONDS)
		if hand_meters[i] >= 1.0:
			hand_meters[i] = 0.0
			if game.panic_invulnerable(i):
				continue
			if game.shield_blocks_hit(i):
				death.play(IMPACT_SECONDS)
			else:
				game.lose_hand(i, &"oblivion", Vector3.ZERO, null)
