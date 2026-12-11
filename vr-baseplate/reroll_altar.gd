extends "res://chance_altar.gd"

const FIRST_LEVEL := 8
const COST := 2

var gradient := ShaderMaterial.new()

func setup() -> void:
	var pillar := get_child(0).get_child(1) as MeshInstance3D
	gradient.shader = preload("res://duality_pillar.gdshader")
	gradient.set_shader_parameter("base_color", Color("#8de896"))
	gradient.set_shader_parameter("top_color", Color("#e2ffd2"))
	gradient.set_shader_parameter("half_height", pillar.get_aabb().size.y * 0.5)
	pillar.material_override = gradient

func wrist_name() -> String:
	return "Altar of Reroll"

func consume() -> void:
	used = true
	gradient.set_shader_parameter("spent", true)
