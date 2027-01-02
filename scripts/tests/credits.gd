extends SceneTree

const LobbyPanel := preload("res://online/panel.gd")
const Credits := preload("res://online/credits.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var panel := LobbyPanel.new()
	root.add_child(panel)
	panel.setup(null)
	panel.set_process(false)
	var credits = panel.credits
	credits.set_process(false)
	assert(credits.position.z < -0.25)
	assert(absf(credits.position.y) + Credits.SIZE.y / 2 <= 0.7501)
	assert(Credits.SIZE.x <= 1.84)
	assert(credits.strips.size() == Credits.LINES.size() * 8)
	assert(Credits.LINES == ["NullscapeVR adaptation - Biz", "Nullscape by - MartWaterimp and the Nullscape team", "GO PLAY THE OG!!", "Hunger Icon - u/That-french-magician"])
	var label: Label3D = credits.strips[Credits.LINES.size()]
	var initial := label.position.y
	credits.advance(0.2)
	assert(is_equal_approx(label.position.y - initial, 0.2))
	assert(label.modulate.r == 0.0)
	assert(not label.no_depth_test)
	credits.advance(credits.cycle - credits.scroll_meters)
	assert(is_zero_approx(credits.scroll_meters) or is_equal_approx(credits.scroll_meters, credits.cycle))
	for i in Credits.LINES.size():
		assert(is_equal_approx(credits.strips[i].position.y - credits.strips[i + Credits.LINES.size()].position.y, credits.cycle))
	panel.board.hide()
	assert(not credits.is_visible_in_tree())
	panel.board.show()
	assert(credits.is_visible_in_tree())
	panel.free()
	print("Native 3D credits: placement, attribution, upward speed and seamless repetition passed")
	quit()
