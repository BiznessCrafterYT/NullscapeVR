extends Node3D

const OUTLINE := preload("res://pickup_outline.gd")
const OUTLINE_SHADER := preload("res://pickup_outline.gdshader")
const GIH_HULL := preload("res://models/gih_outline_hull.obj")
const ENEMY_COLORS := {
	"Mart": "#0593FF", "Baby": "#FF0000", "ICBM": "#FF5100",
	"Flesh": "#AF0000", "Guardian": "#FF589B", "Voidbound Baby": "#DCB4FF",
	"Sigil": "#FF7800", "Voidbound Guardian": "#987CB0",
	"Star Mart": "#FFDB70", "Beacon Imp": "#FFDB70",
}
const UNTRACKABLE := ["Operator", "Kolóna", "Voidbreaker", "Scrapmaw"]
const PULSE_INTERVAL := 12.0

var pickup_marks := {}
var enemy_marks := {}
var altar_marks := {}
var refresh := 0.0
var pulse := PULSE_INTERVAL
var outline_material := make_outline(Color.WHITE, 100)
var trih_material := make_outline(Color.RED, 101)


func advance(delta: float, game) -> void:
	var level = game.geometry
	var upgrades: Dictionary = game.traversal_upgrades
	var origin: Vector3 = game.head.global_position
	pulse -= delta
	if pulse <= 0.0:
		pulse += PULSE_INTERVAL
		if upgrades.has(&"radar_altars"):
			ping_altars(level.altars)
		if upgrades.has(&"radar_instruments"):
			for cadence in game.cadences:
				for instrument in cadence.instruments:
					if is_instance_valid(instrument) and not instrument.is_queued_for_deletion():
						ping_instrument(instrument)
	for altar in altar_marks.keys():
		if not is_instance_valid(altar) or not altar.can_activate():
			if is_instance_valid(altar_marks[altar]):
				altar_marks[altar].queue_free()
			altar_marks.erase(altar)
	for target in enemy_marks:
		if is_instance_valid(target):
			enemy_marks[target].global_position = enemy_center(target, enemy_marks[target].get_meta(&"offset"))
	refresh -= delta
	if refresh > 0.0:
		return
	refresh = 0.1
	var needed := {}
	var nearby := {}
	level.query_pickup_cells(AABB(origin, Vector3.ZERO).grow(8.0), nearby)
	for gem: Node3D in nearby:
		if not gem.visible or level.trihs.has(gem) or gem.global_position.distance_squared_to(origin) > 64.0 or (not level.golden_phase and gem == level.closest_gih):
			continue
		needed[gem] = true
		if not pickup_marks.has(gem):
			var source: Mesh = level.golden_gih_mesh if level.golden_phase or gem.has_meta(&"passage_gold") else GIH_HULL
			var visual := gem.get_child(0) as MeshInstance3D
			pickup_marks[gem] = add_outline(visual, source, outline_material)
		elif level.golden_phase:
			pickup_marks[gem].mesh = OUTLINE.silhouette_mesh(level.golden_gih_mesh)
	if upgrades.has(&"radar_tripmines"):
		trih_material.set_shader_parameter("outline_color", Color.YELLOW if level.alternate_colors else Color.RED)
		for gem: Node3D in level.trihs:
			if not gem.visible:
				continue
			needed[gem] = true
			if not pickup_marks.has(gem):
				pickup_marks[gem] = add_outline(gem.get_child(0), level.trih_mesh, trih_material)
	prune(pickup_marks, needed)
	if upgrades.has(&"radar_enemies"):
		update_enemies(game)


func update_enemies(game) -> void:
	var needed := {}
	track_enemies(game.sigils, "Sigil", 0.0, needed)
	track_enemies(game.guardians.filter(func(enemy): return not enemy.camouflage and not enemy.voidbound), "Guardian", 0.0, needed)
	track_enemies(game.guardians.filter(func(enemy): return not enemy.camouflage and enemy.voidbound), "Voidbound Guardian", 0.0, needed)
	track_enemies(game.babies.filter(func(enemy): return not enemy.voidbound), "Baby", 0.0, needed)
	track_enemies(game.babies.filter(func(enemy): return enemy.voidbound), "Voidbound Baby", 0.0, needed)
	track_enemies(game.marts, "Mart", 0.0, needed)
	if is_instance_valid(game.star_mart):
		track_enemies([game.star_mart], "Star Mart", 0.0, needed)
	if is_instance_valid(game.geometry):
		for beacon in game.geometry.beacon_marts:
			track_enemies([beacon], beacon.radar_name, 0.0, needed)
	track_enemies(game.red_marts.map(func(enemy): return enemy.sprite), "Red Mart", 0.0, needed)
	track_enemies(game.flesh_enemies, "Flesh", 0.0, needed)
	track_enemies(game.telefraggers, "Telefragger", 0.0, needed)
	track_enemies(game.bells, "Bell", 0.0, needed)
	track_enemies(game.icbms.map(func(enemy): return enemy.missile), "ICBM", 0.0, needed)
	if is_instance_valid(game.void_icbm):
		track_enemies([game.void_icbm.missile], "Voidbound ICBM", 0.0, needed)
	track_enemies(game.springers, "Springer", 2.0, needed)
	track_enemies(game.cadences, "Cadence", 0.0, needed)
	if is_instance_valid(game.husk):
		track_enemies(game.husk.bodies, "Husk", 0.0, needed)
	prune(enemy_marks, needed)


