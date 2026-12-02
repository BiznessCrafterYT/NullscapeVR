extends RigidBody3D

const RADIUS := preload("res://generated_level.gd").GIH_SIZE
const THICKNESS := 0.012
const ACTIONS := [&"ax_button", &"by_button", &"trigger_click", &"grip_click"]
const GRIP_BIT := 1 << 3

var holder := -1
var grab_button := 0
var previous_position := Vector3.ZERO
var collider := CollisionShape3D.new()
var carry_shape: CollisionShape3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	continuous_cd = true
	freeze_mode = FREEZE_MODE_KINEMATIC
	freeze = true
	var shape := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for side in [-1, 1]:
		for vertex in 8:
			var edge := rim_point(vertex, RADIUS)
			points.append(Vector3(edge.x, side * THICKNESS, edge.y))
	shape.points = points
	collider.shape = shape
	add_child(collider)
	var face := gold_material(Color("#c38c29"))
	var relief := gold_material(Color("#ffdb71"))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		for vertex in 8:
			wedge(surface, Vector2.ZERO, rim_point(vertex, RADIUS), rim_point(vertex + 1, RADIUS), side * THICKNESS * 0.5)
	var disk_mesh := surface.commit()
	surface.clear()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		var height: float = side * THICKNESS
		for vertex in 8:
			var next := vertex + 1
			wedge(surface, rim_point(vertex, RADIUS), rim_point(next, RADIUS), rim_point(next, RADIUS * 0.91), height)
			wedge(surface, rim_point(vertex, RADIUS), rim_point(next, RADIUS * 0.91), rim_point(vertex, RADIUS * 0.91), height)
			line(surface, rim_point(vertex, RADIUS / 3.0), rim_point(next, RADIUS / 3.0), height)
		for direction in [-1.0, 1.0]:
			var start := Vector2(direction * RADIUS * 0.12, RADIUS * 0.26)
			var octagon_slope := sqrt(2.0) - 1.0
			var edge_y := RADIUS * 0.94 - absf(start.x) * octagon_slope
			line(surface, start, Vector2(start.x, edge_y), height)
			var slant := tan(deg_to_rad(10.0))
			var length := (edge_y - start.y) / (1.0 + slant * octagon_slope)
			line(surface, start, start + Vector2(direction * slant, 1.0) * length, height)
	for vertex in 8:
		var a := rim_point(vertex, RADIUS)
		var b := rim_point(vertex + 1, RADIUS)
		var outward := Vector3(a.x + b.x, 0.0, a.y + b.y).normalized()
		surface.set_normal(outward)
		for point in [
			Vector3(a.x, -THICKNESS, a.y), Vector3(b.x, -THICKNESS, b.y), Vector3(b.x, THICKNESS, b.y),
			Vector3(a.x, -THICKNESS, a.y), Vector3(b.x, THICKNESS, b.y), Vector3(a.x, THICKNESS, a.y),
		]:
			surface.add_vertex(point)
	var relief_mesh := surface.commit()
	add_model(disk_mesh, face)
	add_model(relief_mesh, relief)
	previous_position = global_position


static func buttons(controller: XRController3D) -> int:
	var mask := 0
	for i in ACTIONS.size():
		if controller.is_button_pressed(ACTIONS[i]):
			mask |= 1 << i
	if controller.get_float(&"grip") >= 0.65:
		mask |= GRIP_BIT
	return mask


func touches_hand(hand_position: Vector3, hand_radius: float) -> bool:
	var point := to_local(hand_position)
	if absf(point.y) > THICKNESS + hand_radius:
		return false
	for edge in 4:
		var normal := rim_point(edge, 1.0).rotated(PI / 8.0)
		if absf(Vector2(point.x, point.z).dot(normal)) > RADIUS * cos(PI / 8.0) + hand_radius:
			return false
	return true


func grab(hand: int, button: int, follower: CharacterBody3D) -> void:
	holder = hand
	grab_button = button
	freeze = true
	collision_mask = 0
	carry_shape = CollisionShape3D.new()
	carry_shape.shape = collider.shape
	carry_shape.transform = follower.global_transform.affine_inverse() * global_transform
	follower.add_child(carry_shape)


func align_carry_shape(controller_basis: Basis) -> void:
	var follower := carry_shape.get_parent() as CharacterBody3D
	var desired := Transform3D(controller_basis.orthonormalized() * Basis(Vector3.RIGHT, PI / 2.0), follower.global_position)
	if carry_shape.global_transform.is_equal_approx(desired):
		return
	# Preserve the last clear pose when a wrist turn would put the token inside terrain.
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = carry_shape.shape
	query.transform = desired
	query.collision_mask = follower.collision_mask
	if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		carry_shape.global_transform = desired


func sync_carry_pose() -> void:
	if is_instance_valid(carry_shape):
		global_transform = carry_shape.global_transform


func clear_carry_shape() -> void:
	if is_instance_valid(carry_shape):
		carry_shape.disabled = true
		carry_shape.queue_free()
		carry_shape = null


func release(velocity: Vector3) -> void:
	sync_carry_pose()
	clear_carry_shape()
	holder = -1
	grab_button = 0
	collision_mask = 1
	freeze = false
	sleeping = false
	linear_velocity = velocity
	angular_velocity = Vector3.ZERO


func rim_point(vertex: int, radius: float) -> Vector2:
	return Vector2.UP.rotated(vertex * TAU / 8.0) * radius


func wedge(surface: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, height: float) -> void:
	surface.set_normal(Vector3.UP if height > 0.0 else Vector3.DOWN)
	for point in [a, b, c]:
		surface.add_vertex(Vector3(point.x, height, point.y))


func line(surface: SurfaceTool, a: Vector2, b: Vector2, height: float) -> void:
	var edge := (b - a).orthogonal().normalized() * RADIUS * 0.023
	wedge(surface, a - edge, b - edge, b + edge, height)
	wedge(surface, a - edge, b + edge, a + edge, height)


func gold_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.32
	material.roughness = 0.36
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func add_model(mesh: Mesh, material: Material) -> void:
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	add_child(visual)
