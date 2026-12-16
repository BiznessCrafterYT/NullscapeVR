extends Node3D

const Rules := preload("res://modpacks/registry.gd")
const MODEL := preload("res://scrapmaw/Scrapmaw.glb")
const SPAWN := preload("res://scrapmaw/Scrapmaw_Spawn.ogg")
const PORTAL := preload("res://scrapmaw/Scrapmaw_Portal.ogg")
const DRILLS := preload("res://scrapmaw/Scrapmaw_Drills.ogg")
const CHARGE := preload("res://scrapmaw/ScrapmawLazerCharging.ogg")
const FIRE := preload("res://scrapmaw/ScrapmawLazerFire.ogg")
const DEPART := preload("res://scrapmaw/Scrapmaw_PortalLeave.ogg")
const LEAVE := preload("res://scrapmaw/Scrapmaw_Leave.ogg")
const FIRST_LEVEL := 25
const LENGTH := 80.0
const DISTANCE := 100.0
const DASH := 0.5
const NOTICE := 3.0
const COUNT := 50
const GAP := 8.0
const RADIUS := 0.75
const REACH := 600.0
const FLASH := 0.1
const WINDUP := 3.0
const EXTRA := 1.0
const DRIFT_SPEED := 1.0
const VOLLEY_GAP := 2.0
# Linear emissive RGB from the GLB Eyes material.
const ORANGE := Color(0.9473015666, 0.0382043086, 0.0)

var cooldown := interval()
var elapsed := -1.0
var hull := Node3D.new()
var bounds: AABB
var marker := MeshInstance3D.new()
class Row extends MultiMeshInstance3D:
	var partner: Row
	var drift := Vector3.ZERO
	var fire_started := false
	var previous := {}
	var struck := {}

var dimensional_beams := false
var beams := Row.new()
var followup: Row
var aimed: Row
var cross_beams := false
var supersonic_lasers := false
var efficient_coolant := false
var volleys := 1
var alternate := false
var material := StandardMaterial3D.new()
var landing := Vector3.ZERO
var heading := Vector3.FORWARD
var drills: AudioStreamPlayer3D


static func interval() -> float:
	return randf_range(30.0, 40.0) if Rules.casual else randf_range(20.0, 30.0)

func _ready() -> void:
	add_child(hull)
	var model := MODEL.instantiate() as Node3D
	hull.add_child(model)
	var mesh := model.get_node("Scrapmaw") as MeshInstance3D
	var raw := mesh.transform * mesh.get_aabb()
	var factor := LENGTH / raw.size.z
	model.scale = Vector3.ONE * factor
	model.position = -raw.get_center() * factor
	bounds = AABB(-raw.size * factor * 0.5, raw.size * factor)
	hull.hide()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = ORANGE.linear_to_srgb()
	var box := BoxMesh.new()
	box.size = bounds.size
	marker.mesh = box
	marker.material_override = material
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	marker.hide()
	setup_row(beams, material)

func setup_row(row: Row, surface: StandardMaterial3D) -> void:
	var bar := CylinderMesh.new()
	bar.top_radius = RADIUS
	bar.bottom_radius = RADIUS
	bar.height = 2.0 * REACH
	bar.radial_segments = 12
	bar.rings = 0
	row.material_override = surface
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = bar
	batch.instance_count = COUNT
	row.multimesh = batch
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(row)
	row.hide()

func global_sound(clip: AudioStream, offset := 0.0) -> void:
	var voice := AudioStreamPlayer.new()
	voice.stream = clip
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play(offset)

func local_sound(clip: AudioStream, anchor: Node3D) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.unit_size = 80.0
	voice.max_distance = 500.0
	voice.stream = clip
	anchor.add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()
	return voice

