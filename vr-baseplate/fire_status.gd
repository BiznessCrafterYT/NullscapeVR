extends MeshInstance3D

const MIN_WASH := 0.1
const BLIND_SECONDS := 0.5
const AIR_CLEAR_SECONDS := 1.5
const EXTINGUISH_SECONDS := 0.2

var active := false
var remaining := 0.0
var opacity := 0.0
var palette_time := 0.0
var fade_remaining := 0.0
var fade_from := 0.0
var wash_target := 0.0
var wash_duration := EXTINGUISH_SECONDS
var screen := ShaderMaterial.new()
var burning_audio := AudioStreamPlayer.new()


func _ready() -> void:
	mesh = QuadMesh.new()
	screen.shader = preload("res://fire_wash.gdshader")
	screen.render_priority = 124
	material_override = screen
	extra_cull_margin = 4.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.z = -0.5
	var burning := preload("res://sfx/On_Fire.ogg").duplicate() as AudioStreamOggVorbis
	burning.loop = true
	burning_audio.stream = burning
	burning_audio.volume_db = linear_to_db(0.75)
	add_child(burning_audio)
	hide()


func set_active(enabled: bool) -> void:
	if active == enabled:
		return
	active = enabled
	if not enabled:
		remaining = 0.0
	if active:
		opacity = maxf(opacity, MIN_WASH)
		palette_time = float(randi_range(0, 2047))
		burning_audio.play()
	else:
		burning_audio.stop()
		fade_to(0.0, EXTINGUISH_SECONDS)


func ignite(duration: float) -> void:
	if active or duration <= 0.0:
		return
	remaining = duration
	set_active(true)


func reset() -> void:
	burning_audio.stop()
	active = false
	remaining = 0.0
	fade_remaining = 0.0
	wash_target = 0.0
	opacity = 0.0
	hide()


func advance(delta: float, grounded: bool, photosensitivity: bool) -> void:
	if remaining > 0.0:
		remaining = maxf(0.0, remaining - delta)
		if remaining == 0.0:
			set_active(false)
	if active:
		var target := 1.0 if grounded else MIN_WASH
		if target != wash_target:
			fade_to(target, BLIND_SECONDS if grounded else AIR_CLEAR_SECONDS)
	if fade_remaining > 0.0:
		fade_remaining = maxf(0.0, fade_remaining - delta)
		opacity = lerpf(wash_target, fade_from, fade_remaining / wash_duration)
	if opacity <= 0.0:
		hide()
		return
	palette_time += delta
	screen.set_shader_parameter("grid_time", palette_time)
	screen.set_shader_parameter("opacity", opacity)
	screen.set_shader_parameter("solid_color", photosensitivity)
	show()


func fade_to(target: float, duration: float) -> void:
	fade_from = opacity
	wash_target = target
	wash_duration = duration
	fade_remaining = duration
