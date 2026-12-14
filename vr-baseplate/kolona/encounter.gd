extends Node3D

const Rules := preload("res://modpacks/registry.gd")

signal warning
signal counting_started
signal attack_started
signal cleared
signal failed

enum Phase { IDLE, WARNING, COUNTING, ATTACK, CLEARED }
const FIRST_LEVEL := 10
const STACK_CAP := 2
const WARNING_SECONDS := 3.0
const EYES_SECONDS := 0.25
const RED_WREATH_SECONDS := 0.1
const TEXT_FOLD_SECONDS := 0.1
const COUNT_SECONDS := 1.0
const STEP_DEGREES := 22.5
const RATTLE_SECONDS := 0.14

var phase := Phase.IDLE
var stacks := 1
var remaining := 0.0
var target := 0
var number := 0
var elapsed := 0.0
var count_time := 0.0
var lost_embers := false
var animation_time := 0.0
var tick_age := RATTLE_SECONDS
var escaped := false
var did_attack := false
var wrist := Node3D.new()
var flesh: Sprite3D
var wreath: Sprite3D
var pillar: Sprite3D
var fire: Sprite3D
var eyes: Sprite3D
var label := Label3D.new()
var announcement := MeshInstance3D.new()
var text_material := ShaderMaterial.new()


func _ready() -> void:
	add_child(wrist)
	flesh = add_layer(preload("res://kolona/Kolona_Fleshed.png"), 3, 0.31, 10)
	wreath = add_layer(preload("res://kolona/KolonaWreath.png"), 1, 0.20, 11)
	pillar = add_layer(preload("res://kolona/Pillar.png"), 1, 0.22, 12)
	fire = add_layer(preload("res://kolona/Kolona_Fire.png"), 6, 0.16, 13)
	eyes = add_layer(preload("res://kolona/Kolona_Eyes.png"), 6, 0.16, 14)
	label.font_size = 72
	label.pixel_size = 0.00065
	label.outline_size = 12
	label.no_depth_test = true
	label.render_priority = 15
	label.modulate = Color.WHITE
	fire.add_child(label)
	text_material.shader = preload("res://kolona/announcement.gdshader")
	text_material.set_shader_parameter("art", preload("res://kolona/Kolona_Text.png"))
	text_material.render_priority = 116
	announcement.mesh = QuadMesh.new()
	announcement.material_override = text_material
	announcement.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(announcement)
	remaining = roll_interval()
	hide_encounter()


func add_layer(texture: Texture2D, frames: int, size: float, priority: int) -> Sprite3D:
	var layer := Sprite3D.new()
	layer.texture = texture
	layer.hframes = frames
	layer.pixel_size = size / maxf(float(texture.get_width()) / frames, texture.get_height())
	layer.no_depth_test = true
	layer.render_priority = priority
	wrist.add_child(layer)
	return layer


func is_active() -> bool:
	return phase != Phase.IDLE


func hide_encounter() -> void:
	phase = Phase.IDLE
	wrist.hide()
	announcement.hide()


func advance(delta: float, can_appear: bool, heavy_fleshed: bool, ability_active: bool) -> void:
	remaining = maxf(0.0, remaining - delta)
	if phase == Phase.IDLE:
		if can_appear and remaining <= 0.0:
			begin_warning()
		return
	animation_time += delta
	if heavy_fleshed and phase != Phase.CLEARED:
		return

	elapsed += delta
	match phase:
		Phase.WARNING:
			if elapsed + 0.000001 >= WARNING_SECONDS:
				phase = Phase.COUNTING
				elapsed = maxf(0.0, elapsed - WARNING_SECONDS)
				tick_age = elapsed
				number = 1
				counting_started.emit()
		Phase.COUNTING:
			var next_number := floori((elapsed + 0.000001) / COUNT_SECONDS) + 1
			if next_number != number:
				number = mini(next_number, target)
			tick_age = maxf(0.0, elapsed - (number - 1) * COUNT_SECONDS)
			count_time = elapsed
			if number == target:
				if elapsed + 0.000001 < target * COUNT_SECONDS:
					escaped = escaped or ability_active
				elif escaped:
					phase = Phase.CLEARED
					elapsed = 0.0
					cleared.emit()
				else:
					phase = Phase.ATTACK
					elapsed = maxf(0.0, elapsed - target * COUNT_SECONDS)
					escaped = ability_active
					did_attack = true
					attack_started.emit()
		Phase.ATTACK:
			count_time += delta
			tick_age += delta
			if elapsed + 0.000001 < EYES_SECONDS:
				escaped = escaped or ability_active
			else:
				phase = Phase.CLEARED
				elapsed = 0.0
				if escaped:
					cleared.emit()
				else:
					failed.emit()
		Phase.CLEARED:
			if elapsed >= EYES_SECONDS:
				hide_encounter()


func begin_warning() -> void:
	phase = Phase.WARNING
	remaining = roll_interval()
	target = randi_range(8, 10) if Rules.casual else randi_range(5, 15)
	number = 0
	elapsed = 0.0
	count_time = 0.0
	animation_time = 0.0
	tick_age = RATTLE_SECONDS
	escaped = false
	did_attack = false
	warning.emit()


func roll_interval() -> float:
	return randf_range(25.0, 35.0) if stacks >= STACK_CAP else randf_range(35.0, 50.0)


func present(anchor: Vector3, camera: Camera3D, fleshed: bool) -> void:
	wrist.visible = is_active()
	announcement.visible = phase == Phase.WARNING
	if not is_active():
		return
	var basis := camera.global_basis.orthonormalized()
	wrist.global_transform = Transform3D(basis, anchor + Vector3.UP * 0.1)
	flesh.visible = fleshed
	flesh.frame = floori(animation_time / 0.2) % flesh.hframes
	fire.frame = floori(animation_time / 0.2) % fire.hframes
	eyes.visible = did_attack and phase in [Phase.ATTACK, Phase.CLEARED]
	eyes.frame = eyes.hframes - 1 if phase == Phase.CLEARED else mini(floori(elapsed / EYES_SECONDS * eyes.hframes), eyes.hframes - 1)
	var final_warning := phase == Phase.ATTACK and elapsed >= EYES_SECONDS - RED_WREATH_SECONDS
	wreath.modulate = Color("#ff4040") if final_warning else Color.WHITE
	label.visible = phase in [Phase.WARNING, Phase.COUNTING]
	label.text = str(target) if phase == Phase.WARNING else ("?" if lost_embers else str(number))

	var angle := tick_rotation()
	pillar.rotation.z = -deg_to_rad(angle)
	wreath.rotation.z = deg_to_rad(angle + count_time * 10.0)
	if announcement.visible:
		announcement.global_transform = Transform3D(basis, camera.global_position - basis.z)
		var fold := minf(elapsed, WARNING_SECONDS - elapsed) / TEXT_FOLD_SECONDS
		text_material.set_shader_parameter("stretch_y", clampf(fold, 0.0, 1.0))
		text_material.set_shader_parameter("frame", floori(elapsed / 0.09) % 3)


func tick_rotation() -> float:
	if number == 0:
		return 0.0
	var settled := number * STEP_DEGREES
	if tick_age < 0.06:
		return lerpf(settled - STEP_DEGREES, settled + 1.5, tick_age / 0.06)
	if tick_age < 0.1:
		return lerpf(settled + 1.5, settled - 1.5, (tick_age - 0.06) / 0.04)
	return lerpf(settled - 1.5, settled, clampf((tick_age - 0.1) / 0.04, 0.0, 1.0))
