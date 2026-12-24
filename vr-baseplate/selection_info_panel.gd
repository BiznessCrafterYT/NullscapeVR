extends Node3D

const OUTLINE := Color("#34038c")
const INTERIOR := Color("#0f0028")
const WIDTH := 0.78
const HEIGHT := 0.40
static var shared_texture: ImageTexture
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
	var background := Sprite3D.new()
	background.texture = background_texture()
	background.pixel_size = WIDTH / 512.0
	background.shaded = false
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
	label.font_size = size
	label.pixel_size = 0.0012
	label.outline_size = 0
	label.width = (WIDTH - 0.08) / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label


func set_content(title: String, message: String) -> void:
	heading.text = title
	body.text = message
