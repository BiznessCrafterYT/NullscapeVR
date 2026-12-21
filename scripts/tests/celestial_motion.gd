extends SceneTree
const Style := preload("res://celestial/dialog_style.gd")
const Motion := preload("res://celestial/letter_motion.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var signs := {}
	for i in 30:
		var start := Motion.angle_at(0.0, i)
		signs[start] = true
		assert(absf(start) == 15.0)
		assert(is_zero_approx(Motion.angle_at(0.1, i)))
		assert(is_equal_approx(Motion.angle_at(0.2, i), -start))
		assert(is_equal_approx(Motion.angle_at(0.99, i), -start))
		assert(is_equal_approx(Motion.angle_at(1.0, i), -start))
		assert(is_equal_approx(Motion.angle_at(1.2, i), start))
		assert(is_equal_approx(Motion.angle_at(2.0, i), start))
	assert(signs.size() == 2)
	var label := Label3D.new()
	root.add_child(label)
	label.text = "HELLO WORLD."
	Style.apply_3d_text(label, 44)
	var group = label.get_node("CelestialLetterMotion")
	assert(group.letters.size() == 11)
	for i in group.letters.size():
		assert(absf(group.letters[i].rotation_degrees.z) == 15.0)
	group._process(0.1)
	for glyph in group.letters:
		assert(is_zero_approx(glyph.rotation_degrees.z))
	Style.apply_3d_text(label, 44, false)
	assert(label.get_node_or_null("CelestialLetterMotion") == null)
	assert(label.modulate == Style.TEXT_COLOR and label.text == "HELLO WORLD.")
	var rich := RichTextLabel.new()
	root.add_child(rich)
	Style.add_rich_text(rich, "HELLO", 16)
	assert(rich.get_parsed_text() == "HELLO")
	print("Celestial motion and static opt-out checks passed")
	quit()
