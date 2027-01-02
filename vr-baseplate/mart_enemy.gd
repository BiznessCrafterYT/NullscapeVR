extends Node3D

const DANCE_RANGE := 3.0
const BASE_RADIUS := 0.35 * 0.8
const TURN_RATE := 0.55 * 1.75 * 1.5
var water_kind := 0
var water_inside := false
var bigger_stacks := 0
var body_scale := 1.0
var size := 1.0
var progression_growth := 0.0
var merged_marts := 1
var speed_multiplier := 1.0
var velocity := Vector3.ZERO
var dancing := false
var beacon := false
var beacon_intro_pending := false
var sprite := AnimatedSprite3D.new()
var bubble := MeshInstance3D.new()
var glow: OmniLight3D
var merge_sound: AudioStreamPlayer3D

func _ready() -> void:
	if water_kind != 0:
		setup_water()
		return
	sprite.sprite_frames = preload("res://mart/animations.tres")
	sprite.scale = Vector3.ONE * size * size_factor()
	sprite.pixel_size = BASE_RADIUS * 2.0 / 120.0
	add_child(sprite)
	sprite.animation_finished.connect(refresh_expression)
	sprite.play(&"idle")
	glow = OmniLight3D.new()
	glow.light_color = Color("#4a96ff")
	glow.omni_range = 2
	glow.light_energy = 0.6
	add_child(glow)
	var sphere := SphereMesh.new()
	sphere.radius = BASE_RADIUS
	sphere.height = BASE_RADIUS * 2.0
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.24, 0.65, 1.0, 0.18)
	sphere.material = mat
	bubble.mesh = sphere
	bubble.hide()
	add_child(bubble)
	var ambience := AudioStreamPlayer3D.new()
	var stream := preload("res://mart/MartLoop.mp3").duplicate() as AudioStreamMP3
	stream.loop = true
	ambience.stream = stream
	ambience.volume_db = -15
	add_child(ambience)
	ambience.play()
	merge_sound = AudioStreamPlayer3D.new()
	merge_sound.stream = preload("res://mart/Mart_Merge.ogg")
	add_child(merge_sound)

func radius() -> float:
	if water_kind != 0:
		return 3.0
	return BASE_RADIUS * size * size_factor()

func advance(delta: float, target: Vector3, grounded: bool, arms_up: bool, just_raised: bool) -> void:
	if water_kind != 0:
		global_position = global_position.move_toward(target, 2.5 * delta)
		return
	var offset := target - global_position
	var can_dance := grounded and arms_up and offset.length() <= DANCE_RANGE + radius()
	var next_dance := can_dance and (dancing or just_raised)
	if dancing != next_dance:
		dancing = next_dance
		update_loop()
	var merge_speed := 1.0 + 0.5 * (merged_marts - 1)
	var speed := merge_speed * speed_multiplier * (0.15 if dancing else 1.0)
	if dancing:
		velocity = velocity.limit_length(speed)
	var desired := offset.normalized()
	var heading := velocity.normalized()
	if not heading.is_zero_approx() and not desired.is_zero_approx():
		var axis := heading.cross(desired)
		if axis.is_zero_approx():
			axis = heading.cross(Vector3.RIGHT if absf(heading.x) < 0.9 else Vector3.UP)
		desired = heading.rotated(axis.normalized(), minf(heading.angle_to(desired), TURN_RATE * delta))
	var target_speed := speed if not offset.is_zero_approx() else 0.0
	velocity = desired * move_toward(velocity.length(), target_speed, 0.55 * merge_speed * speed_multiplier * delta)
	global_position += velocity * delta

func size_factor() -> float:
	return body_scale * (1.0 + 0.5 * bigger_stacks)

func hunger_size() -> float:
	# Water Planet sprites are fixed-size (3 m radius), unlike ordinary Marts.
	return radius() if water_kind != 0 else size * size_factor()

func max_size() -> float:
	return 10.0 + progression_growth + 5.0 * bigger_stacks

func grow(other) -> void:
	size = minf(max_size(), size + other.size)
	merged_marts += other.merged_marts
	sprite.scale = Vector3.ONE * size * size_factor()
	bubble.scale = Vector3.ONE * size * size_factor()
	bubble.visible = size >= 6
	sprite.stop()
	sprite.play(&"merge")
	merge_sound.play()

func open_beacon(_where: Vector3) -> void:
	beacon = true
	beacon_intro_pending = true
	if sprite.animation != &"merge" or not sprite.is_playing():
		refresh_expression()

func refresh_expression() -> void:
	if beacon_intro_pending:
		beacon_intro_pending = false
		sprite.play(&"beacon_open")
	else:
		sprite.play(&"dance" if dancing else (&"beacon_idle" if beacon else &"idle"))

func update_loop() -> void:
	if sprite.animation not in [&"merge", &"beacon_open"] or not sprite.is_playing():
		refresh_expression()


func _process(_delta: float) -> void:
	preload("res://enemy_facing.gd").update(sprite)


func setup_water() -> void:
	var texture: Texture2D = preload("res://mart/water/blue.png") if water_kind > 0 else preload("res://mart/water/pink.png")
	var frames := SpriteFrames.new()
	frames.add_frame(&"default", texture)
	sprite.sprite_frames = frames
	sprite.pixel_size = 6.0 / float(texture.get_width())
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	sprite.play(&"default")
	var sphere := SphereMesh.new()
	sphere.radius = 9.0
	sphere.height = 18.0
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(0.12, 0.45, 1.0, 0.2) if water_kind > 0 else Color(1.0, 0.15, 0.55, 0.2)
	sphere.material = material
	bubble.mesh = sphere
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bubble)
	var ambience := AudioStreamPlayer3D.new()
	var stream := preload("res://mart/water/Water_Planet_Ambience.ogg").duplicate() as AudioStreamOggVorbis
	stream.loop = true
	ambience.stream = stream
	ambience.unit_size = 9.0
	ambience.max_distance = 36.0
	ambience.volume_db = -15.0
	add_child(ambience)
	ambience.play()

