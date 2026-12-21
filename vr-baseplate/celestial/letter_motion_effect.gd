extends RichTextEffect

const MOTION := preload("res://celestial/letter_motion.gd")
var bbcode := "celestial_sway"

func _process_custom_fx(char_fx: CharFXTransform) -> bool:
	char_fx.transform = char_fx.transform.rotated_local(deg_to_rad(MOTION.angle_at(char_fx.elapsed_time, char_fx.relative_index)))
	return true
