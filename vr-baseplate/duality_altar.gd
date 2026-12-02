extends "res://chance_altar.gd"

const FIRST_LEVEL := 15
const PICKS_PER_SHOP := 2


static func reroll_count(available: int) -> int:
	return floori(available / 6.0) * 2


func setup() -> void:
	set_pillar_color(Color("#f1a8e2"))


func wrist_name() -> String:
	return "Altar of Duality"
