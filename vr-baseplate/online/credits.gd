extends Node3D

const LINES := [
	"NullscapeVR adaptation - Biz",
	"Nullscape by - MartWaterimp and the Nullscape team",
	"GO PLAY THE OG!!",
	"Hunger Icon - u/That-french-magician",
]
const SIZE := Vector2(1.8, 1.2)
const SCROLL_SPEED := 1.0
const LINE_PITCH := 0.39
const TEXT_HEIGHT := 0.13
var cycle := LINE_PITCH * LINES.size()
var scroll_meters := 0.0
var strips: Array[Label3D] = []

func _ready() -> void:
	# Native world-space glyphs avoid XR viewport textures entirely.
	var backing := MeshInstance3D.new()
	var panel := BoxMesh.new()
	panel.size = Vector3(SIZE.x, SIZE.y, 0.012)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.WHITE
	panel.material = mat
	backing.mesh = panel
	add_child(backing)
	for face in 2:
		for copy in range(-1, 3):
			for credit in LINES:
				var label := Label3D.new()
				label.text = credit
				label.font_size = 48
				label.outline_size = 0
				label.modulate = Color.BLACK
				label.pixel_size = minf(0.0025, (SIZE.x - 0.08) / maxf(1.0, ThemeDB.fallback_font.get_string_size(credit, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x))
				label.position.z = 0.009 if face == 0 else -0.009
				label.rotation.y = 0.0 if face == 0 else PI
				label.double_sided = false
				add_child(label)
				strips.append(label)
	layout()

func _process(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	scroll_meters = fposmod(scroll_meters + delta * SCROLL_SPEED, cycle)
	layout()

func layout() -> void:
	for i in strips.size():
		var slot := i % (4 * LINES.size())
		var copy := floori(float(slot) / LINES.size()) - 1
		var index := slot % LINES.size()
		var y := -copy * cycle - (index + 0.5) * LINE_PITCH + scroll_meters
		strips[i].position.y = y
		var edge := (SIZE.y - TEXT_HEIGHT) * 0.5
		strips[i].visible = absf(y) <= edge
		strips[i].modulate.a = 1.0 - smoothstep(edge - 0.07, edge, absf(y))
