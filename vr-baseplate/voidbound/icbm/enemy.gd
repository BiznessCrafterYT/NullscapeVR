extends "res://icbm/enemy.gd"

const IDLE_ART := preload("res://voidbound/icbm/idle.webp")
const FALL_ART := preload("res://voidbound/icbm/fall.webp")
const MARK := preload("res://voidbound/icbm/Voidbound_ICBM_indicator.webp")
const WARNING_AUDIO := preload("res://voidbound/icbm/Voidbound_ICBM_Indicator.ogg")
const DESCENT_AUDIO := preload("res://voidbound/icbm/Voidbound_ICBM_IndicatorFinal.ogg")
const BURST_ART := preload("res://voidbound/icbm/Voidbound_ICBM_mouth_particle.png")
const EXPLODE := preload("res://voidbound/icbm/Voidbound_ICBM_Explosion.ogg")
const BLAST_RADIUS := 1.5
const BLAST_COUNT := 9

var marks: Array[Sprite3D] = []
var offsets := PackedVector3Array()
var lock_clock := 0.0


func _ready() -> void:
	super()
	missile.hframes = 8
	indicator.texture = MARK
	indicator.pixel_size = 3.0 / MARK.get_width()
	for i in BLAST_COUNT:
		var mark := Sprite3D.new()
		mark.texture = MARK
		mark.pixel_size = indicator.pixel_size
		mark.rotation.x = -PI * 0.5
		mark.no_depth_test = true
		mark.shaded = false
		mark.hide()
		add_child(mark)
		marks.append(mark)


func advance_pattern(delta: float, player: Vector3, speed: float, facing: Vector3, probes: PackedVector3Array) -> bool:
	if phase == Phase.LOCK:
		target.global_position = player
		lock_clock += delta
		missile.global_position = player + Vector3.UP * FALL_HEIGHT
		missile.frame = floori(lock_clock * 20.0) % 36
	elif phase == Phase.DESCENT:
		target.global_position.y = player.y
	remaining -= delta
	while remaining <= 0.0:
		match phase:
			Phase.WAIT:
				target.global_position = player
				lock_clock = 0.0
				indicator.show()
				set_missile_art(IDLE_ART, 5)
				missile.global_position = player + Vector3.UP * FALL_HEIGHT
				missile.show()
				play_at(target, WARNING_AUDIO)
				phase = Phase.LOCK
				remaining += LOCK_SECONDS
			Phase.LOCK:
				make_pattern(speed, facing)
				indicator.hide()
				for mark in marks:
					mark.show()
				set_missile_art(FALL_ART, 7)
				play_at(target, DESCENT_AUDIO)
				phase = Phase.DESCENT
				remaining += FALL_SECONDS
			Phase.DESCENT:
				var hit := false
				for mark in marks:
					mark.hide()
				for offset in offsets:
					var center := target.global_position + offset
					show_burst(center)
					for point in probes:
						if Vector2(point.x - center.x, point.z - center.z).length_squared() <= BLAST_RADIUS ** 2:
							hit = true
				var audio_anchor := Node3D.new()
				add_child(audio_anchor)
				audio_anchor.global_position = target.global_position
				strike_audio = play_at(audio_anchor, EXPLODE)
				strike_audio.finished.connect(audio_anchor.queue_free)
				missile.hide()
				phase = Phase.WAIT
				remaining += randf_range(15.0, 20.0)
				return hit
	if phase == Phase.DESCENT:
		var progress := clampf(1.0 - remaining / FALL_SECONDS, 0.0, 1.0)
		var spread := smoothstep(0.0, 1.0, progress)
		for i in marks.size():
			marks[i].global_position = target.global_position + offsets[i] * spread
		missile.global_position = target.global_position + Vector3.UP * lerpf(FALL_HEIGHT, 0.0, progress)
		missile.frame = mini(52, floori(progress * 53.0))
	return false


func make_pattern(speed: float, facing: Vector3) -> void:
	var heading := Vector3(facing.x, 0.0, facing.z).normalized()
	if heading.is_zero_approx():
		heading = Vector3.FORWARD
	var right := heading.cross(Vector3.UP)
	var span := clampf(5.0 * speed / 4.0, 5.0, 40.0)
	var cells: Array[Vector2i] = []
	for x in range(-2, 3):
		for z in range(-2, 3):
			if x != 0 or z != 0:
				cells.append(Vector2i(x, z))
	cells.shuffle()
	offsets = PackedVector3Array([Vector3.ZERO])
	for cell in cells.slice(0, BLAST_COUNT - 1):
		offsets.append((right * cell.x + heading * cell.y) * span / 4.0)


func set_missile_art(texture: Texture2D, rows: int) -> void:
	missile.frame = 0
	missile.vframes = rows
	missile.texture = texture
	missile.pixel_size = 5.0 / 192.0


func show_burst(point: Vector3) -> void:
	var burst := Sprite3D.new()
	burst.texture = BURST_ART
	burst.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	burst.shaded = false
	burst.pixel_size = 3.0 / BURST_ART.get_width()
	add_child(burst)
	burst.global_position = point + Vector3.UP * BLAST_RADIUS
	var fade := burst.create_tween().set_parallel()
	fade.tween_property(burst, "modulate:a", 0.0, 0.45)
	fade.tween_property(burst, "scale", Vector3.ONE * 1.4, 0.45)
	fade.chain().tween_callback(burst.queue_free)
