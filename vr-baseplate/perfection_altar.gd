extends "res://chance_altar.gd"

const FIRST_LEVEL := 15
const CURSE_LEVELS := 5
const DISCOUNT := 0.1

var gradient := ShaderMaterial.new()

static func has_regular_upgrade_shop(level: int) -> bool:
	return level % 10 in [0, 3, 5, 8]

static func next_upgrade_shop(level: int) -> int:
	var next := level + 1
	while not has_regular_upgrade_shop(next):
		next += 1
	return next

func setup() -> void:
	var pillar := get_child(0).get_child(1) as MeshInstance3D
	gradient.shader = preload("res://duality_pillar.gdshader")
	gradient.set_shader_parameter("base_color", Color("#83c9ff"))
	gradient.set_shader_parameter("top_color", Color("#d9f3ff"))
	gradient.set_shader_parameter("half_height", pillar.get_aabb().size.y * 0.5)
	pillar.material_override = gradient

func wrist_name() -> String:
	return "Altar of Perfection"

func consume() -> void:
	used = true
	gradient.set_shader_parameter("spent", true)
