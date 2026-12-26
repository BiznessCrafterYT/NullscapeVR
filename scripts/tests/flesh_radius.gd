extends SceneTree

const Infection := preload("res://flesh/infection.gd")
const Rules := preload("res://modpacks/registry.gd")

class Arena extends Node3D:
	var tile_material := ShaderMaterial.new()

class Flesh extends Node3D:
	const RADIUS := 0.45

class Springer extends Node3D:
	var visual := MeshInstance3D.new()
	var infected := false
	func apply_flesh():
		infected = true

class Traversal extends Node3D:
	var touching := {}
	var materials := {&"jump_pad":StandardMaterial3D.new(),&"grapple_point":StandardMaterial3D.new()}
	var entries := {}
	func pads_touching(_point,_radius):
		return entries.keys()

func _initialize():
	call_deferred("run")

func run():
	var arena := Arena.new()
	root.add_child(arena)
	arena.tile_material.shader = preload("res://tile_surface.gdshader")
	var chunks := Node3D.new()
	chunks.name = "Chunks"
	arena.add_child(chunks)
	var tile := Node3D.new()
	chunks.add_child(tile)
	var body := StaticBody3D.new()
	tile.add_child(body)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60,1,6)
	collision.shape = box
	body.add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box.size
	visual.mesh = mesh
	visual.material_override = arena.tile_material
	body.add_child(visual)
	body.position.y = -0.5
	var flesh := Flesh.new()
	arena.add_child(flesh)
	var infection := Infection.new()
	infection.spherical_infection = true
	arena.add_child(infection)
	var traversal := Traversal.new()
	arena.add_child(traversal)
	for kind in traversal.materials:
		var pad := MeshInstance3D.new()
		pad.mesh = BoxMesh.new()
		traversal.add_child(pad)
		pad.position.x = 5.75
		traversal.entries[pad] = kind
	var springer := Springer.new()
	arena.add_child(springer)
	springer.add_child(springer.visual)
	springer.visual.mesh = BoxMesh.new()
	springer.position.x = 5.75
	await physics_frame
	await physics_frame
	infection.advance(0,1,[flesh],[Vector3(6.1,0,0)],traversal,false,false,[springer])
	assert(infection.rank_at(tile,Vector3(6,0,0))==1)
	assert(infection.rank_at(tile,Vector3(6.01,0,0))==0)
	assert(infection.rank_at(tile,Vector3(10,8,0))==0)
	assert(infection.severity == 0 and not springer.infected)
	assert(infection.sphere_image.get_pixel(0,0).a==36)
	infection.airborne_flesh = true
	infection.advance(0.2,1,[flesh],[],traversal,false,false,[springer])
	assert(not springer.infected)
	for pad in traversal.entries:
		assert(not infection.tiles.has(pad))
		pad.position.x = 5
	springer.position.x = 5
	infection.advance(0.2,1,[flesh],[Vector3(5,0,0)],traversal,false,false,[springer])
	assert(springer.infected and infection.severity==1)
	for pad in traversal.entries:
		assert(infection.tiles.has(pad))
	assert(infection.rank_at(tile,Vector3(6.5,0,0))==0)
	infection.cleanse_all_tiles()
	infection.advance(1,20,[flesh],[])
	assert(not infection.tiles.has(tile))
	infection.bloodier_meat = 1
	infection.advance(1.1,20,[flesh],[])
	assert(infection.rank_at(tile,Vector3(12,0,0))==2)
	assert(infection.rank_at(tile,Vector3(12.01,0,0))==0)
	flesh.position.x = 6
	infection.advance(5,20,[flesh],[])
	assert(infection.rank_at(tile,Vector3(-10,0,0))==2)
	infection.advance(5,20,[],[])
	assert(infection.rank_at(tile,Vector3(-10,0,0))==0)
	assert(infection.rank_at(tile,Vector3(12.5,0,0))==2)
	infection.advance(4.99,20,[],[])
	assert(infection.rank_at(tile,Vector3(12.5,0,0))==2)
	infection.advance(0.011,20,[],[])
	assert(not infection.tiles.has(tile))
	# A moving source can cross the texture's row boundary.
	for i in 300:
		infection.stamp(tile,Vector3(i*0.01,0,0),6.0,1)
	infection.upload()
	assert(infection.sphere_image.get_height() >= 2)
	assert(infection.sphere_image.get_pixel(43,1).a == 36)
	infection.cleanse(Vector3.ZERO)
	assert(infection.rank_at(tile,Vector3.ZERO)==0)
	infection.advance(3.1,1,[],[])
	infection.stamp(tile,Vector3.ZERO,50.0,1)
	infection.upload()
	assert(infection.tiles[tile].patches.is_empty())
	assert(infection.rank_at(tile,Vector3(20,0,0)) == 1)
	infection.mass_infection = true
	infection.advance(2.01,1,[],[])
	assert(infection.rank_at(tile,Vector3(20,0,0)) == 2)
	infection.mass_infection = false
	infection.cleanse(Vector3.ZERO,traversal,[springer])
	assert(infection.rank_at(tile,Vector3(8,0,0))==0)
	assert(infection.rank_at(tile,Vector3(8.01,0,0))==2)
	assert(infection.sphere_image.get_pixel(0,0).a == -64)
	assert(not springer.infected)
	infection.advance(2.99,1,[flesh],[],traversal,false,false,[springer])
	assert(not springer.infected and infection.rank_at(tile,Vector3.ZERO)==0)
	for pad in traversal.entries:
		assert(not infection.tiles.has(pad))
	infection.advance(0.2,1,[],[])
	assert(infection.rank_at(tile,Vector3.ZERO)==0)
	infection.advance(0.2,1,[flesh],[],traversal,false,false,[springer])
	assert(springer.infected and infection.rank_at(tile,Vector3.ZERO)>0)
	for pad in traversal.entries:
		assert(infection.tiles.has(pad))
	assert(infection.infect_player(1,1.0))
	infection.advance(5,1,[],[])
	assert(infection.infect_player(2,1.0) and infection.remaining == 6)
	infection.advance(1,1,[],[])
	assert(not infection.infect_player(2,1.0) and infection.remaining == 5)
	infection.advance(5,1,[],[])
	assert(infection.severity == 0 and infection.immunity == 3)
	infection.advance(2.99,1,[],[])
	assert(not infection.infect_player(1,1.0) and not infection.infect_player(2,1.0))
	infection.advance(0.02,1,[],[])
	assert(infection.infect_player(1,1.0))
	assert(infection.clear_player() and infection.immunity == 3)
	for stacks in 3:
		infection.bloodier_meat = stacks
		infection.configure_level(1)
		assert(infection.infection_radius() == 6*(1+stacks))
		infection.configure_level(28)
		assert(infection.infection_radius() == 9*(1+stacks))
	infection.advance(3.1,28,[flesh],[flesh.position])
	assert(infection.remaining == 9 and infection.severity == 2)
	infection.advance(14.99,28,[],[])
	assert(infection.rank_at(tile,Vector3.ZERO)==2)
	infection.advance(0.02,28,[],[])
	assert(not infection.tiles.has(tile))
	# Default mode covers whole tiles, and a Bell clears the entire affected tile.
	infection.queue_free()
	await process_frame
	var whole := Infection.new()
	arena.add_child(whole)
	flesh.position = Vector3.ZERO
	whole.advance(0.1, 1, [flesh], [])
	assert(whole.rank_at(tile, Vector3(29,0,0)) == 1)
	assert(whole.tiles[tile].patches.is_empty() and whole.sphere_image == null)
	assert(whole.infection_radius() == 12 and whole.bell_radius() == 16)
	whole.cleanse(Vector3.ZERO)
	assert(whole.rank_at(tile, Vector3(29,0,0)) == 0)
	whole.advance(2.9, 1, [flesh], [])
	assert(not whole.tiles.has(tile))
	whole.advance(0.2, 1, [flesh], [])
	assert(whole.rank_at(tile, Vector3(29,0,0)) == 1)
	# Packs are independent, while Casual's pre-existing exclusion remains.
	assert(Rules.PACKS["vanilla+"] == "Vanilla+" and Rules.PACKS["vr+"] == "VR+")
	for id in [&"enhancing_thew", &"war_horse", &"high_pain_tolerance", &"nano_fiber"]:
		assert(not Rules.allows(id, {}))
		var pack: String = Rules.CONTENT[id]
		assert(Rules.allows(id, {pack: true}))
		assert(not Rules.allows(id, {"vanilla+" if pack == "vr+" else "vr+": true}))
	Rules.casual = true
	assert(not Rules.allows(&"war_horse", {"vanilla+": true}))
	assert(Rules.allows(&"enhancing_thew", {"vanilla+": true}))
	Rules.casual = false
	arena.queue_free()
	await create_timer(0.2).timeout
	print("Flesh checks passed")
	quit()
