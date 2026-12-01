extends Marker3D

const TITLE := "Altar of Chance"
const MIN_LEVEL := 3
const ACTIVATION_RADIUS := 2.5
const ECHOABLE := true
const WISHABLE := &"negative_only"
const TAKES_SLOT := true
const SPAWN_CAP := -1 # Unlimited within the level's altar slots.

var used := false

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

func consume() -> void:
	used = true
	set_pillar_color(Color(0.4,0.4,0.4))
