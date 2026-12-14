extends Node3D

const Rules := preload("res://modpacks/registry.gd")

const IDLE := preload("res://guardian/idle.png")
const FIRE := preload("res://guardian/fire.png")
const RAGE := preload("res://guardian/rage.png")
const MOVES := [preload("res://guardian/Patch5_Guardian_Move.ogg"), preload("res://guardian/Patch5_Guardian_Move_2.ogg"), preload("res://guardian/Patch5_Guardian_Move_3.ogg")]
const ENRAGES := [preload("res://guardian/Guardian_Enrage.ogg"), preload("res://guardian/Guardian_enrage2.ogg")]
const NORMAL_SHOT := preload("res://guardian/Patch5_Guardian_Shoot.ogg")
const SHOTGUN_SHOT := preload("res://guardian/Patch5_Guardian_Shotgun.ogg")
const COLLIDE := preload("res://guardian/Patch5_Guardian_BulletCollide.ogg")
const FACING := preload("res://enemy_facing.gd")
const BULLET_RADIUS := 0.12
const BULLET_SPEED := 4.0
const BULLET_LIFETIME := 4.0
const DASH_TIME := 0.28
const DASH_RADIUS := 12.0
const CAMOUFLAGE_SECONDS := 0.2
const MIN_DASH_HEIGHT := 1.0
const OPENING_DELAY := 8.0
const VOLLEY_INTERVAL := 6.0
const FIRST_SHOT_DELAY := 1.0
const SHOTS_PER_VOLLEY := 3
const SHOT_INTERVAL := 0.35
const ENRAGED_SHOT_INTERVAL := 0.2

const VOID_IDLE := preload("res://voidbound/guardian/idle.webp")
const VOID_FIRE := preload("res://voidbound/guardian/fire.webp")
const VOID_RAGE := preload("res://voidbound/guardian/rage.webp")
const VOID_RAGE_IDLE := preload("res://voidbound/guardian/rage_idle.webp")
const VOID_RAGE_FIRE := preload("res://voidbound/guardian/rage_fire.webp")
const VOID_MOVES := [preload("res://voidbound/guardian/Patch5_VoidboundGuardianMove1.ogg"), preload("res://voidbound/guardian/Patch5_VoidboundGuardianMove2.ogg"), preload("res://voidbound/guardian/Patch5_VoidboundGuardianMove3.ogg")]
const VOID_SHOTS := [preload("res://voidbound/guardian/Patch5_VoidboundGuardian_Firing1.ogg"), preload("res://voidbound/guardian/Patch5_VoidboundGuardian_Firing2.ogg")]
const VOID_ENRAGES := [preload("res://voidbound/guardian/VBG_Enrage_Cry_1.ogg"), preload("res://voidbound/guardian/VBG_Enrage_Cry_2.ogg")]
const VOID_BEAMS := [preload("res://voidbound/guardian/VoidboundGuardian_Beam1.ogg"), preload("res://voidbound/guardian/VoidboundGuardian_Beam2.ogg"), preload("res://voidbound/guardian/VoidboundGuardian_Beam3.ogg")]
const BEAM_LENGTH := 30.0
const BEAM_HALF_WIDTH := 1.0
const BEAM_HALF_HEIGHT := 0.35
const BEAM_WARNING := 1.0
const BEAM_DANGER := 0.25
const BEAM_COLOR := Color("#301934")

var voidbound := false
var beams: Array[Dictionary] = []
var beam_contacts := {}
var shotgun := false
var camouflage := false
var concealment := 0.0
var enraged := false
var remaining := OPENING_DELAY
var opening_dash := true
var dash_left := 0.0
var shots_pending := 0
var next_shot := 0.0
var dash_from := Vector3.ZERO
var dash_destination := Vector3.ZERO
var dash_clearance := SphereShape3D.new()
var animation_time := 0.0
var animation_frames := 60
var sprite := Sprite3D.new()
var projectiles: Array[Dictionary] = []
var bullet_mesh := SphereMesh.new()
var bullet_shape := SphereShape3D.new()
var trail_mesh := ImmediateMesh.new()


