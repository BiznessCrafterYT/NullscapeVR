extends Node3D

const DANCE_RANGE := 3.0
const BASE_RADIUS := 0.35 * 0.8
const TURN_RATE := 0.55 * 1.75 * 1.5
const TURN_BONUS_PER_SIZE := 0.1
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
var merge_sound := AudioStreamPlayer3D.new()

func _ready() -> void:
	sprite.sprite_frames = preload("res://mart/animations.tres")
	sprite.scale = Vector3.ONE * size * size_factor()
	sprite.pixel_size = BASE_RADIUS * 2.0 / 120.0
	add_child(sprite)
	sprite.animation_finished.connect(refresh_expression)
	sprite.play(&"idle")
	var light := OmniLight3D.new()
	light.light_color = Color("#4a96ff")
	light.omni_range = 2
	light.light_energy = 0.6
	add_child(light)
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
	merge_sound.stream = preload("res://mart/Mart_Merge.ogg")
	add_child(merge_sound)

func radius() -> float:
	return BASE_RADIUS * size * size_factor()

func advance(delta: float, target: Vector3, grounded: bool, arms_up: bool, just_raised: bool) -> void:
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
		var turn_rate := TURN_RATE * (1.0 + TURN_BONUS_PER_SIZE * (size - 1.0))
		desired = heading.rotated(axis.normalized(), minf(heading.angle_to(desired), turn_rate * delta))
	var target_speed := speed if not offset.is_zero_approx() else 0.0
	velocity = desired * move_toward(velocity.length(), target_speed, 0.55 * merge_speed * speed_multiplier * delta)
	global_position += velocity * delta

func size_factor() -> float:
	return body_scale * (1.0 + 0.5 * bigger_stacks)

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
