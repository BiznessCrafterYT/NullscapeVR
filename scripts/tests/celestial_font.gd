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
	var accent: Label3D = shop.red_labels[1]
	assert(accent.font == Style.FONT)
	assert(accent.font_size == shop.podium_labels[1].font_size * 2)
	assert(accent.outline_size == 0 and accent.modulate == Color("#FF5298"))
	assert(shop.desktop_details[1].get_parsed_text() == "Blossom\nTO MAKE THINGS EVEN.")
	assert(shop.desktop_details[1].visible)
	for i in "TO MAKE THINGS EVEN.":
		assert(Style.FONT.has_char(i.unicode_at(0)))
	shop.stages[0].kind = &"begin_game"
	shop.options[1] = {"id":&"begin_game","title":"Begin Game","detail":"Continue"}
	shop.refresh()
	assert(accent.outline_size == shop.podium_labels[1].outline_size)
	assert(accent.font == shop.podium_labels[1].font and not accent.visible)
	print("Celestial font passed VR and desktop styling, glyph coverage, and style reset checks.")
	quit()