func begin(player: Vector3) -> void:
	elapsed = 0.0
	# Freeze the pattern at the horn so expiring temporary curses cannot cancel a visible warning.
	alternate = dimensional_beams
	volleys = (2 if alternate else 1) * (2 if efficient_coolant else 1)
	if volleys > 1 and not followup:
		followup = Row.new()
		setup_row(followup, material.duplicate())
	if Rules.extreme and not aimed:
		aimed = Row.new()
		setup_row(aimed, material.duplicate())
	cooldown = interval()
	var side := Vector3.FORWARD.rotated(Vector3.UP, randi_range(0, 3) * PI / 2.0)
	landing = player + side * DISTANCE
	heading = side.cross(Vector3.UP)
	marker.global_transform = Transform3D(Basis.looking_at(heading), landing)
	marker.show()
	global_sound(SPAWN)

func warn(row: Row, player: Vector3, look: Vector3, extra: bool, crossed: bool) -> void:
	var axis := look.normalized() if extra else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	if axis.is_zero_approx():
		axis = Vector3.FORWARD
	var count := 1 if extra else COUNT
	prepare_row(row, player, axis, count)
	if crossed:
		if not row.partner:
			row.partner = Row.new()
			setup_row(row.partner, row.material_override)
			# Both directions of one flash can only hit each body part once.
			row.partner.struck = row.struck
		var across := axis.cross(Vector3.UP).normalized()
		if across.is_zero_approx():
			across = Vector3.RIGHT
		prepare_row(row.partner, player, across, count)
	global_sound(CHARGE, WINDUP - EXTRA if extra else 0.0)

func prepare_row(row: Row, player: Vector3, axis: Vector3, count: int) -> void:
	var up := Vector3.RIGHT if absf(axis.y) > 0.99 else Vector3.UP
	row.global_transform = Transform3D(Basis.looking_at(axis, up), player)
	if row == followup and alternate:
		# Roll the lane offsets onto world Y, keeping the cylinders horizontal.
		row.global_basis = row.global_basis * Basis(Vector3.BACK, PI * 0.5)
	row.drift = Vector3.ZERO
	if supersonic_lasers:
		var sideways := axis.cross(Vector3.UP).normalized()
		if sideways.is_zero_approx():
			sideways = Vector3.RIGHT
		var direction := Vector3.UP if row == followup and alternate else sideways
		row.drift = direction * (DRIFT_SPEED if randf() < 0.5 else -DRIFT_SPEED)
	row.multimesh.visible_instance_count = count
	for i in count:
		var offset := (i - (count - 1) * 0.5) * GAP
		row.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.RIGHT * offset))
	row.show()
	row.previous.clear()
	row.struck.clear()
	row.fire_started = false

# The even row leaves a safe gap at the original center. Only test the nearest
# lanes spanned by a moving probe, using the same local frame as the mesh.
func crosses(row: Row, a: Vector3, b: Vector3) -> bool:
	var count := row.multimesh.visible_instance_count
	var middle := (count - 1) * 0.5
	var first := maxi(0, ceili((minf(a.x,b.x) - RADIUS) / GAP + middle))
	var last := mini(count - 1, floori((maxf(a.x,b.x) + RADIUS) / GAP + middle))
	for i in range(first, last + 1):
		var center := Vector3.RIGHT * ((i - middle) * GAP)
		var near := Geometry3D.get_closest_point_to_segment(center, Vector3(a.x,a.y,0), Vector3(b.x,b.y,0))
		if near.distance_squared_to(center) <= RADIUS * RADIUS and minf(a.z,b.z) <= REACH and maxf(a.z,b.z) >= -REACH:
			return true
	return false

func active() -> bool:
	return elapsed >= 0.0

