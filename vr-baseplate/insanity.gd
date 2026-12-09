extends Node3D

const LEVEL := preload("res://generated_level.gd")
const ENEMY_FACING := preload("res://enemy_facing.gd")
const DURATION := 20.0
const APPEARANCE_SECONDS := 1.65
const CUES := [
	preload("res://sfx/BeaconSpawn.ogg"),
	preload("res://husk/Husk_Spawn.ogg"),
	preload("res://telefragger/Teleport.mp3"),
	preload("res://icbm/ICBM_NuclearBomb_Explosion.ogg"),
]

var remaining := 0.0
var start_sound := AudioStreamPlayer.new()
var next_cue := 0.0
var appearance_time := 0.0
var appearance: Node3D
var active_sound: AudioStreamPlayer3D
var previous_cue := -1


func _ready() -> void:
	start_sound.stream = preload("res://sfx/LRS_StartSound.mp3")
	add_child(start_sound)


func trigger(duration := DURATION) -> void:
	if remaining <= 0.0:
		next_cue = 0.0
		start_sound.play()
	remaining = maxf(remaining, duration)


func advance(delta: float, feet: Vector3, forward: Vector3) -> void:
	if appearance:
		appearance_time += delta
		if appearance_time >= APPEARANCE_SECONDS:
			clear_appearance()
		elif appearance is Sprite3D:
			appearance.frame = int(appearance_time * 5.0) % 2
			ENEMY_FACING.update(appearance)
	if remaining <= 0.0:
		return
	remaining = maxf(0.0, remaining - delta)
	if remaining <= 0.0:
		clear_appearance()
		if is_instance_valid(active_sound):
			active_sound.stop()
			active_sound.queue_free()
		return
	next_cue -= delta
	if next_cue <= 0.0:
		show_hallucination(feet, forward)
		next_cue = randf_range(2.5, 4.0)


func clear_appearance() -> void:
	if appearance:
		appearance.queue_free()
		appearance = null


func show_hallucination(feet: Vector3, forward: Vector3) -> void:
	var options := range(CUES.size())
	options.erase(previous_cue)
	var cue: int = options.pick_random()
	previous_cue = cue
	var facing := Vector3(forward.x, 0.0, forward.z).normalized()
	if facing.is_zero_approx():
		facing = Vector3.FORWARD
	var origin := feet + facing.rotated(Vector3.UP, randf_range(-0.75, 0.75)) * randf_range(3.0, 6.0)
	clear_appearance()
	match cue:
		0:
			appearance = LEVEL.make_beacon(0.25)
		1:
			var mesh := CapsuleMesh.new()
			mesh.radius = 0.3
			mesh.height = 1.25
			var surface := StandardMaterial3D.new()
			surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			surface.albedo_color = Color.BLACK
			mesh.material = surface
			var husk := MeshInstance3D.new()
			husk.mesh = mesh
			husk.rotation.z = PI * 0.5
			appearance = husk
			origin.y += 0.7
		2:
			var telefragger := Sprite3D.new()
			telefragger.texture = preload("res://telefragger/walk.png")
			telefragger.hframes = 2
			telefragger.pixel_size = 0.006
			appearance = telefragger
			origin.y += 0.7
	if appearance:
		add_child(appearance)
		appearance.global_position = origin
		appearance_time = 0.0

	var sound := AudioStreamPlayer3D.new()
	active_sound = sound
	sound.stream = CUES[cue]
	add_child(sound)
	sound.global_position = Vector3(origin.x, feet.y + 0.7, origin.z)
	sound.finished.connect(sound.queue_free)
	sound.play()
