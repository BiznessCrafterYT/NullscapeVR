extends Node3D

const LOCK_SECONDS := 2.5
const FALL_SECONDS := 1.5
const FALL_HEIGHT := 32.0
const INDICATORS := [preload("res://icbm/target.png"), preload("res://icbm/target_large.png"), preload("res://icbm/target_max.png")]
const MISSILES := [preload("res://icbm/missile.png"), preload("res://icbm/missile_large.png")]
const WARNING := preload("res://icbm/indicator.ogg")
const WARNING_MAX := preload("res://icbm/ICBM_Bigger_Blast_2_warning.ogg")
const FALL := [preload("res://icbm/ICBM_falling_and_exploding.ogg"), preload("res://icbm/ICBM_BiggerBlast_Explosion.ogg"), preload("res://icbm/ICBM_Bigger_Blast_2_landing.ogg")]
const IMPACT_MAX := preload("res://icbm/ICBM_Bigger_Blast_2_exploding.ogg")

enum Phase { WAIT, LOCK, DESCENT }
var phase := Phase.WAIT
var remaining := randf_range(0.0, 5.0)
var strike_audio: AudioStreamPlayer3D
var blast_radius := 2.0
var tier := 0
var target := Node3D.new()
var indicator := Sprite3D.new()
var missile := Sprite3D.new()


func _ready() -> void:
	add_child(target)
	target.add_child(indicator)
	indicator.rotation.x = -PI * 0.5
	indicator.shaded = false
	indicator.no_depth_test = true
	indicator.hide()
	add_child(missile)
	missile.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	missile.shaded = false
	missile.hide()


func advance(delta: float, player_position: Vector3, stacks: int) -> bool:
	if phase == Phase.LOCK:
		target.global_position = player_position
	remaining -= delta
	while remaining <= 0.0:
		match phase:
			Phase.WAIT:
				tier = mini(stacks, 2)
				blast_radius = 2.0 * (1.0 + 0.30 * stacks)
				target.global_position = player_position
				indicator.texture = INDICATORS[tier]
				indicator.pixel_size = blast_radius * 2.0 / indicator.texture.get_width()
				indicator.show()
				play_at(target, WARNING_MAX if tier == 2 else WARNING)
				phase = Phase.LOCK
				remaining += LOCK_SECONDS
			Phase.LOCK:
				missile.texture = MISSILES[int(tier > 0)]
				missile.pixel_size = 3.0 * blast_radius / (2.0 * missile.texture.get_height())
				missile.show()
				var audio_anchor := Node3D.new()
				add_child(audio_anchor)
				audio_anchor.global_position = target.global_position
				strike_audio = play_at(audio_anchor, FALL[tier])
				strike_audio.finished.connect(audio_anchor.queue_free)
				phase = Phase.DESCENT
				remaining += FALL_SECONDS
			Phase.DESCENT:
				if tier == 2:
					var impact := Node3D.new()
					add_child(impact)
					impact.global_position = target.global_position
					strike_audio = play_at(impact, IMPACT_MAX)
					strike_audio.finished.connect(impact.queue_free)
				indicator.hide()
				missile.hide()
				show_blast()
				phase = Phase.WAIT
				remaining += randf_range(15.0, 20.0)
				return true
	if phase == Phase.DESCENT:
		var progress := clampf(1.0 - remaining / FALL_SECONDS, 0.0, 1.0)
		var fall_progress := pow(progress, 1.0 + 0.20 * tier)
		missile.global_position = target.global_position + Vector3.UP * (FALL_HEIGHT * (1.0 - fall_progress) + 1.3 * blast_radius / 2.0)
	return false


func show_blast() -> void:
	var flash := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = blast_radius
	sphere.height = blast_radius * 2.0
	flash.mesh = sphere
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.32, 0.06, 0.45)
	flash.material_override = material
	add_child(flash)
	flash.global_position = target.global_position
	var fade := flash.create_tween()
	fade.tween_property(material, "albedo_color:a", 0.0, 0.32)
	fade.tween_callback(flash.queue_free)


func play_at(anchor: Node3D, stream: AudioStream) -> AudioStreamPlayer3D:
	var audio := AudioStreamPlayer3D.new()
	audio.stream = stream
	audio.unit_size = 8.0
	anchor.add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()
	return audio