func _ready() -> void:
	sprite.shaded = false
	sprite.pixel_size = 0.012 * (120.0 / 192.0 if voidbound else 1.0)
	sprite.hframes = 8
	add_child(sprite)
	set_idle()
	var pink := StandardMaterial3D.new()
	pink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pink.albedo_color = Color("#987cb0") if voidbound else Color("#ff589b")
	bullet_mesh.radius = BULLET_RADIUS
	bullet_mesh.height = 2.0 * BULLET_RADIUS
	bullet_mesh.material = pink
	bullet_shape.radius = BULLET_RADIUS
	dash_clearance.radius = 0.6
	var yellow := StandardMaterial3D.new()
	yellow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	yellow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	yellow.vertex_color_use_as_albedo = true
	yellow.cull_mode = BaseMaterial3D.CULL_DISABLED
	trail_mesh.surface_begin(Mesh.PRIMITIVE_LINES, yellow)
	trail_mesh.surface_set_color(Color(1.0, 0.88, 0.15, 1.0))
	trail_mesh.surface_add_vertex(Vector3.ZERO)
	trail_mesh.surface_set_color(Color(1.0, 0.88, 0.15, 0.0))
	trail_mesh.surface_add_vertex(Vector3.FORWARD)
	trail_mesh.surface_end()


func speed_factor() -> float:
	return 1.5 if enraged else 1.0


func enrage() -> void:
	if enraged:
		return
	enraged = true
	if shots_pending > 0 and shots_pending < volley_size():
		next_shot *= ENRAGED_SHOT_INTERVAL / SHOT_INTERVAL
	elif voidbound and shots_pending == volley_size():
		next_shot /= speed_factor()
	if voidbound:
		set_art(VOID_RAGE, 75)
	else:
		set_art(RAGE, 59)
	play_cue((VOID_ENRAGES if voidbound else ENRAGES).pick_random(), global_position)


func advance(delta: float, player: Vector3, velocity: Vector3, probes: PackedVector3Array, contacts: Dictionary = {}) -> bool:
	var space := get_world_3d().direct_space_state
	advance_beams(delta, probes)
	var hit := advance_projectiles(delta, probes, space, contacts)
	var elapsed := delta * speed_factor()
	if dash_left > 0.0:
		if camouflage and concealment < 1.0:
			var fade_time := minf(delta, (1.0 - concealment) * CAMOUFLAGE_SECONDS)
			update_camouflage(1.0, fade_time)
			elapsed = (delta - fade_time) * speed_factor()
		dash_left = maxf(0.0, dash_left - elapsed)
		global_position = dash_from.lerp(dash_destination, smoothstep(0.0, DASH_TIME, DASH_TIME - dash_left))
		if dash_left == 0.0:
			shots_pending = volley_size()
			next_shot = FIRST_SHOT_DELAY * (0.5 / speed_factor() if voidbound else 1.0)
			remaining = VOLLEY_INTERVAL * (0.5 if voidbound else 1.0)
			if voidbound:
				var windup := preload("res://voidbound/guardian/VoidboundGuardian_ShoopDaWhoop.ogg") if randf() < 0.02 else preload("res://voidbound/guardian/Patch5_VoidboundGuardian_Warning.ogg")
				play_cue(windup, global_position)
	else:
		if camouflage:
			update_camouflage(0.0, delta)
		if shots_pending > 0:
			next_shot -= delta
			while shots_pending > 0 and next_shot <= 0.000001:
				shoot(player, velocity, shots_pending == volley_size())
				shots_pending -= 1
				next_shot += shot_interval()
		remaining -= delta if opening_dash else elapsed
		if remaining <= 0.000001:
			dash_destination = find_dash_destination(player, space)
			if not dash_destination.is_finite():
				remaining = 0.5
				return hit
			opening_dash = false
			dash_from = global_position
			dash_left = DASH_TIME
			play_cue((VOID_MOVES if voidbound else MOVES).pick_random(), global_position)
	return hit


func volley_size() -> int:
	return SHOTS_PER_VOLLEY + int(voidbound or Rules.extreme)


func shot_interval() -> float:
	var interval := ENRAGED_SHOT_INTERVAL if enraged else SHOT_INTERVAL
	return interval * (2.0 / 3.0) if Rules.extreme and not voidbound else interval


func update_camouflage(target: float, delta: float) -> void:
	concealment = move_toward(concealment, target, delta / CAMOUFLAGE_SECONDS)
	sprite.modulate.a = 1.0 - smoothstep(0.0, 1.0, concealment)


