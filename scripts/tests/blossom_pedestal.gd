extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var shop = preload("res://intermission_shop.gd").new()
	root.add_child(shop)
	var stages: Array[Dictionary] = [{"kind":&"blossom","title":"Blossom","pool":[{"id":&"blossom","title":"Blossom","detail":"TO MAKE THINGS EVEN."}]}]
	shop.setup(stages,0,{&"blossom":3},false,true)
	assert(shop.options.size()==3 and shop.options[0].is_empty() and shop.options[2].is_empty())
	assert(shop.options[1].id==&"blossom")
	assert(not shop.can_reroll(&"blossom"))
	assert(not shop.reroll_pad.visible and not shop.pedestal_nodes[0][0].visible)
	assert(shop.red_labels[1].text=="TO MAKE THINGS EVEN." and shop.red_labels[1].font_size==88 and shop.red_labels[1].modulate==Color("#FF5298"))
	shop.select(1)
	await shop.finished
	assert(shop.selections[&"blossom"]==&"blossom")
	print("Blossom pedestal checks passed")
	quit()
