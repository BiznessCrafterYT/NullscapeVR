extends Node3D

const IDLE := preload("res://mart/red/idle.png")
const EXPLODE := preload("res://mart/red/explode.png")
const LAUGH := preload("res://mart/red/laugh.png")
const FACING := preload("res://enemy_facing.gd")
const WINDUP := 0.65
const RESPAWN := 2.5
const RING_TIME := 0.45

enum Phase { CHASE, INFLATE, RESPAWN }
var phase := Phase.CHASE
var growth := 1.0
var remaining := 0.0
var art_time := 0.0
var laugh_remaining := 0.0
var velocity := Vector3.ZERO
var home := Vector3.ZERO
var sprite := Sprite3D.new()
var glow := OmniLight3D.new()
var ambience := AudioStreamPlayer3D.new()
var explosion := AudioStreamPlayer3D.new()


func _ready() -> void:
	home = position
	sprite.shaded = false
	sprite.pixel_size = 0.008
	sprite.hframes = 8
	add_child(sprite)
	set_art(IDLE, 10)
	glow.light_color = Color("#ff3322")
	glow.omni_range = 2.0
	glow.light_energy = 0.8
	add_child(glow)
	var loop := preload("res://mart/red/Red_Mart_Ambience.ogg").duplicate() as AudioStreamOggVorbis
	loop.loop = true
	ambience.stream = loop
	ambience.volume_db = -12.0
	add_child(ambience)
	ambience.play()
	explosion.stream = preload("res://mart/red/Red_Mart_Explosion.ogg")
	add_child(explosion)


func _process(delta: float) -> void:
	FACING.update(sprite)
	art_time += delta
	if phase == Phase.INFLATE:
		sprite.frame = mini(35, floori(art_time / WINDUP * 36.0))
	elif phase == Phase.RESPAWN:
		sprite.frame = 36 + mini(12, floori(art_time / RING_TIME * 13.0))
	elif laugh_remaining > 0.0:
		laugh_remaining = maxf(0.0, laugh_remaining - delta)
		sprite.frame = mini(66, floori(art_time * 24.0))
		if laugh_remaining <= 0.0:
			set_art(IDLE, 10)
	else:
		sprite.frame = floori(art_time * 24.0) % 80


func set_art(texture: Texture2D, rows: int) -> void:
	sprite.frame = 0
	sprite.vframes = rows
	sprite.texture = texture
	art_time = 0.0


func open_beacon(_at: Vector3) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = preload("res://mart/red/Red_Mart_laugh.ogg")
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()
	if phase == Phase.CHASE:
		laugh_remaining = 67.0 / 24.0
		set_art(LAUGH, 9)


func advance(delta: float, player: Vector3, probes: PackedVector3Array, contacts: Dictionary = {}) -> bool:
	match phase:
		Phase.CHASE:
			velocity = velocity.move_toward(global_position.direction_to(player) * 2.0 * growth, 0.55 * growth * delta)
			global_position += velocity * delta
			if global_position.distance_squared_to(player) <= (0.85 * growth) ** 2:
				phase = Phase.INFLATE
				remaining = WINDUP
				laugh_remaining = 0.0
				set_art(EXPLODE, 7)
		Phase.INFLATE:
			remaining -= delta
			sprite.scale = Vector3.ONE * growth * lerpf(1.0, 1.5, clampf(1.0 - remaining / WINDUP, 0.0, 1.0))
			if remaining <= 0.0:
				phase = Phase.RESPAWN
				remaining = RESPAWN
				art_time = 0.0
				ambience.stop()
				glow.hide()
				explosion.play()
				show_ring()
				for i in probes.size():
					if probes[i].distance_squared_to(global_position) <= growth ** 2:
						contacts[i] = Vector3.ZERO
				return not contacts.is_empty()
		Phase.RESPAWN:
			remaining -= delta
			if remaining <= RESPAWN - RING_TIME:
				sprite.hide()
			if remaining <= 0.0:
				phase = Phase.CHASE
				growth += 0.5
				position = home
				reset_physics_interpolation()
				velocity = Vector3.ZERO
				sprite.scale = Vector3.ONE * growth
				set_art(IDLE, 10)
				sprite.show()
				glow.omni_range = 2.0 * growth
				glow.show()
				ambience.unit_size = growth
				ambience.play()
	return false


func advance_hunger(delta: float, target: Vector3) -> void:
	if phase == Phase.RESPAWN:
		advance(delta, target, PackedVector3Array())
		return
	if phase != Phase.CHASE:
		phase = Phase.CHASE
		laugh_remaining = 0.0
		sprite.scale = Vector3.ONE * growth
		set_art(IDLE, 10)
	velocity = velocity.move_toward(global_position.direction_to(target) * 2.0 * growth, 0.55 * growth * delta)
	global_position += velocity * delta


func show_ring() -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.outer_radius = growth
	mesh.inner_radius = growth * 0.94
	ring.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color.RED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = material
	add_child(ring)
	var fade := ring.create_tween()
	fade.tween_property(material, "albedo_color:a", 0.0, RING_TIME)
	fade.tween_callback(ring.queue_free)

