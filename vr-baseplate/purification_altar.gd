extends "res://chance_altar.gd"

const FIRST_LEVEL := 14
const COOLDOWN_LEVELS := 8
const PILLAR_PINK := Color("#ff58a8")

var pillar_material: StandardMaterial3D
var glow: OmniLight3D

func setup() -> void:
	var pillar := get_child(0).get_child(1) as MeshInstance3D
	pillar_material = pillar.material_override.duplicate() as StandardMaterial3D
	pillar_material.albedo_color = PILLAR_PINK
	pillar_material.emission_enabled = true
	pillar_material.emission = PILLAR_PINK
	pillar_material.emission_energy_multiplier = 0.65
	pillar.material_override = pillar_material

	glow = OmniLight3D.new()
	glow.light_color = PILLAR_PINK
	glow.light_energy = 0.8
	glow.omni_range = 3.5
	glow.position.y = 1.5
	add_child(glow)


func consume() -> void:
	super.consume()
	pillar_material.emission_enabled = false
	glow.hide()


func wrist_name() -> String:
	return "Altar of Purification"


@warning_ignore("integer_division")
static func price(curse: Dictionary, level: int) -> int:
	var id: StringName = curse.id
	var value: int = curse.get("purificationValue", curse.get("curseValue", preload("res://medal_curses.gd").VALUES.get(id, 0)))
	return value * mini(12, (level / 5) * 2)
