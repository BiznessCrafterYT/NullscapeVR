extends Node3D

signal appeared
signal survived
signal failed
signal attack_warned
signal attack_survived
signal beat(tick_number: int)

const IDLE:= preload("res://operator/Operator_Idle.png")
const WAITING:= preload("res://operator/Operator_Waiting.png")
const DANGER:= preload("res://operator/Operator_Danger.png")
const KILLING:= preload("res://operator/Operator_Killing.png")
const TICK_SECONDS:= 0.25
const FRAMES_PER_ANGLE:= 2
const MOTION_LIMIT:= 0.1
const ZOOM_SECONDS:= 0.25
const ANGLES:= [11.0, 9.0, 10.0]

const VBO_IDLE:= preload("res://operator/voidbound/Voidbound_Operator_Idle.png")
const VBO_ACTIVE:= preload("res://operator/voidbound/Voidbound_Operator_Active.png")
const VBO_KILLING:= preload("res://operator/voidbound/Voidbound_Operator_Killing.png")
var voidbound:= false
var strike_tick:= 0
var attacks_survived:= 0
var warning_material:= ShaderMaterial.new()

var remaining:= randf_range(15.0, 20.0)
var elapsed:= 0.0
var tick:= 0
var displayed_tick:= 0
var tick_start_frame:= 0
var retreating:= false
var retreat_start_zoom:= 1.0
var previous_positions:= PackedVector3Array()
var sprite:= Sprite3D.new()


func _ready() -> void :
	warning_material.shader = preload("res://operator/voidbound/warning.gdshader")
	warning_material.set_shader_parameter("art", VBO_ACTIVE)
	sprite.texture = IDLE
	sprite.pixel_size = 0.2 / maxf(IDLE.get_width(), IDLE.get_height())
	sprite.shaded = false
	sprite.hide()
	add_child(sprite)


func advance(delta: float, poses: PackedVector3Array, buttons_held: bool, tracking_ok: bool, can_appear := true, invulnerable := false) -> void :
	var still:= tracking_ok and not buttons_held and previous_positions.size() == poses.size()
	if still:
		for index in poses.size():
			if poses[index].distance_to(previous_positions[index]) > MOTION_LIMIT * delta:
				still = false
				break
	previous_positions = poses

	remaining -= delta
	if tick == 0:
		if not can_appear:
			remaining = maxf(0.0, remaining)
			return
		if remaining > 0.0:
			return
		remaining += randf_range(15.0, 20.0)
		elapsed = 0.0
		tick = 1
		displayed_tick = 0
		sprite.texture = VBO_IDLE if voidbound else IDLE
		strike_tick = 15 if still else 21
		attacks_survived = 0
		sprite.show()
		appeared.emit()
		return

	elapsed += delta
	if retreating:
		if elapsed >= ZOOM_SECONDS:
			sprite.hide()
			retreating = false
			tick = 0
		return

	if voidbound:
		advance_voidbound(still or invulnerable)
		return

	if still or invulnerable:
		retreat_start_zoom = smoothstep(0.0, ZOOM_SECONDS, elapsed)
		retreating = true
		elapsed = 0.0
		sprite.texture = IDLE
		survived.emit()
		return

	var next_tick:= floori((elapsed + 1e-06) / TICK_SECONDS) + 1
	if next_tick == tick:
		return
	tick = next_tick
	if tick >= 13:
		sprite.texture = KILLING
		failed.emit()
	elif tick == 12:
		sprite.texture = DANGER
	else:
		sprite.texture = WAITING


func advance_voidbound(still: bool) -> void :
	var next_tick:= floori((elapsed + 1e-06) / TICK_SECONDS) + 1
	if sprite.material_override and elapsed >= (strike_tick - 3) * TICK_SECONDS + 0.09:
		sprite.material_override = null
	if next_tick == tick:
		return
	tick = next_tick
	beat.emit(tick)
	if tick >= strike_tick:
		if not still:
			sprite.texture = VBO_KILLING
			failed.emit()
			return
		sprite.texture = VBO_IDLE
		attacks_survived += 1
		if attacks_survived == 3:
			retreat_start_zoom = 1.0
			retreating = true
			elapsed = 0.0
			survived.emit()
		else:
			strike_tick += 12
			attack_survived.emit()
	elif tick == strike_tick - 2:
		sprite.texture = VBO_ACTIVE
		sprite.material_override = warning_material
		attack_warned.emit()
	elif tick == strike_tick - 1:
		sprite.texture = VBO_ACTIVE if still else VBO_KILLING


func place_sprite(anchor: Vector3, camera_basis: Basis, frame: int) -> void :
	if not sprite.visible:
		return
	if displayed_tick != tick:
		displayed_tick = tick
		tick_start_frame = frame
	var progress:= smoothstep(0.0, ZOOM_SECONDS, elapsed)
	var zoom:= retreat_start_zoom * (1.0 - progress) if retreating else progress
	var frame_age:= frame - tick_start_frame
	var angle_index:= mini(floori(float(frame_age) / FRAMES_PER_ANGLE), ANGLES.size() - 1)
	var angle: float = ANGLES[angle_index]
	var roll:= deg_to_rad(angle if tick % 2 != 0 else - angle)
	var basis:= (camera_basis * Basis(Vector3.BACK, roll)).scaled(Vector3.ONE * maxf(zoom, 0.01))
	sprite.global_transform = Transform3D(basis, anchor + Vector3.UP * 0.1)
