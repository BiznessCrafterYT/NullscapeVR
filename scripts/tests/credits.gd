extends SceneTree

const LobbyPanel := preload("res://online/panel.gd")
const Credits := preload("res://online/credits.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	# The actual lobby panel has a depth-tested white pillar, with the
	# credits fully behind it and attached to the same lobby-only board.
	var panel := LobbyPanel.new()
	root.add_child(panel)
	panel.setup(null)
	panel.set_process(false)
	var credits = panel.credits
	credits.set_process(false)
	assert(credits.position.z < -0.25)
	assert(absf(credits.position.y) + Credits.SIZE.y / 2 <= 0.7501)
	assert(Credits.SIZE.x <= 1.84)
	assert(credits.strips.size() == Credits.LINES.size() * 4)
	assert(Credits.LINES == ["NullscapeVR adaptation - Biz", "Nullscape by - MartWaterimp and the Nullscape team", "GO PLAY THE OG!!"])
	var label: Label = credits.strips[Credits.LINES.size()]
	var initial := label.position.y
	credits.advance(0.2)
	assert(is_equal_approx(initial - label.position.y, Credits.PIXELS_PER_METER * 0.2))
	assert(label.get_theme_color(&"font_color") == Color.BLACK)
	credits.advance((credits.cycle - credits.scroll_pixels) / Credits.PIXELS_PER_METER)
	assert(is_zero_approx(credits.scroll_pixels) or is_equal_approx(credits.scroll_pixels, credits.cycle))
	# Copies are exactly one cycle apart, so wrapping never produces a
	# blank interval or a jump in the repeating sequence.
	for i in Credits.LINES.size():
		assert(is_equal_approx(credits.strips[i + Credits.LINES.size()].position.y - credits.strips[i].position.y, credits.cycle))
	panel.board.hide()
	assert(not credits.is_visible_in_tree())
	panel.board.show()
	assert(credits.is_visible_in_tree())
	panel.free()
	print("Lobby credits placement, attributions, speed and seamless repetition passed")
	quit()
