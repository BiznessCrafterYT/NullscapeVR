extends RefCounted

const DETAILS := {
	&"ninja_belt": "A relocates your statue every 30s · 30s stamina · drain doubles every 50m",
	&"shark_tail": "Enter Spirit form in midair",
	&"miniature_hourglass": "Freeze your statue · halve relocation cooldown · drain doubles every 75m",
	&"enhancing_thew": "Fling: Y drops straight down, A keeps speed · hold for stronger gravity",
	&"shield": "Blocks a hit in your body only · Spirit has its own shield",
}
const FLING_SPEED_PER_METER := 1.0
const FLING_RANGE_MULTIPLIER := 2.0

var statue: CharacterBody3D
var active: bool:
	get: return is_instance_valid(statue)
var charge := 1.0
var exhausted := 0.0
var relocation := 0.0
var shield := true
var shield_grace := 0.0
var launch := Vector3.ZERO
var launch_window := 0.0
var exit_range := 0.0
var exit_time := 0.0
var flinging := false
var drop_button := 0
var extra_gravity := 0.0
var vertical := false
var bar: MeshInstance3D
var vignette: MeshInstance3D


func setup(game) -> void:
	bar = panel(game.wrist_anchors[1], preload("res://spirit/stamina.gdshader"), Vector2(0.16, 0.016))
	vignette = panel(game.head, preload("res://spirit/vignette.gdshader"), Vector2.ONE)
	vignette.position.z = -0.5
	vignette.extra_cull_margin = 4.0
	vignette.material_override.render_priority = 123


func panel(parent: Node, shader: Shader, size: Vector2) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = size
	view.mesh = mesh
	view.material_override = ShaderMaterial.new()
	view.material_override.shader = shader
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.hide()
	parent.add_child(view)
	return view


func present(game) -> void:
	var hand: MeshInstance3D = game.hand_visuals[1]
	bar.visible = hand.visible
	if bar.visible:
		bar.position = (Vector3.LEFT if vertical else Vector3.DOWN) * 0.105
		bar.basis = Basis(Vector3.BACK, PI * 0.5 if vertical else 0.0)
		bar.material_override.set_shader_parameter("charge", charge)
	vignette.visible = charge < 0.3
	if vignette.visible:
		vignette.material_override.set_shader_parameter("intensity", 1.0 - smoothstep(0.0, 0.3, charge))


func reset(game) -> void:
	if active:
		remove_statue(game)
	if bar:
		bar.hide()
		vignette.hide()
	charge = 1.0
	exhausted = 0.0
	relocation = 0.0
	shield = true
	shield_grace = 0.0
	launch_window = 0.0
	exit_time = 0.0
	end_fling()


func feet(game) -> Vector3:
	return game.head.global_position - Vector3.UP * game.body_depth


func sync_form(game) -> void:
	for hand in game.hand_visuals:
		var surface := hand.material_override as StandardMaterial3D
		surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS if active else BaseMaterial3D.TRANSPARENCY_DISABLED
		surface.albedo_color.a = 0.8 if active else 1.0
	game.update_shield_visuals()
	game.apply_jump_upgrades()


func enter(game) -> void:
	end_fling()
	exit_time = 0.0
	statue = CharacterBody3D.new()
	statue.name = "SpiritStatue"
	statue.collision_layer = 0
	statue.collision_mask = 1
	game.geometry.add_child(statue)
	statue.global_position = feet(game)
	statue.rotation.y = game.head.global_rotation.y
	var height: float = game.body_depth
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = minf(0.15 * game.player_size, height * 0.5)
	capsule.height = height
	collider.shape = capsule
	collider.position.y = height * 0.5
	statue.add_child(collider)
	# A faceted stone effigy scaled to the player's calibrated height.
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#9799a3")
	stone.roughness = 1.0
	var head := SphereMesh.new()
	head.radius = height * 0.135
	head.height = height * 0.3
	head.radial_segments = 8
	head.rings = 4
	var torso := CylinderMesh.new()
	torso.top_radius = height * 0.21
	torso.bottom_radius = height * 0.14
	torso.height = height * 0.4
	torso.radial_segments = 8
	piece(head, Vector3.UP * 0.85 * height, stone)
	piece(torso, Vector3.UP * 0.53 * height, stone)
	for side in [-1.0, 1.0]:
		var limb := BoxMesh.new()
		limb.size = Vector3(0.135, 0.4, 0.16) * height
		piece(limb, Vector3(side * 0.085, 0.2, 0.0) * height, stone)
		piece(limb, Vector3(side * 0.21, 0.51, 0.0) * height, stone)
	game.fire_status.set_active(false)
	sync_form(game)


