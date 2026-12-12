extends "res://chance_altar.gd"

const FIRST_LEVEL := 8
const BUBBLE_SECONDS := 40.0
const BUBBLE_RADIUS := 1.15
const PILLAR_COLOR := Color("#49f3ff")

var bubble: MeshInstance3D
var bubble_remaining := 0.0
var claimed := false
var bubble_radius := BUBBLE_RADIUS
var shield_count := 1
var void_shield := false


static func price(starting_gifts: int, level: int) -> int:
	return floori(starting_gifts * 0.05 + 12.5 * maxi(1, level - 4))


func setup() -> void:
	set_pillar_color(PILLAR_COLOR)


func wrist_name() -> String:
	return "Altar of Protection"


func open_bubble(size_multiplier := 1.0, shields := 1) -> void:
	bubble_radius = BUBBLE_RADIUS * size_multiplier
	shield_count = shields
	if get_child_count() > 0:
		consume()
	else:
		used = true
	bubble_remaining = BUBBLE_SECONDS
	var sphere := SphereMesh.new()
	sphere.radius = bubble_radius
	sphere.height = bubble_radius * 2.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(Color("#ab63ff") if void_shield else PILLAR_COLOR, 0.23)
	bubble = MeshInstance3D.new()
	bubble.mesh = sphere
	bubble.material_override = material
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bubble)
	bubble.position.y = 0.8


func step_bubble(delta: float, probes: PackedVector3Array) -> bool:
	if not is_instance_valid(bubble):
		return false
	bubble_remaining -= delta
	if bubble_remaining <= 0.0:
		bubble.queue_free()
		bubble = null
		return false
	if not claimed:
		for probe in probes:
			if bubble.global_position.distance_squared_to(probe) <= bubble_radius ** 2:
				claimed = true
				return true
	return false
