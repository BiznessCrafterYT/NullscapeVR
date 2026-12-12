extends "res://chance_altar.gd"

enum Phase { GREED, DELAY, CLOSED }
const FIRST_LEVEL := 8
const LIMIT_PER_LEVEL := 1
const ENHANCED_GREED_MESSAGE := "+1.25x, 2.0x, Good Luck!"
const GREED_MESSAGE := "+0.75x, 1.5x, Good Luck!"
const WISH_EFFECT := &"prevent_enemy_spawns"
const ECHO_EFFECT := &"greed"
var delay_disabled := false
var phase := Phase.GREED
var inscription: Label3D

func setup() -> void:
	inscription = Label3D.new()
	inscription.text = ENHANCED_GREED_MESSAGE if delay_disabled else GREED_MESSAGE
	inscription.position.y = 2
	inscription.pixel_size = 0.0015
	inscription.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	add_child(inscription)
	set_pillar_color(Color.GOLD)

func update_progress(collected: int, total: int) -> void:
	if used or total <= 0: return
	var next := Phase.CLOSED if (collected * 2 >= total if delay_disabled else collected * 10 >= total * 9) else (Phase.DELAY if collected * 2 >= total else Phase.GREED)
	if phase == next: return
	phase = next
	inscription.visible = phase == Phase.GREED
	set_pillar_color(Color.FOREST_GREEN if phase == Phase.DELAY else Color(0.4,0.4,0.4))

func can_activate() -> bool:
	return not used and phase != Phase.CLOSED

func wrist_name() -> String:
	return "Altar of Purgatory (Greed)" if phase == Phase.GREED else "Altar of Purgatory (Delay)"

func consume() -> void:
	super()
	inscription.hide()
