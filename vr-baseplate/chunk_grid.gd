extends Node3D

## Integer coordinates refer to chunk volumes. Each chunk scene has its
## origin at the center of its bottom face and uses +Y as up.
const FOOT := 0.3048
const TILE_SCALE := Vector3(4.5, 1.5, 4.5)
const TILE_FOOT := TILE_SCALE * FOOT
const CHUNK_SIZE := 5.0 * TILE_FOOT
const QUARTER_TURN := PI / 2.0


func cell_origin(cell: Vector3i) -> Vector3:
	return Vector3(cell) * CHUNK_SIZE


func place_chunk(scene: PackedScene, cell: Vector3i, quarter_turns := 0) -> Node3D:
	var instance := scene.instantiate() as Node3D
	assert(instance != null, "Chunk scenes must have a Node3D root.")
	instance.position = cell_origin(cell)
	instance.rotation.y = quarter_turns * QUARTER_TURN
	add_child(instance)
	return instance
