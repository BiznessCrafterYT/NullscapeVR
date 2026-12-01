extends "res://chance_altar.gd"

const FIRST_LEVEL := 8
const PILLAR_COLOR := Color("#301934")

func setup() -> void:
	set_pillar_color(PILLAR_COLOR)

func target_label(previous: StringName) -> String:
	var target := String(previous) if previous != &"" else "No previous altar"
	return "Altar of Echo (%s)" % target