func find_dash_destination(player: Vector3, space: PhysicsDirectSpaceState3D) -> Vector3:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = dash_clearance
	query.collision_mask = 1
	var preferred := global_position - player
	for radius in [DASH_RADIUS, 8.0, 4.0]:
		for angle in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0, PI]:
			var candidate := player + approach_offset(preferred.rotated(Vector3.UP, angle), radius)
			if candidate.distance_squared_to(global_position) < 0.25:
				continue
			query.motion = Vector3.ZERO
			query.transform.origin = candidate
			if not space.intersect_shape(query, 1).is_empty():
				continue
			query.transform.origin = global_position
			query.motion = candidate - global_position
			if space.cast_motion(query)[0] >= 1.0:
				return candidate
	return Vector3.INF


static func approach_offset(from_player: Vector3, radius := DASH_RADIUS) -> Vector3:
	var direction := from_player.normalized()
	if direction.y * radius >= MIN_DASH_HEIGHT:
		return direction * radius
	var horizontal := Vector3(direction.x, 0.0, direction.z).normalized()
	if horizontal.is_zero_approx():
		horizontal = Vector3.FORWARD
	var horizontal_radius := sqrt(radius ** 2 - MIN_DASH_HEIGHT ** 2)
	return horizontal * horizontal_radius + Vector3.UP * MIN_DASH_HEIGHT


func shoot(player: Vector3, velocity: Vector3, first_shot: bool) -> void:
	if voidbound:
		set_art(VOID_RAGE_FIRE if enraged else VOID_FIRE, 25 if enraged else 30)
	else:
		set_art(FIRE, 50)
	var spread_shot := shotgun and first_shot
	var cue: AudioStream = SHOTGUN_SHOT if spread_shot else (VOID_SHOTS.pick_random() if voidbound else NORMAL_SHOT)
	play_cue(cue, global_position)
	var speed := BULLET_SPEED * speed_factor() * (1.5 if voidbound or Rules.extreme else 1.0) * (1.5 if camouflage else 1.0)
	var travel := global_position.distance_to(player) / speed
	var direction := global_position.direction_to(player + velocity * minf(travel, 0.65))
	if direction.is_zero_approx():
		direction = Vector3.FORWARD
	spawn_bullet(direction * speed)
	if not spread_shot:
		return
	var up := Vector3.UP if absf(direction.y) < 0.98 else Vector3.RIGHT
	var frame := Basis.looking_at(direction, up)
	for i in 6:
		var angle := TAU * i / 6.0
		var spread := (frame.x * cos(angle) + frame.y * sin(angle)) / randf_range(5.0, 8.0)
		spawn_bullet((direction + spread).normalized() * speed)


func spawn_bullet(velocity: Vector3) -> void:
	var bullet := MeshInstance3D.new()
	bullet.mesh = bullet_mesh
	bullet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bullet)
	bullet.top_level = true
	bullet.global_position = global_position
	var trail := MeshInstance3D.new()
	trail.mesh = trail_mesh
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bullet.add_child(trail)
	var direction := velocity.normalized()
	var up := Vector3.UP if absf(direction.y) < 0.98 else Vector3.RIGHT
	trail.basis = Basis.looking_at(direction, up).scaled_local(Vector3(1.0, 1.0, 4.0))
	projectiles.append({"body": bullet, "trail": trail, "velocity": velocity, "time": BULLET_LIFETIME})


func advance_projectiles(delta: float, probes: PackedVector3Array, space: PhysicsDirectSpaceState3D, contacts: Dictionary = {}) -> bool:
	var player_hit := false
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = bullet_shape
	query.collision_mask = 1
	for i in range(projectiles.size() - 1, -1, -1):
		var shot := projectiles[i]
		var bullet := shot.body as MeshInstance3D
		var start := bullet.global_position
		var motion: Vector3 = shot.velocity * minf(delta, shot.time)
		query.transform = Transform3D(Basis.IDENTITY, start)
		query.motion = motion
		var inside := not space.intersect_shape(query, 1).is_empty()
		var sweep := space.cast_motion(query) if not inside else PackedFloat32Array([0.0, 0.0])
		var fraction := sweep[0] if sweep.size() >= 2 else 1.0
		var finish := start + motion * fraction
		var touched := false
		if not inside:
			for i_probe in probes.size():
				var probe := probes[i_probe]
				if probe.distance_squared_to(Geometry3D.get_closest_point_to_segment(probe, start, finish)) <= BULLET_RADIUS ** 2:
					contacts[i_probe] = shot.velocity
					touched = true
		player_hit = player_hit or touched
		shot.time -= delta
		if touched or fraction < 1.0 or shot.time <= 0.0:
			if fraction < 1.0 and not touched:
				if voidbound:
					query.motion = Vector3.ZERO
					query.transform.origin = start + motion * sweep[1] + motion.normalized() * 0.015
					var surface := space.get_rest_info(query)
					var normal: Vector3 = surface.get("normal", -motion.normalized())
					var point: Vector3 = surface.get("point", finish - normal * BULLET_RADIUS)
					if normal.is_zero_approx():
						normal = Vector3.UP
					spawn_beam(point, normal)
					play_cue(preload("res://voidbound/guardian/Patch5_VoidboundGuardian_Projectile_Impact.ogg"), point)
				else:
					play_cue(COLLIDE, finish)
			bullet.queue_free()
			projectiles.remove_at(i)
			continue
		bullet.global_position = finish
		var direction: Vector3 = shot.velocity.normalized()
		var path_length := minf(4.0, shot.velocity.length() * shot.time)
		var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(finish, finish + direction * path_length, 1))
		shot.trail.scale.z = path_length if wall.is_empty() else finish.distance_to(wall.position)
	return player_hit


