extends MeshInstance3D

var cause: StringName
var velocity := Vector3.ZERO
var age := 0.0
var water: StandardMaterial3D


func _ready() -> void:
	match cause:
		&"springer":
			var flat := SphereMesh.new()
			flat.radius = 0.08
			flat.height = 0.16
			mesh = flat
			basis = Basis.IDENTITY.scaled(Vector3(1.0, 0.12, 1.0))
			set_physics_process(false)
		&"baby":
			var shrink := create_tween()
			shrink.tween_property(self, "scale", Vector3.ZERO, 0.15)
			shrink.tween_callback(queue_free)
			set_physics_process(false)
		&"mart":
			water = StandardMaterial3D.new()
			water.albedo_color = Color(0.27, 0.75, 0.98, 0.76)
			water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			water.roughness = 0.12
			material_override = water
			var drop := SphereMesh.new()
			drop.radius = 0.06
			drop.height = 0.12
			mesh = drop
			basis = Basis.IDENTITY


func _physics_process(delta: float) -> void:
	age += delta
	velocity += Vector3.DOWN * 9.8 * delta
	var finish := global_position + velocity * delta
	if cause == &"mart":
		var query := PhysicsRayQueryParameters3D.create(global_position, finish, 1)
		query.hit_from_inside = true
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			global_position = hit.position + Vector3.UP * 0.025
			splash()
			return
	global_position = finish
	if age >= 4.0:
		queue_free()


func splash() -> void:
	set_physics_process(false)
	scale = Vector3(1.0, 0.18, 1.0)
	for i in 6:
		var droplet := MeshInstance3D.new()
		droplet.mesh = mesh
		droplet.material_override = water
		add_child(droplet)
		droplet.top_level = true
		droplet.global_position = global_position
		droplet.scale = Vector3.ONE * 0.28
		var outward := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6.0)
		var spray := droplet.create_tween()
		spray.tween_property(droplet, "global_position", global_position + outward * 0.15 + Vector3.UP * 0.12, 0.12)
		spray.tween_property(droplet, "global_position", global_position + outward * 0.30, 0.2)
		spray.tween_callback(droplet.queue_free)
	var dry := create_tween().set_parallel()
	dry.tween_property(self, "scale", Vector3(2.7, 0.08, 2.7), 0.65)
	dry.tween_property(water, "albedo_color:a", 0.0, 0.65)
	dry.chain().tween_callback(queue_free)


static func red_mist(world: Node3D, point: Vector3) -> void:
	var cloud := Node3D.new()
	world.add_child(cloud)
	cloud.global_position = point
	var puff := SphereMesh.new()
	puff.radius = 0.024
	puff.height = 0.048
	puff.radial_segments = 8
	puff.rings = 4
	var red := StandardMaterial3D.new()
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(0.92, 0.015, 0.025, 0.6)
	puff.material = red
	var fade := cloud.create_tween().set_parallel()
	for i in 32:
		var mist := MeshInstance3D.new()
		mist.mesh = puff
		mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.add_child(mist)
		var drift := Vector3(randf_range(-1,1), randf_range(-1,1), randf_range(-1,1))
		mist.position = drift * 0.055
		fade.tween_property(mist, "position", drift * 0.26 + Vector3.UP * 0.22, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		fade.tween_property(mist, "scale", Vector3.ONE * randf_range(1.5, 3.0), 2.0)
	fade.tween_property(red, "albedo_color:a", 0.0, 2.0)
	fade.chain().tween_callback(cloud.queue_free)
