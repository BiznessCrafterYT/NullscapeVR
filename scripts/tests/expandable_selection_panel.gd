extends SceneTree
const Info := preload("res://selection_info_panel.gd")
const Shop := preload("res://intermission_shop.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var panel := Info.new()
	root.add_child(panel)
	panel.setup()
	panel.set_content("Example (150 Golden Gihs)", "")
	assert(is_equal_approx(panel.panel_height, Info.HEIGHT))
	var title_y: float = panel.heading.position.y
	var short := "A short tip."
	var long := ("A lengthy description that wraps naturally across the width of the panel. " + "\n").repeat(12)
	panel.set_content("Example (150 Golden Gihs)", long)
	assert(panel.panel_height > Info.HEIGHT)
	assert(is_equal_approx(panel.background.position.y + panel.panel_height * 0.5, Info.HEIGHT * 0.5))
	assert(is_equal_approx(panel.heading.position.y, title_y))
	assert(panel.background.position.y - panel.panel_height * 0.5 <= panel.body.position.y - Info.text_height(panel.body) - Info.BOTTOM_PADDING + 0.00001)
	var large_height: float = panel.panel_height
	panel.set_content("Example (150 Golden Gihs)", short)
	assert(panel.panel_height < large_height)
	assert(is_equal_approx(panel.panel_height, Info.HEIGHT))
	panel.set_content("Long heading ".repeat(20), short)
	assert(panel.body.position.y < 0.025)
	assert(panel.body.position.y < panel.heading.position.y - Info.text_height(panel.heading))
	assert(panel.panel_height > Info.HEIGHT)
	panel.queue_free()
	var shop := Shop.new()
	root.add_child(shop)
	var stages: Array[Dictionary] = [{"kind": &"begin_game", "title": "Select", "pool": [
		{"id": &"one", "title": "Example", "panel_description": long, "panel_tips": short}]}]
	shop.setup(stages, 10, {}, true)
	shop.desktop_hover = 1
	shop.set_focus(1)
	await process_frame
	assert(shop.desktop_info.custom_minimum_size.y > 180.0)
	assert(shop.desktop_info.size.y >= shop.desktop_info_body.position.y + shop.desktop_text_height(shop.desktop_info_body))
	var initial_height: float = shop.desktop_info.custom_minimum_size.y
	shop.handle_selection_input(true, false)
	await process_frame
	assert(shop.desktop_info.custom_minimum_size.y < initial_height)
	assert(is_equal_approx(shop.desktop_info.custom_minimum_size.y, 180.0))
	shop.queue_free()
	await process_frame
	print("VR and desktop expandable description/tips, heading anchor and reset passed")
	quit()
