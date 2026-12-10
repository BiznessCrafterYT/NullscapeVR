extends "res://chance_altar.gd"

const FIRST_LEVEL := 8
const REWARD_LEVELS := 5
const YIELD_BONUS := 0.25

var gradient := ShaderMaterial.new()


func setup() -> void:
	var pillar := get_child(0).get_child(1) as MeshInstance3D
	gradient.shader = preload("res://duality_pillar.gdshader")
	gradient.set_shader_parameter("base_color", Color("#ff99c8"))
	gradient.set_shader_parameter("top_color", Color("#de3163"))
	gradient.set_shader_parameter("half_height", pillar.get_aabb().size.y * 0.5)
	pillar.material_override = gradient


func wrist_name() -> String:
	return "Altar of Curses"


func consume() -> void:
	used = true
	gradient.set_shader_parameter("spent", true)
