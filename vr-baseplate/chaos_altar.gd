extends "res://chance_altar.gd"

const FIRST_LEVEL := 3
const SPAWN_CHANCE := 0.01


func setup() -> void:
	set_pillar_color(Color("#cf252c"))


func wrist_name() -> String:
	return "Altar of Chaos"
