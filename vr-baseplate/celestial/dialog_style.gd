extends RefCounted
## Celestial dialogue uses pink, double-size text without an outline.
## Dialogue backgrounds are half-opacity black; Blossom uses text only.
const FONT := preload("res://celestial/Celestial-Dialog.ttf")
const TEXT_COLOR := Color("#FF5298")
const BACKGROUND_COLOR := Color(0.0, 0.0, 0.0, 0.5)
const SIZE_MULTIPLIER := 2

static func apply_3d_text(label: Label3D, normal_font_size: int) -> void:
	label.font = FONT
	label.font_size = normal_font_size * SIZE_MULTIPLIER
	label.modulate = TEXT_COLOR
	label.outline_size = 0

static func add_rich_text(label: RichTextLabel, message: String, normal_font_size: int) -> void:
	label.push_font(FONT)
	label.push_font_size(normal_font_size * SIZE_MULTIPLIER)
	label.push_color(TEXT_COLOR)
	label.push_outline_size(0)
	label.add_text(message)
	for i in 4:
		label.pop()
