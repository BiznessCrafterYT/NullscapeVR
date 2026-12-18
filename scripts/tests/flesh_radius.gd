extends SceneTree

const Infection := preload("res://flesh/infection.gd")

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
	arena.add_child(infection)
	var traversal := Traversal.new()
	arena.add_child(traversal)
	for kind in traversal.materials:
		var pad := MeshInstance3D.new()
		pad.mesh = BoxMesh.new()
		traversal.add_child(pad)
		pad.position.x = 11.75
		traversal.entries[pad] = kind
	var springer := Springer.new()
	arena.add_child(springer)
	springer.add_child(springer.visual)
	springer.visual.mesh = BoxMesh.new()
	springer.position.x = 11.75
	await physics_frame
	await physics_frame
	infection.advance(0,1,[flesh],[Vector3(12.1,0,0)],traversal,false,false,[springer])
	assert(infection.rank_at(tile,Vector3(12,0,0))==1)
	assert(infection.rank_at(tile,Vector3(12.01,0,0))==0)
	assert(infection.rank_at(tile,Vector3(10,8,0))==0)
	assert(infection.severity == 0 and not springer.infected)
	assert(infection.sphere_image.get_pixel(0,0).a==144)
	infection.airborne_flesh = true
	infection.advance(0.2,1,[flesh],[],traversal,false,false,[springer])
	assert(not springer.infected)
	for pad in traversal.entries:
		assert(not infection.tiles.has(pad))
		pad.position.x = 11
	springer.position.x = 11
	infection.advance(0.2,1,[flesh],[Vector3(11,0,0)],traversal,false,false,[springer])
	assert(springer.infected and infection.severity==1)
	for pad in traversal.entries:
		assert(infection.tiles.has(pad))
	assert(infection.rank_at(tile,Vector3(13,0,0))==0)
	infection.cleanse_all_tiles()
	infection.advance(1,35,[flesh],[])
	assert(not infection.tiles.has(tile))
	infection.bloodier_meat = true
	infection.advance(1.1,35,[flesh],[])
	assert(infection.rank_at(tile,Vector3(24,0,0))==2)
	assert(infection.rank_at(tile,Vector3(24.01,0,0))==0)
	flesh.position.x = 12
	infection.advance(5,35,[flesh],[])
	assert(infection.rank_at(tile,Vector3(-20,0,0))==2)
	infection.advance(5,35,[],[])
	assert(infection.rank_at(tile,Vector3(-20,0,0))==0)
	assert(infection.rank_at(tile,Vector3(25,0,0))==2)
	infection.advance(4.99,35,[],[])
	assert(infection.rank_at(tile,Vector3(25,0,0))==2)
	infection.advance(0.011,35,[],[])
	assert(not infection.tiles.has(tile))
	# A moving source can cross the texture's row boundary.
	for i in 300:
		infection.stamp(tile,Vector3(i*0.01,0,0),12.0,1)
	infection.upload()
	assert(infection.sphere_image.get_height() >= 2)
	assert(infection.sphere_image.get_pixel(43,1).a == 144)
	infection.cleanse(Vector3.ZERO,5.0)
	assert(not infection.tiles.has(tile))
	infection.advance(2.1,1,[],[])
	infection.stamp(tile,Vector3.ZERO,50.0,1)
	infection.upload()
	assert(infection.tiles[tile].patches.is_empty())
	assert(infection.rank_at(tile,Vector3(20,0,0)) == 1)
	infection.mass_infection = true
	infection.advance(2.01,1,[],[])
	assert(infection.rank_at(tile,Vector3(20,0,0)) == 2)
	arena.queue_free()
	await create_timer(0.2).timeout
	print("Flesh checks passed")
	quit()
