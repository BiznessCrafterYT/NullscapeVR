extends RefCounted

static var cached_outlines: Dictionary[Mesh, ArrayMesh] = {}

static func silhouette_mesh(source: Mesh, cache := true) -> ArrayMesh:
	if cache and cached_outlines.has(source):
		return cached_outlines[source]
	var faces := source.get_faces()
	var edges := {}
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		var normal := (b - a).cross(c - a).normalized()
		if normal.is_zero_approx():
			continue
		for indices in [[0, 1], [1, 2], [2, 0]]:
			var start := faces[i + indices[0]]
			var end := faces[i + indices[1]]
			var p := Vector3i((start * 100000.0).round())
			var q := Vector3i((end * 100000.0).round())
			var key := [p, q] if p < q else [q, p]
			if not edges.has(key):
				edges[key] = [start, end, normal, -normal, false]
			elif not edges[key][4]:
				edges[key][3] = normal
				edges[key][4] = true
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for channel in 3:
		mesh.set_custom_format(channel, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for edge in edges.values():
		var normal: Vector3 = edge[2]
		var other: Vector3 = edge[3]
		if normal.dot(other) > 0.9999:
			continue
		var start: Vector3 = edge[0]
		var end: Vector3 = edge[1]
		for corner in [Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 1)]:
			mesh.set_normal(normal)
			mesh.set_custom(0, Color(start.x, start.y, start.z, corner.y))
			mesh.set_custom(1, Color(end.x, end.y, end.z, 0.0))
			mesh.set_custom(2, Color(other.x, other.y, other.z, 0.0))
			mesh.add_vertex(start if corner.x == 0 else end)
	var outline := mesh.commit()
	if cache:
		cached_outlines[source] = outline
	return outline
