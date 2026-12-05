extends Marker3D

const TITLE := "Altar of Chance"
const MIN_LEVEL := 3
const ACTIVATION_RADIUS := 2.5
const ECHOABLE := true
const WISHABLE := &"negative_only"
const TAKES_SLOT := true
const SPAWN_CAP := -1 # Unlimited within the level's altar slots.

const UNUSED_MODEL := preload("res://models/chance/unused.obj")
const USED_MODEL := preload("res://models/chance/used.obj")
var used := false
var chance_model: MeshInstance3D

static func slots_for_level(level: int) -> int:
	if level < MIN_LEVEL:
		return 0
	return clampi(level / 4, 1, 5)

func can_activate() -> bool:
	return not used

func wrist_name() -> String:
	return TITLE

func set_pillar_color(color: Color) -> void:
	get_child(0).get_child(1).material_override.albedo_color = color

func install_chance_model() -> void:
	var body := get_child(0) as StaticBody3D
	var pillar := body.get_child(1) as MeshInstance3D
	pillar.hide()
	var collider := body.get_child(0) as CollisionShape3D
	var box := collider.shape.duplicate() as BoxShape3D
	box.size /= 3.0
	collider.shape = box
	body.position.y = box.size.y * 0.5
	chance_model = MeshInstance3D.new()
	chance_model.name = "ChanceModel"
	chance_model.mesh = USED_MODEL if used else UNUSED_MODEL
	var pedestal_height := USED_MODEL.get_aabb().size.y
	var original_height := pillar.get_aabb().size.y
	chance_model.scale = Vector3.ONE * (original_height / (pedestal_height * 3.0))
	add_child(chance_model)


func consume() -> void:
	used = true
	if is_instance_valid(chance_model):
		chance_model.mesh = USED_MODEL
	else:
		set_pillar_color(Color(0.4,0.4,0.4))