func spawn_beam(point: Vector3, normal: Vector3) -> void:
	var star := Node3D.new()
	add_child(star)
	star.top_level = true
	var up_hint := Vector3.UP if absf(normal.y) < 0.98 else Vector3.RIGHT
	var right := normal.cross(up_hint).normalized()
	star.global_transform = Transform3D(Basis(right, normal, right.cross(normal)), point + normal * 0.04)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(BEAM_COLOR, 0.35)
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(BEAM_LENGTH * 2.0, 0.025, BEAM_HALF_WIDTH * 2.0)
	var axes := 6 if Rules.extreme else 4
	for i in axes:
		var bar := MeshInstance3D.new()
		bar.mesh = beam_mesh
		bar.material_override = material
		bar.rotation.y = i * PI / axes
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		star.add_child(bar)
	beams.append({"node": star, "material": material, "age": 0.0})


func advance_beams(delta: float, probes: PackedVector3Array) -> void:
	beam_contacts.clear()
	for i in range(beams.size() - 1, -1, -1):
		var beam := beams[i]
		var star := beam.node as Node3D
		var before: float = beam.age
		beam.age += delta
		if beam.age >= BEAM_WARNING and before < BEAM_WARNING + BEAM_DANGER:
			if before < BEAM_WARNING:
				var material := beam.material as StandardMaterial3D
				material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				material.albedo_color = BEAM_COLOR
				material.emission_enabled = true
				material.emission = BEAM_COLOR
				play_cue(VOID_BEAMS.pick_random(), star.global_position)
			for j in probes.size():
				if beam_contains(star.to_local(probes[j])):
					beam_contacts[j] = Vector3.ZERO
		if beam.age >= BEAM_WARNING + BEAM_DANGER:
			star.queue_free()
			beams.remove_at(i)


static func beam_contains(point: Vector3) -> bool:
	if absf(point.y) > BEAM_HALF_HEIGHT:
		return false
	var axes := 6 if Rules.extreme else 4
	for i in axes:
		var rotated := point.rotated(Vector3.UP, i * PI / axes)
		if absf(rotated.x) <= BEAM_LENGTH and absf(rotated.z) <= BEAM_HALF_WIDTH:
			return true
	return false


func set_idle() -> void:
	if voidbound:
		set_art(VOID_RAGE_IDLE if enraged else VOID_IDLE, 40)
	else:
		set_art(IDLE, 60)


func _process(delta: float) -> void:
	FACING.update(sprite)
	animation_time += delta * speed_factor()
	var frame := floori(animation_time * 28.0)
	if frame >= animation_frames:
		if sprite.texture not in [IDLE, VOID_IDLE, VOID_RAGE_IDLE]:
			set_idle()
			frame = 0
	sprite.frame = frame % animation_frames


func set_art(texture: Texture2D, frames: int) -> void:
	sprite.frame = 0
	sprite.vframes = ceili(frames / 8.0)
	sprite.texture = texture
	animation_frames = frames
	animation_time = 0.0


func play_cue(stream: AudioStream, point: Vector3) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = stream
	voice.unit_size = 7.0
	add_child(voice)
	voice.top_level = true
	voice.global_position = point
	voice.finished.connect(voice.queue_free)
	voice.play()
