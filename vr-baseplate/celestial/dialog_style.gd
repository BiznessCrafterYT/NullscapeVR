extends RefCounted
## Celestial dialogue uses pink, double-size text without an outline.
## Dialogue backgrounds are half-opacity black; Blossom uses text only.
const FONT := preload("res://celestial/Celestial-Dialog.ttf")
const TEXT_COLOR := Color("#FF5298")
const BACKGROUND_COLOR := Color(0.0, 0.0, 0.0, 0.5)
const SIZE_MULTIPLIER := 2
const LETTERS_3D := preload("res://celestial/letter_motion_3d.gd")
const RICH_EFFECT := preload("res://celestial/letter_motion_effect.gd")

static func apply_3d_text(label: Label3D, normal_font_size: int, animate := true) -> void:
	var previous := label.get_node_or_null("CelestialLetterMotion")
	if previous:
		label.remove_child(previous)
		previous.queue_free()
	label.font = FONT
	label.font_size = normal_font_size * SIZE_MULTIPLIER
	label.modulate = TEXT_COLOR
	label.outline_size = 0
	if animate:
		var letters := LETTERS_3D.new()
		letters.name = "CelestialLetterMotion"
		label.add_child(letters)
		letters.setup(label)
		label.modulate.a = 0.0

static func add_rich_text(label: RichTextLabel, message: String, normal_font_size: int, animate := true) -> void:
	label.push_font(FONT)
	label.push_font_size(normal_font_size * SIZE_MULTIPLIER)
	label.push_color(TEXT_COLOR)
	label.push_outline_size(0)
	if animate:
		label.push_customfx(RICH_EFFECT.new(), {})
	label.add_text(message)
	if animate:
		label.pop()
	for i in 4:
		label.pop()
