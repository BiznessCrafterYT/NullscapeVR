extends Node3D

const BELL := preload("res://bell_enemy.gd")
const RADIUS := 0.36
const AURA_RADIUS := 0.75
const PERIOD := 7.0
var remaining := PERIOD
var velocity := Vector3.ZERO
var facing := Vector3.FORWARD
var sprite := Sprite3D.new()
var cue := AudioStreamPlayer.new()
var animation_time := 0.0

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

func advance(delta: float, target: Vector3, forward: Vector3, speed: float) -> void:
	var horizontal := Vector3(forward.x, 0, forward.z)
	if horizontal.length_squared() > 0.0001:
		facing = horizontal.normalized()
	var previous := remaining
	remaining -= delta
	if previous > 0.4 and remaining <= 0.4:
		cue.play()
	if remaining <= 0.0:
		global_position = target + facing * (BELL.FRONT_OFFSET + speed * 0.5)
		velocity = Vector3.ZERO
		remaining += PERIOD
	else:
		var desired := global_position.direction_to(target)
		var current_speed := move_toward(velocity.length(), 1.5, 0.55 * 2.5 * delta)
		# Steer at Mart's normalized steering rate, scaled independently of top speed.
		var direction := desired
		if not velocity.is_zero_approx() and not desired.is_zero_approx():
			var heading := velocity.normalized()
			var axis := heading.cross(desired)
			if axis.is_zero_approx():
				axis = heading.cross(Vector3.RIGHT if absf(heading.x) < 0.9 else Vector3.UP)
			direction = heading.rotated(axis.normalized(), minf(heading.angle_to(desired), 0.55 * 5.0 * 1.75 * delta))
		velocity = direction * current_speed
		global_position += velocity * delta
	animation_time = fmod(animation_time + delta, 1.0)
	sprite.frame = int(animation_time * 2)


func _process(_delta: float) -> void:
	preload("res://enemy_facing.gd").update(sprite)
