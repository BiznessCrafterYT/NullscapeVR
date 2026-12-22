extends Node3D
const STYLE := preload("res://celestial/dialog_style.gd")
const BASE_FONT := 48
const PIXEL_SIZE := 0.0012
const MAX_WIDTH := 1.25
var label: Label3D
var bars: Array[MeshInstance3D] = []
var bar_material: StandardMaterial3D

func setup() -> void:
	label = Label3D.new()
	label.pixel_size = PIXEL_SIZE
	label.no_depth_test = true
	label.render_priority = 123
	add_child(label)
	bar_material = StandardMaterial3D.new()
	bar_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bar_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bar_material.no_depth_test = true
	bar_material.render_priority = 122
	bar_material.albedo_color = STYLE.BACKGROUND_COLOR
	hide()

func show_line(message: String) -> void:
	for bar in bars:
		remove_child(bar)
		bar.queue_free()
	bars.clear()
	var font_size := BASE_FONT * STYLE.SIZE_MULTIPLIER
	var lines := PackedStringArray()
	var line := ""
	for word in message.split(" ", false):
		var next := word if line.is_empty() else line + " " + word
		if not line.is_empty() and STYLE.FONT.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x * PIXEL_SIZE > MAX_WIDTH:
			lines.append(line)
			line = word
		else:
			line = next
	if not line.is_empty():
		lines.append(line)
	label.text = "\n".join(lines)
	STYLE.apply_3d_text(label, BASE_FONT)
	var line_height := STYLE.FONT.get_height(font_size)*PIXEL_SIZE
	for i in lines.size():
		var bar := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(STYLE.FONT.get_string_size(lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x * PIXEL_SIZE + 0.045,line_height + 0.015)
		bar.mesh = quad
		bar.material_override = bar_material
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar.position = Vector3(0,(float(lines.size()-1)*0.5-i)*line_height,-0.005)
		add_child(bar)
		bars.append(bar)
	set_alpha(0.0)
	show()

func set_alpha(alpha: float) -> void:
	bar_material.albedo_color = Color(0,0,0,0.5*alpha)
	var motion = label.get_node_or_null("CelestialLetterMotion")
	if motion:
		for glyph in motion.letters:
			glyph.modulate = Color(STYLE.TEXT_COLOR,alpha)