func advance(delta: float, player: Vector3, look: Vector3, probes: PackedVector3Array,
		parts: PackedInt32Array, blocked: bool) -> Dictionary:
	var hits := {}
	cooldown -= delta
	if not active():
		if cooldown <= 0.0 and not blocked:
			begin(player)
		return hits
	var old := elapsed
	elapsed += delta
	var arrival := NOTICE + DASH
	var departure := arrival + WINDUP + FLASH
	if old < NOTICE and elapsed >= NOTICE:
		hull.global_transform = marker.global_transform
		hull.show()
		global_sound(PORTAL)
	if elapsed < NOTICE:
		return hits
	if elapsed < arrival:
		hull.global_position = landing - heading * DISTANCE * ((arrival - elapsed) / DASH)
		return hits
	if old < arrival:
		hull.global_position = landing
		marker.hide()
		drills = local_sound(DRILLS, hull)
	if elapsed < departure:
		for i in probes.size():
			if bounds.has_point(hull.to_local(probes[i])):
				hits[i] = Vector3.ZERO
	if old < departure and elapsed >= departure:
		if is_instance_valid(drills):
			drills.queue_free()
		global_sound(DEPART)
		local_sound(LEAVE, marker)
	if elapsed >= departure:
		hull.global_position = landing + heading * DISTANCE * minf(1.0, (elapsed - departure) / DASH)
		if elapsed >= departure + DASH:
			hull.hide()
	# A three-second warning overlaps the previous volley. Two reusable
	# rows suffice because each row is free again before its fourth second.
	for i in volleys:
		var warning := arrival + i * VOLLEY_GAP
		var fire_at := warning + WINDUP
		var end := fire_at + FLASH
		var row := beams if i % 2 == 0 else followup
		var vertical := row == followup and alternate
		if old < warning and elapsed >= warning:
			warn(row, player, look, false, cross_beams and not vertical)
		if elapsed >= warning and old < end:
			advance_beams(row, maxf(old, warning), minf(elapsed, end), elapsed,
				fire_at, player, probes, parts, hits)
		if Rules.extreme:
			if old < end and elapsed >= end:
				warn(aimed, player, look, true, cross_beams and vertical)
			if elapsed >= end and old < end + EXTRA + FLASH:
				advance_beams(aimed, maxf(old, end), minf(elapsed, end + EXTRA + FLASH), elapsed,
					end + EXTRA, player, probes, parts, hits)
	var finish := maxf(departure + DASH, departure + (volleys - 1) * VOLLEY_GAP + (EXTRA + FLASH if Rules.extreme else 0.0))
	if elapsed >= finish:
		elapsed = -1.0
	return hits

func advance_beams(row: Row, old: float, now: float, frame_end: float, fire_at: float, player: Vector3,
		probes: PackedVector3Array, parts: PackedInt32Array, hits: Dictionary) -> void:
	var offset := FIRE.get_length() - 3.80 + now - fire_at
	if not row.fire_started and offset >= 0.0:
		row.fire_started = true
		global_sound(FIRE, offset)
	advance_row(row, old, now, frame_end, fire_at, player, probes, parts, hits)
	if row.partner and row.partner.visible:
		advance_row(row.partner, old, now, frame_end, fire_at, player, probes, parts, hits)

func advance_row(row: Row, old: float, now: float, frame_end: float, fire_at: float, player: Vector3,
		probes: PackedVector3Array, parts: PackedInt32Array, hits: Dictionary) -> void:
	if row == followup and alternate:
		row.global_position = Vector3(player.x, row.global_position.y, player.z)
	else:
		row.global_position.y = player.y
	# Move the shared visual and collision frame only during the warning.
	var drift_step := row.drift * maxf(0.0, minf(now, fire_at) - old)
	row.global_position += drift_step
	var local_step := row.global_basis.transposed() * drift_step
	var surface := row.material_override as StandardMaterial3D
	if now >= fire_at:
		surface.albedo_color = ORANGE.linear_to_srgb().lightened(0.68)
	# Clip probe motion to the flash even if a long frame straddles either edge.
	var duration := maxf(frame_end - old, 0.000001)
	for i in probes.size():
		var point := row.to_local(probes[i])
		var key := i - 3 if i < 3 else parts[i]
		if now >= fire_at and old < fire_at + FLASH and not row.struck.has(parts[i]):
			# Express both samples in the final lane position when a frame spans ignition.
			var start: Vector3 = row.previous.get(key, point + local_step) - local_step
			var a := start.lerp(point, clampf((fire_at - old) / duration, 0.0, 1.0))
			var b := start.lerp(point, clampf((now - old) / duration, 0.0, 1.0))
			if crosses(row, a, b):
				hits[i] = Vector3.ZERO
				row.struck[parts[i]] = true
		row.previous[key] = point
	if now >= fire_at + FLASH:
		row.hide()
		surface.albedo_color = ORANGE.linear_to_srgb()
