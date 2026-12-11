extends "res://chance_altar.gd"

const FIRST_LEVEL := 8
const COOLDOWN := 25

var marble := ShaderMaterial.new()

func setup() -> void:
	marble.shader = preload("res://wishes_marble.gdshader")
	get_child(0).get_child(1).material_override = marble

func wrist_name() -> String:
	return "Altar of Wishes"

func consume() -> void:
	used = true
	marble.set_shader_parameter("spent", true)
