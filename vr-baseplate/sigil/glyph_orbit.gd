extends Node3D

const ATLAS := preload("res://sigil/glyphs.png")
# Atlas cells A–Z: ᔑ ʖ ᓵ ↸ ᒷ ⋮ ⊣ ⍑ ╎ ⋮ ꖌ ꖎ ᒲ リ 𝙹 !¡ ᑑ ∷ ᓭ ℸ ⚍ ⍊ ∴ /̇ ǁ ⨅
const SHORT_WORDS := [
	"sigil", "light", "glow", "glare", "gleam", "glint", "beam", "blaze", "shine",
	"flash", "flare", "ray", "stream", "halo", "shaft", "aurora", "sheen", "streak",
	"gloss", "luster", "polish",
]
const LONG_WORDS := [
	"illumination", "sunlight", "luminescence", "fluorescence", "radiance", "glimmer",
	"twinkle", "moonlight", "incandescence", "reflection", "shimmer", "sunshine",
	"sparkle", "daylight", "scintillation", "glitter", "sunbeam", "aureole", "glisten",
	"afterglow",
]
const RADIUS := 2.0
const TRAIL_LENGTH := 0.0254
const CELL := 64

var tint := Color.WHITE
var age := 0.0
var glyphs: Array[Sprite3D] = []
var orbit_angles := PackedFloat32Array()
var orbit_speeds := PackedFloat32Array()
var trail_mesh := ImmediateMesh.new()
var trail_material := StandardMaterial3D.new()


func _ready() -> void:
	top_level = true
	trail_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_material.vertex_color_use_as_albedo = true
	trail_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var trail := MeshInstance3D.new()
	trail.mesh = trail_mesh
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)


func begin(center: Vector3) -> void:
	finish()
	var letters := ""
	for word: String in pick_words():
		letters += word
	for i in letters.length():
		var index := letters.unicode_at(i) - 97
		var sprite := Sprite3D.new()
		sprite.texture = ATLAS
		sprite.region_enabled = true
		sprite.region_rect = Rect2(Vector2(index % 8, floori(index / 8.0)) * CELL, Vector2.ONE * CELL)
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.pixel_size = 0.0021
		sprite.shaded = false
		add_child(sprite)
		glyphs.append(sprite)
		orbit_angles.append(TAU * i * 0.6180339)
		orbit_speeds.append(randf_range(1.2, 2.2) * (1.0 if i % 2 == 0 else -1.0))
	age = 0.0
	advance(0.0, center)


static func pick_words() -> Array:
	var short_words := SHORT_WORDS.duplicate()
	var long_words := LONG_WORDS.duplicate()
	short_words.shuffle()
	long_words.shuffle()
	return short_words.slice(0, 3) + long_words.slice(0, 2)


func advance(delta: float, center: Vector3) -> void:
	if glyphs.is_empty():
		return
	global_position = center
	age += delta
	trail_mesh.clear_surfaces()
	trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, trail_material)
	for i in glyphs.size():
		var height := lerpf(-1.65, 1.65, float(i) / (glyphs.size() - 1))
		var ring := sqrt(RADIUS * RADIUS - height * height)
		var angle := orbit_angles[i] + orbit_speeds[i] * age
		var point := Vector3(cos(angle) * ring, height, sin(angle) * ring)
		glyphs[i].position = point
		glyphs[i].modulate = tint
		var tangent := Vector3(-sin(angle), 0.0, cos(angle)) * signf(orbit_speeds[i])
		add_trail(point, tangent)
	trail_mesh.surface_end()


func add_trail(point: Vector3, tangent: Vector3) -> void:
	var head := point - tangent * 0.018
	var tail := head - tangent * TRAIL_LENGTH
	var width := Vector3.UP * 0.012
	var vertices := [head + width, head - width, tail, head + width, tail, tail + width * 0.15]
	for i in vertices.size():
		trail_mesh.surface_set_color(Color(tint, 0.78 if i in [0, 1, 3] else 0.0))
		trail_mesh.surface_add_vertex(vertices[i])


func finish() -> void:
	for glyph in glyphs:
		glyph.hide()
		glyph.queue_free()
	glyphs.clear()
	orbit_angles.clear()
	orbit_speeds.clear()
	trail_mesh.clear_surfaces()
