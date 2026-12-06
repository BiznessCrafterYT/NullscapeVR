extends Node3D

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
const DASH_RADIUS := 4.0
const MIN_DASH_HEIGHT := 1.0
const OPENING_DELAY := 8.0
const VOLLEY_INTERVAL := 6.0
const FIRST_SHOT_DELAY := 1.0
const SHOTS_PER_VOLLEY := 3
const SHOT_INTERVAL := 0.35
const ENRAGED_SHOT_INTERVAL := 0.2

var shotgun := false
var enraged := false
var remaining := OPENING_DELAY
var opening_dash := true
var dash_left := 0.0
var shots_pending := 0
var next_shot := 0.0
var dash_from := Vector3.ZERO
var dash_offset := Vector3.UP * DASH_RADIUS
var animation_time := 0.0
var animation_frames := 60
var sprite := Sprite3D.new()
var projectiles: Array[Dictionary] = []
var bullet_mesh := SphereMesh.new()
var bullet_shape := SphereShape3D.new()
var trail_mesh := ImmediateMesh.new()


func _ready() -> void:
	sprite.shaded = false
	sprite.pixel_size = 0.012
	sprite.hframes = 8
	add_child(sprite)
	set_art(IDLE, 60)
	var pink := StandardMaterial3D.new()
	pink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pink.albedo_color = Color("#ff589b")
	bullet_mesh.radius = BULLET_RADIUS
	bullet_mesh.height = 2.0 * BULLET_RADIUS
	bullet_mesh.material = pink
	bullet_shape.radius = BULLET_RADIUS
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
	if shots_pending > 0 and shots_pending < SHOTS_PER_VOLLEY:
		next_shot *= ENRAGED_SHOT_INTERVAL / SHOT_INTERVAL
	set_art(RAGE, 59)
	play_cue(ENRAGES.pick_random(), global_position)


func advance(delta: float, player: Vector3, velocity: Vector3, probes: PackedVector3Array, contacts: Dictionary = {}) -> bool:
	var space := get_world_3d().direct_space_state
	var hit := advance_projectiles(delta, probes, space, contacts)
	var elapsed := delta * speed_factor()
	if dash_left > 0.0:
		dash_left = maxf(0.0, dash_left - elapsed)
		var destination := player + dash_offset
		global_position = dash_from.lerp(destination, smoothstep(0.0, DASH_TIME, DASH_TIME - dash_left))
		if dash_left == 0.0:
			shots_pending = SHOTS_PER_VOLLEY
			next_shot = FIRST_SHOT_DELAY
			remaining = VOLLEY_INTERVAL
	else:
		if shots_pending > 0:
			next_shot -= delta
			while shots_pending > 0 and next_shot <= 0.000001:
				shoot(player, velocity, shots_pending == SHOTS_PER_VOLLEY)
				shots_pending -= 1
				next_shot += shot_interval()
		remaining -= delta if opening_dash else elapsed
		if remaining <= 0.000001:
			opening_dash = false
			dash_from = global_position
			dash_offset = approach_offset(dash_from - player)
			dash_left = DASH_TIME
			play_cue(MOVES.pick_random(), global_position)
	return hit


func shot_interval() -> float:
	return ENRAGED_SHOT_INTERVAL if enraged else SHOT_INTERVAL


static func approach_offset(from_player: Vector3) -> Vector3:
	var direction := from_player.normalized()
	if direction.y * DASH_RADIUS >= MIN_DASH_HEIGHT:
		return direction * DASH_RADIUS
	var horizontal := Vector3(direction.x, 0.0, direction.z).normalized()
	if horizontal.is_zero_approx():
		horizontal = Vector3.FORWARD
	var horizontal_radius := sqrt(DASH_RADIUS ** 2 - MIN_DASH_HEIGHT ** 2)
	return horizontal * horizontal_radius + Vector3.UP * MIN_DASH_HEIGHT


func shoot(player: Vector3, velocity: Vector3, first_shot: bool) -> void:
	set_art(FIRE, 50)
	var spread_shot := shotgun and first_shot
	play_cue(SHOTGUN_SHOT if spread_shot else NORMAL_SHOT, global_position)
	var speed := BULLET_SPEED * speed_factor()
	var travel := global_position.distance_to(player) / speed
	var direction := global_position.direction_to(player + velocity * minf(travel, 0.65))
	if direction.is_zero_approx():
		direction = -dash_offset.normalized()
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
		var fraction := 0.0 if inside else space.cast_motion(query)[0]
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
			if fraction < 1.0:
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


func _process(delta: float) -> void:
	FACING.update(sprite)
	animation_time += delta * speed_factor()
	var frame := floori(animation_time * 28.0)
	if frame >= animation_frames and sprite.texture != IDLE:
		set_art(IDLE, 60)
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
