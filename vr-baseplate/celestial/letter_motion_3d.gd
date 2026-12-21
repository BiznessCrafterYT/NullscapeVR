extends Node3D

const MOTION := preload("res://celestial/letter_motion.gd")
var elapsed := 0.0
var letters: Array[Label3D] = []
var letter_indices := PackedInt32Array()

func setup(source: Label3D) -> void:
	var lines := source.text.split("\n")
	var line_height := source.font.get_height(source.font_size) * source.pixel_size
	var index := 0
	for row in lines.size():
		var line := lines[row]
		var width := source.font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, source.font_size).x * source.pixel_size
		var left := -width * 0.5
		if source.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT:
			left = 0.0
		elif source.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			left = -width
		var y := (float(lines.size() - 1) * 0.5 - row) * line_height
		for i in line.length():
			var character := line.substr(i, 1)
			if character.strip_edges().is_empty():
				index += 1
				continue
			var glyph := Label3D.new()
			glyph.text = character
			glyph.font = source.font
			glyph.font_size = source.font_size
			glyph.pixel_size = source.pixel_size
			glyph.modulate = source.modulate
			glyph.outline_size = 0
			glyph.no_depth_test = source.no_depth_test
			glyph.render_priority = source.render_priority
			var before := source.font.get_string_size(line.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, source.font_size).x * source.pixel_size if i > 0 else 0.0
			var after := source.font.get_string_size(line.left(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, source.font_size).x * source.pixel_size
			glyph.position = Vector3(left + (before + after) * 0.5, y, 0.0)
			glyph.rotation_degrees.z = MOTION.angle_at(0.0, index)
			add_child(glyph)
			letters.append(glyph)
			letter_indices.append(index)
			index += 1
		index += 1

func _process(delta: float) -> void:
	elapsed += delta
	for i in letters.size():
		letters[i].rotation_degrees.z = MOTION.angle_at(elapsed, letter_indices[i])