func track_enemies(targets: Array, title: String, offset: float, needed: Dictionary) -> void:
	if title in UNTRACKABLE:
		return
	for target: Node3D in targets:
		if not is_instance_valid(target) or target.is_queued_for_deletion() or not target.is_visible_in_tree():
			continue
		needed[target] = true
		if enemy_marks.has(target):
			continue
		var color := Color(ENEMY_COLORS.get(title, "#36D44D"))
		var size := 2.0
		if title in ["Mart", "Springer"]:
			size = maxf(2.0, 2.0 * target.body_scale)
		var marker := make_frame(size, color, 4)
		add_child(marker)
		marker.set_meta(&"offset", offset * size * 0.5)
		marker.global_position = enemy_center(target, marker.get_meta(&"offset"))
		var label := Label3D.new()
		label.text = title
		label.font_size = 48
		label.pixel_size = size * 0.003
		label.modulate = color
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.render_priority = 104
		label.position.y = -size * 0.66
		marker.add_child(label)
		enemy_marks[target] = marker


func enemy_center(target: Node3D, offset: float) -> Vector3:
	return target.global_position + Vector3.UP * offset


func ping_altars(altars: Array) -> void:
	for altar in altars:
		if not altar.can_activate():
			continue
		var visual: MeshInstance3D = altar.chance_model if is_instance_valid(altar.chance_model) else altar.get_child(0).get_child(1)
		var effect := add_outline(visual, visual.mesh, outline_material, false)
		altar_marks[altar] = effect
		var material := visual.material_override as StandardMaterial3D
		var color := material.albedo_color if material else Color("#27d6c3")
		if is_instance_valid(altar.chance_model):
			var stone := visual.mesh.surface_get_material(0) as StandardMaterial3D
			color = stone.albedo_color if stone else Color.WHITE
		var beam := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.height = 55.0
		cylinder.top_radius = 0.10
		cylinder.bottom_radius = 0.18
		beam.mesh = cylinder
		beam.material_override = frame_material(Color(color, 0.72), false)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		effect.add_child(beam)
		beam.top_level = true
		var bounds: AABB = visual.global_transform * visual.get_aabb()
		beam.global_position = Vector3(bounds.get_center().x, bounds.end.y + cylinder.height * 0.5, bounds.get_center().z)
		var timer := effect.create_tween()
		timer.tween_interval(3.0)
		timer.tween_callback(expire_altar.bind(altar, effect))

func expire_altar(altar: Node3D, marker: Node3D) -> void:
	altar_marks.erase(altar)
	marker.queue_free()


func ping_instrument(instrument: Node3D) -> void:
	var circle := make_frame(1.5, Color.RED, 48)
	instrument.add_child(circle)
	var material := circle.material_override as StandardMaterial3D
	var fade := circle.create_tween()
	fade.tween_property(material, "albedo_color:a", 0.0, 6.0)
	fade.tween_callback(circle.queue_free)


func add_outline(target: Node3D, source: Mesh, material: ShaderMaterial, cache := true) -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	mark.mesh = OUTLINE.silhouette_mesh(source, cache)
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	target.add_child(mark)
	return mark


func make_outline(color: Color, priority: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = OUTLINE_SHADER
	material.render_priority = priority
	material.set_shader_parameter("outline_color", color)
	return material


func frame_material(color: Color, billboard: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = 103
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	if billboard:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	return material


func make_frame(size: float, color: Color, sides: int) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var angle_offset := PI * 0.25 if sides == 4 else 0.0
	var radius := size / sqrt(2.0) if sides == 4 else size * 0.5
	for i in sides:
		var a := Vector3(cos(TAU * i / sides + angle_offset), sin(TAU * i / sides + angle_offset), 0)
		var b := Vector3(cos(TAU * (i + 1) / sides + angle_offset), sin(TAU * (i + 1) / sides + angle_offset), 0)
		for vertex: Vector3 in [a, b, b * 0.96, a, b * 0.96, a * 0.96]:
			mesh.surface_add_vertex(vertex * radius)
	mesh.surface_end()
	marker.mesh = mesh
	marker.material_override = frame_material(color, true)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return marker


func prune(marks: Dictionary, needed: Dictionary) -> void:
	for target in marks.keys():
		if not needed.has(target):
			if is_instance_valid(marks[target]):
				marks[target].queue_free()
			marks.erase(target)