func piece(mesh: Mesh, at: Vector3, stone: Material) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = stone
	part.position = at
	statue.add_child(part)


func remove_statue(game) -> void:
	statue.hide()
	statue.queue_free()
	statue = null
	sync_form(game)


static func fling_vector(offset: Vector3, look: Vector3) -> Vector3:
	if offset.y >= 0.0:
		return offset * FLING_SPEED_PER_METER
	var flat := offset.slide(Vector3.UP)
	if flat.is_zero_approx():
		flat = look.slide(Vector3.UP)
	if flat.is_zero_approx():
		flat = Vector3.FORWARD
	return flat.normalized() * offset.length() * FLING_SPEED_PER_METER


func recall(game, expired: bool) -> void:
	var destination := statue.global_position
	var offset := destination - feet(game)
	exit_range = offset.length() / game.player_size * 0.1 / 40.0
	exit_time = 0.5
	launch = fling_vector(offset, -game.head.global_basis.z)
	launch_window = 0.0 if expired or launch.is_zero_approx() else 1.0
	if expired:
		exhausted = 10.0
	remove_statue(game)
	if game.grindrails:
		game.grindrails.detach()
	for i in 2:
		game.clear_tria(i)
	game.rig.global_position += destination - feet(game)
	game.port.reset_motion()
	game.previous_strafe_velocity = Vector2.INF


func pickup_bonus(game) -> float:
	if active:
		return feet(game).distance_to(statue.global_position) / game.player_size * 0.15 / 80.0
	if flinging:
		return exit_range * FLING_RANGE_MULTIPLIER
	return exit_range if exit_time > 0.0 else 0.0


func end_fling() -> void:
	flinging = false
	extra_gravity = 0.0
	drop_button = 0


func recharge(delta: float) -> void:
	var slow := minf(delta, exhausted)
	exhausted = maxf(0.0, exhausted - delta)
	charge = minf(1.0, charge + slow * 0.025 + (delta - slow) * 0.05)


static func drain_rate(distance: float, belt: bool, hourglass: bool) -> float:
	var interval := 75.0 if hourglass else (50.0 if belt else 40.0)
	return pow(2.0, distance / interval) / (20.0 + (10.0 if belt else 0.0))


func advance(game, delta: float, ability: bool, alt: bool, tail: bool, alt_held: bool, tail_held: bool) -> bool:
	var belt: bool = game.booster_upgrades.has(&"ninja_belt")
	var hourglass: bool = game.port.hourglass_equipped
	relocation = maxf(0.0, relocation - delta)
	shield_grace = maxf(0.0, shield_grace - delta)
	exit_time = maxf(0.0, exit_time - delta)
	launch_window = maxf(0.0, launch_window - delta)
	if active:
		if not hourglass:
			statue.velocity.y -= 9.8 * game.burnout_gravity() * game.player_size * delta
			if statue.move_and_collide(statue.velocity * delta):
				statue.velocity = Vector3.ZERO
		if game.geometry.is_below_void(statue.global_position):
			game.end_run(&"player_death")
			return false
		charge = maxf(0.0, charge - delta * drain_rate(feet(game).distance_to(statue.global_position) / game.player_size, belt, hourglass))
		if charge <= 0.000001 or ability:
			recall(game, charge <= 0.000001)
			return ability
		elif alt and belt and relocation <= 0.0:
			statue.global_position = feet(game)
			statue.velocity = Vector3.ZERO
			statue.reset_physics_interpolation()
			relocation = 15.0 if hourglass else 30.0
			return true
		return false

	recharge(delta)
	if flinging and game.port.has_ground_contact():
		end_fling()
	if ability and launch_window > 0.0:
		launch_window = 0.0
		exit_time = 0.0
		flinging = true
		game.port.hand_release_time = 0.10
		game.rig.velocity = launch
		game.previous_strafe_velocity = Vector2.INF
		return true
	elif ability and exhausted <= 0.0 and (game.port.has_ground_contact() or game.booster_upgrades.has(&"shark_tail")):
		enter(game)
		return true
	elif flinging and game.booster_upgrades.has(&"enhancing_thew"):
		if tail or alt:
			drop_button = 2 if tail else 1
			if tail:
				game.rig.velocity = Vector3.DOWN * 10.0 * game.player_size
			else:
				game.rig.velocity.y = minf(game.rig.velocity.y, -10.0 * game.player_size)
			game.port.hand_release_time = 0.10
			game.port.pad_quick_drop = true
		if (drop_button == 2 and tail_held) or (drop_button == 1 and alt_held):
			extra_gravity += delta
		return tail or alt
	return false
