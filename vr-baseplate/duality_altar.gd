extends "res://chance_altar.gd"

const FIRST_LEVEL := 15
const PILLAR_SHADER := preload("res://duality_pillar.gdshader")


static func reroll_count(available: int) -> int:
	return floori(available / 6.0) * 2


func setup() -> void:
	var pillar := get_child(0).get_child(1) as MeshInstance3D
	var material := ShaderMaterial.new()
	material.shader = PILLAR_SHADER
	material.set_shader_parameter("half_height", pillar.mesh.get_aabb().size.y * 0.5)
	pillar.material_override = material


func consume() -> void:
	used = true
	var pillar := get_child(0).get_child(1) as MeshInstance3D
	var material := pillar.material_override as ShaderMaterial
	material.set_shader_parameter("spent", true)


func wrist_name() -> String:
	return "Altar of Duality"
