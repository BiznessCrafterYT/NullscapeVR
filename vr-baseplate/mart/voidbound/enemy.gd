extends Node3D

const BEACON := preload("res://mart/beacon/enemy.gd")
const FACING := preload("res://enemy_facing.gd")
const TRANSFORM_SECONDS := 2.5
var size := 3.0
var bigger := false
var elapsed := 0.0
var sprite := AnimatedSprite3D.new()

func _ready() -> void:
	if BEACON.animations == null:
		BEACON.animations = SpriteFrames.new()
		BEACON.add_frames(&"wakeup", BEACON.WAKEUP, 50, false)
		BEACON.add_frames(&"idle", BEACON.IDLE, 70, true)
	sprite.sprite_frames = BEACON.animations
	sprite.modulate = Color(0.25, 0.25, 0.25, 1)
	add_child(sprite)
	sprite.play(&"wakeup")
	refresh()

func _process(_delta: float) -> void:
	FACING.update(sprite)

func radius() -> float:
	return size * smoothstep(0.0, TRANSFORM_SECONDS, elapsed)

func gravity_radius() -> float:
	return 4.0 * radius()

func contains_gravity(point: Vector3) -> bool:
	var reach := gravity_radius()
	return reach > 0.0 and global_position.distance_squared_to(point) < reach * reach

func acceleration_at(point: Vector3) -> Vector3:
	var offset := global_position - point
	var reach := gravity_radius()
	if reach <= 0.0 or offset.length_squared() >= reach * reach:
		return Vector3.ZERO
	return offset.normalized() * (2.0 * radius()) * (1.0 - offset.length() / reach)

func refresh() -> void:
	sprite.pixel_size = maxf(0.00001, radius() * 2.0 / 120.0)
	if elapsed >= TRANSFORM_SECONDS and sprite.animation != &"idle":
		sprite.play(&"idle")

func advance(delta: float, target: Vector3) -> void:
	elapsed = minf(TRANSFORM_SECONDS, elapsed + delta)
	global_position = global_position.move_toward(target, (3.0 if bigger else 2.0) * delta)
	refresh()

func grow(amount: float) -> void:
	size += amount
	refresh()

func touches(point: Vector3, other_radius := 0.0) -> bool:
	return radius() > 0.0 and global_position.distance_squared_to(point) <= (radius() + other_radius) ** 2
