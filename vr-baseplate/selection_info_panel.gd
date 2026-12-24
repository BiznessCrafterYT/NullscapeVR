extends Node3D

const OUTLINE := Color("#34038c")
const INTERIOR := Color("#0f0028")
const WIDTH := 0.78
const HEIGHT := WIDTH * 0.5
const BOTTOM_PADDING := 0.035
const BODY_GAP := 0.016
static var shared_texture: ImageTexture
var background: Sprite3D
var panel_height := HEIGHT
var heading: Label3D
var body: Label3D

# A square-distance gradient has a black rim on all four sides, including corners.
static func background_color(uv: Vector2) -> Color:
	var edge := minf(minf(uv.x, 1.0 - uv.x), minf(uv.y, 1.0 - uv.y))
	if edge < 0.012:
		return OUTLINE
	return Color.BLACK.lerp(INTERIOR, smoothstep(0.012, 0.087, edge))


func background_texture() -> Texture2D:
	if shared_texture == null:
		var img := Image.create_empty(512, 256, false, Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				img.set_pixel(x, y, background_color(Vector2((x + 0.5) / 512.0, (y + 0.5) / 256.0)))
		shared_texture = ImageTexture.create_from_image(img)
	return shared_texture


func setup() -> void:
	background = Sprite3D.new()
	background.texture = background_texture()
	background.pixel_size = WIDTH / 512.0
	background.shaded = false
	background.no_depth_test = true
	background.render_priority = 110
	background.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	add_child(background)
	heading = make_text(0.165, 42)
	body = make_text(0.025, 30)
	hide()


func make_text(y: float, size: int) -> Label3D:
	var label := Label3D.new()
	label.position = Vector3(-WIDTH * 0.5 + 0.04, y, 0.003)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.font = ThemeDB.fallback_font
	label.font_size = size
	label.pixel_size = 0.0012
	label.outline_size = 0
	label.no_depth_test = true
	label.render_priority = 111
	label.width = (WIDTH - 0.08) / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label


# The same wrapping width and font as the render labels, including long words.
static func text_height(label: Label3D) -> float:
	if label.text.is_empty():
		return 0.0
	var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	return label.font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT,
		label.width, label.font_size, -1, flags).y * label.pixel_size


func set_content(title: String, message: String) -> void:
	if heading.text == title and body.text == message:
		return
	heading.text = title
	body.text = message
	var heading_bottom := heading.position.y - text_height(heading)
	body.position.y = minf(0.025, heading_bottom - BODY_GAP)
	var content_bottom := heading_bottom if message.is_empty() else body.position.y - text_height(body)
	panel_height = maxf(HEIGHT, HEIGHT * 0.5 - content_bottom + BOTTOM_PADDING)
	background.scale.y = panel_height / HEIGHT
	# Stretch downward only: the top edge remains at HEIGHT/2.
	background.position.y = (HEIGHT - panel_height) * 0.5
