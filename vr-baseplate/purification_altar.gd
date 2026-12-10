extends "res://chance_altar.gd"

const FIRST_LEVEL := 14
const COOLDOWN_LEVELS := 8

func setup() -> void:
	set_pillar_color(Color("#e8fff9"))


func wrist_name() -> String:
	return "Altar of Purification"


@warning_ignore("integer_division")
static func price(curse: Dictionary, level: int) -> int:
	var id: StringName = curse.id
	var value: int = curse.get("purificationValue", curse.get("curseValue", preload("res://medal_curses.gd").VALUES.get(id, 0)))
	return value * mini(12, (level / 5) * 2)
