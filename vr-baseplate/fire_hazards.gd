extends Node3D

signal exposed(effect: StringName, seconds: float)

const HEAT_RADIUS := 15.0
const HEAT_THRESHOLD := 5.0
const HEAT_SPEED := 20.0
const FIELD_SECONDS := 12.0
const SHRAPNEL_SECONDS := 8.0
const SHRAPNEL_SPEED := 10.0
const PROJECTILE_RADIUS := 0.5
const FIRE_DURATION := 7.0
const POOL_HIT := preload("res://sfx/ScorchedEarth_Hit.ogg")
const POOL_BURNING := preload("res://sfx/Scorchedearth_burning.mp3")
const EFFECTS: Array[StringName] = [&"insanity", &"flesh", &"fire", &"concussion"]
const PALETTES := {
	&"insanity": [Color("#ffffff"), Color("#e1e5ef"), Color("#f2f4f8")],
	&"flesh": [Color("#ff5a61"), Color("#eb182e"), Color("#ff3842")],
	&"concussion": [Color("#fff69a"), Color("#ffe045"), Color("#fff067")],
}
var heat_waves: Array[Dictionary] = []
var pools: Array[Dictionary] = []
var fragments: Array[Dictionary] = []


func launch_heat_wave(origin: Vector3, target: Vector3) -> void:
	var visual := sphere(Color("#ff8149"))
	visual.global_position = origin
	heat_waves.append({"visual": visual, "target": target, "age": -1.0,
		"inside_for": 0.0, "applied": false})


func add_fire_pool(center: Vector3, radius: float, magic: bool) -> AudioStreamPlayer3D:
	var effect: StringName = EFFECTS.pick_random() if magic else &"fire"
	var visual := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	cylinder.height = 2.0
	cylinder.radial_segments = 40
	visual.mesh = cylinder
	visual.scale = Vector3(radius * 2.0, 1.0, radius * 2.0)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://fire_pool.gdshader")
	if PALETTES.has(effect):
		var colors: Array = PALETTES[effect]
		material.set_shader_parameter("orange_light", colors[0])
		material.set_shader_parameter("orange_dark", colors[1])
		material.set_shader_parameter("orange_mid", colors[2])
	visual.material_override = material
	add_child(visual)
	visual.global_position = center
	pools.append({"visual": visual, "radius": radius, "age": 0.0,
		"touching": false, "effect": effect, "seed": randf_range(0.0, 2047.0)})
	var burning := POOL_BURNING.duplicate() as AudioStreamMP3
	burning.loop = true
	play_pool_audio(visual, burning, radius)
	return play_pool_audio(visual, POOL_HIT, radius * 2.0)


func play_pool_audio(pool: Node3D, stream: AudioStream, distance: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.unit_size = distance
	player.max_distance = distance * 5.0
	player.max_db = 0.0
	pool.add_child(player)
	player.top_level = true
	player.global_transform = Transform3D(Basis.IDENTITY, pool.global_position)
	player.play()
	return player


func launch_shrapnel(center: Vector3, directions: PackedVector3Array) -> void:
	for direction in directions:
		var visual := sphere(Color("#ff4e27"))
		visual.global_position = center
		fragments.append({"visual": visual, "direction": direction, "age": 0.0, "hit": false})


func sphere(color: Color) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	var form := SphereMesh.new()
	form.radial_segments = 20
	form.rings = 10
	visual.mesh = form
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	return visual


func advance(delta: float, waist: Vector3, probes: PackedVector3Array, photosensitivity: bool, spirit_active := false) -> void:
	for wave in heat_waves.duplicate():
		var visual: MeshInstance3D = wave.visual
		if wave.age < 0.0:
			visual.global_position = visual.global_position.move_toward(wave.target, HEAT_SPEED * delta)
			if visual.global_position.is_equal_approx(wave.target):
				wave.age = 0.0
				visual.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				visual.material_override.albedo_color.a = 0.18
			continue
		wave.age += delta
		var radius := lerpf(PROJECTILE_RADIUS, HEAT_RADIUS, minf(wave.age, 1.0))
		visual.scale = Vector3.ONE * (radius / PROJECTILE_RADIUS)
		if waist.distance_squared_to(visual.global_position) <= radius ** 2:
			wave.inside_for += delta
			if wave.inside_for >= HEAT_THRESHOLD and not wave.applied:
				wave.applied = true
				exposed.emit(&"fire", FIRE_DURATION)
		else:
			wave.inside_for = 0.0
			wave.applied = false
		if wave.age >= FIELD_SECONDS:
			visual.queue_free()
			heat_waves.erase(wave)

	for pool in pools.duplicate():
		pool.age += delta
		var visual: MeshInstance3D = pool.visual
		if pool.age >= FIELD_SECONDS:
			visual.queue_free()
			pools.erase(pool)
			continue
		var material := visual.material_override as ShaderMaterial
		material.set_shader_parameter("grid_time", pool.seed + pool.age)
		material.set_shader_parameter("solid_color", photosensitivity)
		if spirit_active and pool.effect in [&"fire", &"flesh"]:
			# Returning into this pool counts as a new contact.
			pool.touching = false
			continue
		var inside := false
		for probe in probes:
			var offset := probe - visual.global_position
			if absf(offset.y) <= 1.0 and Vector2(offset.x, offset.z).length_squared() <= pool.radius ** 2:
				inside = true
				break
		if inside and not pool.touching:
			exposed.emit(pool.effect, 3.5 if pool.effect == &"concussion" else FIRE_DURATION)
		pool.touching = inside

	for fragment in fragments.duplicate():
		var visual: MeshInstance3D = fragment.visual
		var previous := visual.global_position
		var step := minf(delta, SHRAPNEL_SECONDS - fragment.age)
		fragment.age += step
		visual.global_position += fragment.direction * SHRAPNEL_SPEED * step
		if not spirit_active and not fragment.hit:
			for probe in probes:
				var closest := Geometry3D.get_closest_point_to_segment(probe, previous, visual.global_position)
				if closest.distance_squared_to(probe) <= PROJECTILE_RADIUS ** 2:
					fragment.hit = true
					exposed.emit(&"fire", 5.0)
					break
		if fragment.age >= SHRAPNEL_SECONDS:
			visual.queue_free()
			fragments.erase(fragment)
