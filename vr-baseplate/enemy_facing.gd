extends RefCounted

static func update(sprite: SpriteBase3D) -> void:
	var camera := sprite.get_viewport().get_camera_3d()
	if camera == null or not sprite.is_visible_in_tree():
		return
	var toward := camera.global_position - sprite.global_position
	if toward.length_squared() < 0.000001:
		return
	var up := Vector3.UP
	if toward.normalized().cross(up).length_squared() < 0.000001:
		up = Vector3.BACK
	sprite.look_at(camera.global_position, up, true)
