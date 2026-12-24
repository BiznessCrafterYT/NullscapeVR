extends SceneTree
const Shop := preload("res://intermission_shop.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var wrist := Node3D.new()
	root.add_child(wrist)
	wrist.position = Vector3(12, 2, -4)
	var shop := Shop.new()
	root.add_child(shop)
	shop.position = Vector3(3,0,1)
	var stages: Array[Dictionary] = [{"kind": &"enemy", "title": "Choose Enemy", "pool": [
		{"id": &"first", "title": "First", "icon": preload("res://icons/Blossom.png")},
		{"id": &"second", "name": "Second"},
		{"id": &"third_enemy"}]}]
	shop.setup(stages, 10, {&"enemy": 2}, false, false, wrist)
	# Keep options deterministic regardless of the initial shuffle.
	shop.options.assign(stages[0].pool)
	shop.refresh()
	assert(shop.info_panel.get_parent() == wrist)
	assert(shop.info_panel.position.is_equal_approx(Vector3.UP * 0.1))
	var base := shop.to_global(Vector3(0,0,Shop.PODIUM_Z))
	var hands: Array[AABB] = []
	shop.update_pads(hands, base + Vector3(0,0,3.9))
	assert(shop.focused_slot == 1 and shop.info_panel.heading.text == "Second")
	assert(shop.info_panel.visible)
	shop.update_pads(hands, base + Vector3(0,0,4.0))
	assert(shop.focused_slot == 1)
	shop.update_pads(hands, base + Vector3(0,0,4.01))
	assert(shop.focused_slot == -1 and not shop.info_panel.visible)
	shop.update_pads(hands, base + Vector3(-0.82,0,-2.0))
	assert(shop.focused_slot == 0 and shop.info_panel.heading.text == "First")
	assert(shop.podium_labels[0].text == "")
	shop.update_pads(hands, base + Vector3(0.82,0,0.8))
	assert(shop.focused_slot == 2 and shop.info_panel.heading.text == "Third Enemy")
	assert(shop.podium_labels[2].text == "Third Enemy")
	shop.options[2] = {}
	shop.refresh()
	shop.update_pads(hands, base + Vector3(0.82,0,0.8))
	assert(shop.focused_slot == 1)
	var original_position: Vector3 = shop.info_panel.global_position
	wrist.position += Vector3(100,20,-4)
	assert(shop.info_panel.global_position.is_equal_approx(original_position + Vector3(100,20,-4)))
	assert(shop.info_panel.background.no_depth_test and shop.info_panel.heading.no_depth_test)
	assert(shop.info_panel.heading.render_priority > shop.info_panel.background.render_priority)
	var panel: WeakRef = weakref(shop.info_panel)
	shop.queue_free()
	await process_frame
	await process_frame
	assert(panel.get_ref() == null)
	wrist.queue_free()
	print("4m proximity, closest nonempty slot, all title fallbacks, left anchor movement and cleanup passed")
	quit()
