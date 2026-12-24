extends SceneTree
const Shop := preload("res://intermission_shop.gd")
const InfoPanel := preload("res://selection_info_panel.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var shop := Shop.new()
	root.add_child(shop)
	var photo := preload("res://icons/Blossom.png")
	var stages: Array[Dictionary] = [{"kind": &"begin_game", "title": "Select", "pool": [
		{"id": &"one", "title": "One", "detail": "Old flavor", "icon": photo}]}]
	shop.setup(stages, 10, {}, false)
	assert(shop.podium_labels[1].text == "" and shop.podium_icons[1].visible)
	assert(shop.pedestal_nodes[1].size() == 2 and not shop.reroll_pad.visible)
	assert(shop.button_bounds.size() == 1)
	assert(not shop.info_panel.visible)
	var hands: Array[AABB] = []
	shop.update_pads(hands, Vector3(0,0,-0.6))
	assert(shop.focused_slot == 1 and shop.info_panel.visible)
	assert(shop.info_panel.heading.text == "One" and shop.info_panel.body.text == "")
	assert(shop.info_panel.heading.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT)
	assert(shop.info_panel.body.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT)
	assert(is_equal_approx(shop.info_panel.heading.position.x, shop.info_panel.body.position.x))
	shop.options[1]["cost"] = 5
	shop.refresh()
	assert(shop.info_panel.heading.text == "One (5 Golden Gihs)")
	shop.options[1]["cost"] = 0
	shop.refresh()
	assert(shop.info_panel.heading.text == "One (0 Golden Gihs)")
	shop.options[1]["cost"] = 5
	shop.update_pads(hands, Vector3(0,0,-0.6), true)
	assert(shop.showing_tips and shop.info_panel.body.text == "")
	shop.update_pads(hands, Vector3(0,0,4.0), false, true)
	assert(not shop.info_panel.visible and not shop.confirming)
	shop.options[1].erase("icon")
	shop.refresh()
	assert(shop.podium_labels[1].visible and shop.podium_labels[1].text == "One")
	shop.update_pads(hands, Vector3(0,0,-0.6), false, true, false)
	assert(not shop.confirming and shop.focused_slot == -1)
	shop.read_only = true
	shop.update_pads(hands, Vector3(0,0,-0.6), false, true)
	assert(not shop.confirming and shop.info_panel.visible)
	shop.read_only = false
	shop.update_pads(hands, Vector3(0,0,-0.6), false, true)
	assert(shop.confirming)
	assert(InfoPanel.background_color(Vector2(0,0.5)) == InfoPanel.OUTLINE)
	assert(InfoPanel.background_color(Vector2(0.012,0.5)).is_equal_approx(Color.BLACK))
	assert(InfoPanel.background_color(Vector2(0.5,0.012)).is_equal_approx(Color.BLACK))
	assert(InfoPanel.background_color(Vector2(0.5,0.5)).is_equal_approx(InfoPanel.INTERIOR))
	await shop.finished
	assert(shop.complete)
	shop.queue_free()
	var desktop := Shop.new()
	root.add_child(desktop)
	desktop.setup(stages, 10, {}, true)
	desktop.options[1]["cost"] = 5
	desktop.desktop_hover = 1
	desktop.set_focus(1)
	assert(desktop.desktop_info.visible and desktop.desktop_info_title.text == "One (5 Golden Gihs)")
	assert(desktop.desktop_info_title.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT)
	assert(desktop.desktop_info_body.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT)
	assert(desktop.desktop_slots[1] is Control and not desktop.desktop_slots[1] is Button)
	desktop.queue_free()
	await process_frame
	print("Selection icon/fallback, focus, X/Y, guest, menu, desktop and four-sided gradient passed")
	quit()
