extends SceneTree
const Style := preload("res://celestial/dialog_style.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var shop = preload("res://intermission_shop.gd").new()
	root.add_child(shop)
	var stages: Array[Dictionary] = [
		{"kind":&"blossom","title":"Blossom","pool":[{"id":&"blossom","title":"Blossom","detail":"TO MAKE THINGS EVEN."}]}
	]
	shop.setup(stages,0,{},true)
	# The font helper remains available without exposing the old pedestal copy.
	var accent := Label3D.new()
	shop.add_child(accent)
	Style.apply_3d_text(accent, 44, false)
	assert(accent.font == Style.FONT and accent.font_size == 88)
	assert(accent.outline_size == 0 and accent.modulate == Color("#FF5298"))
	assert(accent.get_node_or_null("CelestialLetterMotion") == null)
	shop.set_focus(1)
	assert(shop.desktop_info_title.text == "Blossom" and shop.desktop_info_body.text == "")
	for i in "TO MAKE THINGS EVEN.":
		assert(Style.FONT.has_char(i.unicode_at(0)))
	shop.stages[0].kind = &"begin_game"
	shop.options[1] = {"id":&"begin_game","title":"Begin Game","detail":"Continue"}
	shop.refresh()
	assert(shop.podium_labels[1].text == "Begin Game")
	shop.set_focus(1)
	assert(shop.desktop_info_title.text == "Begin Game" and shop.desktop_info_body.text == "")
	print("Celestial font helper, glyph coverage, and hidden old selection copy checks passed.")
	quit()

