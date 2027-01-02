extends Node3D

# Ordered from top to bottom; extend this list to add more attributions.
const LINES := [
	"NullscapeVR adaptation - Biz",
	"Nullscape by - MartWaterimp and the Nullscape team",
	"GO PLAY THE OG!!",
]
const SIZE := Vector2(1.8, 1.2)
const RESOLUTION := Vector2i(960, 640)
const PIXELS_PER_METER := 640.0 / 1.2
const SCROLL_SPEED := 1.0
const LINE_PITCH := 208.0
var cycle := LINE_PITCH * LINES.size()
const TEXT_HEIGHT := 100.0
var scroll_pixels := 0.0
var strips: Array[Label] = []
var screen: SubViewport


func _ready() -> void:
	# A clipped world-space display, independent of the lobby's input.
	screen = SubViewport.new()
	screen.size = RESOLUTION
	screen.disable_3d = true
	screen.gui_disable_input = true
	screen.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(screen)
	var background := ColorRect.new()
	background.color = Color.WHITE
	background.size = Vector2(RESOLUTION)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(background)

	var font := ThemeDB.fallback_font
	for copy in range(-1, 3):
		for credit in LINES:
			var label := Label.new()
			label.text = credit
			label.add_theme_font_override(&"font", font)
			var width := font.get_string_size(credit, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
			label.add_theme_font_size_override(&"font_size", mini(48, floori(48.0 * (RESOLUTION.x - 48.0) / maxf(width, 1.0))))
			label.add_theme_color_override(&"font_color", Color.BLACK)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.size = Vector2(RESOLUTION.x, TEXT_HEIGHT)
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			background.add_child(label)
			strips.append(label)

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = screen.get_texture()
	# Both faces are readable, including from the far side of the menu.
	for face in 2:
		var display := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = SIZE
		quad.material = material
		display.mesh = quad
		if face == 1:
			display.rotation.y = PI
			display.position.z = -0.012
		add_child(display)
	layout()


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	scroll_pixels = fposmod(scroll_pixels + delta * SCROLL_SPEED * PIXELS_PER_METER, cycle)
	layout()


func layout() -> void:
	for i in strips.size():
		var copy := floori(float(i) / LINES.size()) - 1
		var index := i % LINES.size()
		strips[i].position.y = copy * cycle + (index + 0.5) * LINE_PITCH - TEXT_HEIGHT * 0.5 - scroll_pixels
