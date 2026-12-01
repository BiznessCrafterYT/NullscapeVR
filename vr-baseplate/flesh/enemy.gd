extends Node3D

const RADIUS := 0.45
var sprite := Sprite3D.new()
var clock := 0.0

func _ready() -> void:
	sprite.texture = preload("res://flesh/walk.png")
	sprite.hframes = 5
	sprite.pixel_size = 0.005
	add_child(sprite)
	var terror := AudioStreamPlayer3D.new()
	var loop := preload("res://flesh/Flesh_-_terror3.ogg").duplicate() as AudioStreamOggVorbis
	loop.loop = true
	terror.stream = loop
	terror.volume_db = -15
	add_child(terror)
	terror.play()

func _process(delta: float) -> void:
	clock = fmod(clock + delta, 0.75)
	sprite.frame = mini(4, int(clock / 0.15))
	preload("res://enemy_facing.gd").update(sprite)
