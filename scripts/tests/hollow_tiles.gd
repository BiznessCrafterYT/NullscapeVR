extends SceneTree

class Level extends Node3D:
	var tile_material := ShaderMaterial.new()
	var trihs := {}
	var drifting_pickups := {}
	var closest_gih: Node3D
	var gem := Node3D.new()

	func query_pickup_cells(_bounds: AABB, results: Dictionary) -> void:
		results[gem] = true

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var level := Level.new()
	root.add_child(level)
	var chunks := Node3D.new()
	chunks.name = "Chunks"
	level.add_child(chunks)
	var tile := Node3D.new()
	chunks.add_child(tile)
	var body := StaticBody3D.new()
	tile.add_child(body)
	var collision := CollisionShape3D.new()
	var original := BoxShape3D.new()
	collision.shape = original
	body.add_child(collision)
	var visual := MeshInstance3D.new()
	visual.mesh = BoxMesh.new()
	body.add_child(visual)
	tile.add_child(level.gem)
	level.gem.set_meta("rest_position", Vector3.ZERO)
	var hollow := preload("res://icbm/hollow.gd").new()
	level.add_child(hollow)
	hollow.setup(level)
	hollow.blast(Vector3.ZERO, 8.0)
	assert(collision.disabled and not level.gem.visible)
	var texture := hollow.event_texture
	hollow.advance(4.0, null)
	hollow.blast(Vector3.RIGHT * 7.0, 8.0)
	assert(hollow.event_texture == texture)
	hollow.advance(10.999, null)
	assert(collision.disabled and hollow.point_cut(Vector3.ZERO))
	hollow.advance(0.0011, null)
	assert(not collision.disabled and level.gem.visible)
	assert(not hollow.point_cut(Vector3.ZERO) and hollow.point_cut(Vector3.RIGHT * 9.0))
	hollow.advance(4.0, null)
	assert(hollow.events.is_empty() and collision.shape == original)
	hollow.blast(Vector3.UP * 8.0, 8.0)
	assert(collision.shape is ConcavePolygonShape3D)
	hollow.advance(15.0, null)
	assert(collision.shape == original)
	hollow.index_tile(tile, true)
	assert(hollow.cells.is_empty() and hollow.cached_faces.is_empty())
	hollow.index_tile(tile)
	hollow.blast(Vector3.ZERO, 8.0)
	assert(collision.disabled)
	level.queue_free()
	await create_timer(0.2).timeout
	print("Hollow Tiles checks passed")
	quit()
