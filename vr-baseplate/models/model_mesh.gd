extends RefCounted


static func load_mesh(scene: PackedScene) -> Mesh:
	var instance := scene.instantiate()
	var mesh: Mesh
	if instance is MeshInstance3D:
		mesh = instance.mesh
	else:
		var children := instance.find_children("*", "MeshInstance3D", true, false)
		mesh = (children.front() as MeshInstance3D).mesh
	instance.free()
	return mesh
