extends "res://mart_enemy.gd"

const BUFF_SECONDS := 25.0
const RESPAWN_SECONDS := 180.0
const ART := preload("res://mart/StarMart.png")

var destination := Vector3.ZERO
var destination_tile: Node3D


func _ready() -> void:
	super._ready()
	speed_multiplier = 2.0
	var frames := SpriteFrames.new()
	frames.add_frame(&"default", ART)
	sprite.sprite_frames = frames
	sprite.play(&"default")
	sprite.pixel_size = 0.006
	glow.light_color = Color("#ffe181")
	glow.light_energy = 1.5
	var white_glow := OmniLight3D.new()
	white_glow.omni_range = 1.0
	white_glow.light_energy = 0.8
	add_child(white_glow)


func wander(delta: float, level) -> void:
	if global_position.distance_squared_to(destination) <= 1.0 or (destination_tile != null and not level.tile_survives(destination_tile, 0.0)):
		choose_destination(level)
	advance(delta, destination, false, false, false)


func choose_destination(level) -> void:
	destination_tile = null
	if level.pickups.is_empty():
		destination = level.get_node("Spawn").global_position + Vector3.UP
		return
	var gem: Node3D = level.pickups.pick_random()
	destination_tile = gem.get_parent() as Node3D
	destination = destination_tile.to_global(gem.get_meta(&"rest_position")) + Vector3.UP * 0.75
