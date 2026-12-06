extends Node3D
const GRID := preload("res://chunk_grid.gd")
var volatile := false
var age := 0.0
var inside := false
var spheres: Array[MeshInstance3D] = []
var circles: Array[MeshInstance3D] = []

func _ready() -> void:
	var shell := SphereMesh.new()
	shell.radius = 1
	shell.height = 2
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red.cull_mode = BaseMaterial3D.CULL_DISABLED
	red.albedo_color = Color(0.65,0.04,0.09,0.17)
	shell.material = red
	var ring := TorusMesh.new()
	ring.inner_radius = 0.78
	ring.outer_radius = 0.88
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	ring.material = black
	for i in (6 if volatile else 4):
		var sphere := MeshInstance3D.new()
		sphere.mesh = shell
		add_child(sphere)
		spheres.append(sphere)
		var circle := MeshInstance3D.new()
		circle.mesh = ring
		add_child(circle)
		circles.append(circle)
	hide()

func step(delta: float, player: Vector3, probes := PackedVector3Array(), contacts: Array[Dictionary] = []) -> int:
	if not visible:
		var angle := randf()*TAU
		for i in spheres.size():
			var pos := player + Vector3.RIGHT.rotated(Vector3.UP,angle + i*TAU/spheres.size())*randf_range(1.0,2.0*GRID.CHUNK_SIZE.x)
			spheres[i].global_position = pos
			circles[i].global_position = pos
		age = 0
		show()
	age += delta
	var radius := minf(age/1.5,1.0)*5.0
	var hits := 0
	for i in spheres.size():
		spheres[i].scale = Vector3.ONE*maxf(radius,0.001)
		var direction := player - circles[i].global_position
		if direction.length_squared() > 0.0001:
			circles[i].basis = Basis(Quaternion(Vector3.UP,direction.normalized())).scaled(Vector3.ONE*(1.0+0.18*sin(age*6)))
		if direction.length_squared() <= radius*radius: hits += 1
	inside = hits > 0
	if age >= (4.0 if volatile else 4.5):
		for sphere in spheres:
			var affected := {}
			for i in probes.size():
				if probes[i].distance_squared_to(sphere.global_position) <= radius ** 2:
					affected[i] = Vector3.ZERO
			if not affected.is_empty():
				contacts.append(affected)
		inside = false
		hide()
		return hits
	return 0
