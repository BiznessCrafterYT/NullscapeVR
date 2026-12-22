extends Node3D
const STYLE := preload("res://celestial/dialog_style.gd")
const AURA := preload("res://celestial/aura.gd")
const RECTANGLE_SHADER := preload("res://celestial/dialogue_rectangles.gdshader")
const BASE_FONT := 48
const PIXEL_SIZE := 0.0012
const MAX_WIDTH := 1.25
const SPAWN_INTERVAL := AURA.SPAWN_INTERVAL / 3.0
const FADE_TIME := AURA.GROW_TIME
const LIFETIME := AURA.LIFETIME
const POOL_SIZE := 31
var label: Label3D
var rectangles: MultiMeshInstance3D
var mesh: MultiMesh
var lines: Array[Rect2] = []
var ages := PackedFloat32Array()
var peak_opacities := PackedFloat32Array()
var bounds: Array[Rect2] = []
var cursor := 0
var spawn_clock := 0.0
var line_alpha := 0.0
var rng := RandomNumberGenerator.new()

func setup() -> void:
	rng.randomize()
	label = Label3D.new()
	label.pixel_size = PIXEL_SIZE
	label.no_depth_test = true
	label.render_priority = 123
	add_child(label)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mesh = MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.mesh = quad
	mesh.instance_count = POOL_SIZE
	rectangles = MultiMeshInstance3D.new()
	rectangles.multimesh = mesh
	var material := ShaderMaterial.new()
	material.shader = RECTANGLE_SHADER
	material.render_priority = 122
	rectangles.material_override = material
	rectangles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rectangles)
	for i in POOL_SIZE:
		ages.append(LIFETIME)
		peak_opacities.append(0.0)
		bounds.append(Rect2())
		mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*0.0001),Vector3(0,0,-0.005)))
		mesh.set_instance_color(i,Color(0,0,0,0))
	hide()

func show_line(message: String) -> void:
	lines.clear()
	var font_size := BASE_FONT * STYLE.SIZE_MULTIPLIER
	var wrapped := PackedStringArray()
	var line := ""
	for word in message.split(" ", false):
		var next := word if line.is_empty() else line + " " + word
		if not line.is_empty() and STYLE.FONT.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x * PIXEL_SIZE > MAX_WIDTH:
			wrapped.append(line)
			line = word
		else:
			line = next
	if not line.is_empty():
		wrapped.append(line)
	label.text = "\n".join(wrapped)
	STYLE.apply_3d_text(label, BASE_FONT)
	var line_height := STYLE.FONT.get_height(font_size)*PIXEL_SIZE
	for i in wrapped.size():
		var width := STYLE.FONT.get_string_size(wrapped[i],HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x * PIXEL_SIZE + 0.045
		var height := line_height + 0.015
		var y := (float(wrapped.size()-1)*0.5-i)*line_height
		lines.append(Rect2(Vector2(-width*0.5,y-height*0.5),Vector2(width,height)))
	spawn_clock = 0.0
	cursor = 0
	ages.fill(LIFETIME)
	set_alpha(0.0)
	paint()
	show()

func envelope(age: float) -> float:
	return clampf(1.0 - absf(age-FADE_TIME)/FADE_TIME,0.0,1.0)

func choose_rectangle() -> Rect2:
	var chosen := Rect2()
	var lowest := INF
	# Favor lighter parts of the text instead of repeatedly darkening one area.
	for attempt in 6:
		var line: Rect2 = lines[rng.randi_range(0,lines.size()-1)]
		var size := line.size * Vector2(rng.randf_range(0.12,0.28),rng.randf_range(0.65,1.0))
		var position := line.position + (line.size-size)*Vector2(rng.randf(),rng.randf())
		var candidate := Rect2(position,size)
		var score := 0.0
		for i in POOL_SIZE:
			if ages[i] < LIFETIME:
				score += candidate.intersection(bounds[i]).get_area() * peak_opacities[i] * envelope(ages[i])
		score /= maxf(candidate.get_area(),0.000001)
		if score < lowest:
			lowest = score
			chosen = candidate
	return chosen

func advance(delta: float) -> void:
	if lines.is_empty():
		return
	spawn_clock += delta
	for i in POOL_SIZE:
		ages[i] += delta
	while spawn_clock + 0.000000001 >= SPAWN_INTERVAL:
		spawn_clock = maxf(0.0,spawn_clock-SPAWN_INTERVAL)
		var rect := choose_rectangle()
		ages[cursor] = spawn_clock
		peak_opacities[cursor] = rng.randf_range(0.2,0.5)
		bounds[cursor] = rect
		var center := rect.get_center()
		mesh.set_instance_transform(cursor,Transform3D(Basis.IDENTITY.scaled(Vector3(rect.size.x,rect.size.y,1.0)),Vector3(center.x,center.y,-0.005)))
		cursor = (cursor + 1) % POOL_SIZE
	paint()

func opacity_at(i: int) -> float:
	return peak_opacities[i]*envelope(ages[i])*line_alpha

func paint() -> void:
	for i in POOL_SIZE:
		mesh.set_instance_color(i,Color(0,0,0,opacity_at(i)))

func _process(delta: float) -> void:
	if visible:
		advance(delta)

func set_alpha(alpha: float) -> void:
	line_alpha = alpha
	var motion = label.get_node_or_null("CelestialLetterMotion")
	if motion:
		for glyph in motion.letters:
			glyph.modulate = Color(STYLE.TEXT_COLOR,alpha)
