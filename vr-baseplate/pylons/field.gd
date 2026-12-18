extends Node3D

const MODEL := preload("res://pylons/Pylon.glb")
const SOUND := preload("res://pylons/activate.ogg")
const PINK := Color("#FF5298")
const DURATION := 13.5
const BEAM_AT := DURATION + 1.5
const COUNT := 4
# The GLB has asymmetric stairs. This yaw gives equal X and Z spans.
const MODEL_YAW := 1.19727734
const MODEL_WIDTH := 3.540586
const MODEL_CENTER := Vector3(-0.085218, 0.011795, -0.026260)
const WIDTH := 25.0
const SCALE_FACTOR := WIDTH / MODEL_WIDTH
const HALF_HEIGHT := 4.902968 * SCALE_FACTOR * 0.5
const HALF_BOX := Vector3(WIDTH * 0.5, HALF_HEIGHT, WIDTH * 0.5) + Vector3.ONE * 2.5

var sites := PackedVector3Array()
var timers := PackedFloat64Array([0,0,0,0])
var occupied := PackedByteArray([0,0,0,0])
var outlines: Array[MeshInstance3D] = []
var beams: Array[MeshInstance3D] = []
var voices: Array[AudioStreamPlayer3D] = []
var complete := false
var ceiling := 0.0

# Sample inside the convex boundary of the route. Keep the entire model
# above all nearby surfaces and prefer open gaps between branches.
static func choose_sites(bounds: Array[AABB]) -> PackedVector3Array:
	var corners := PackedVector2Array()
	for box in bounds:
		for i in [0, 1, 4, 5]:
			var corner := box.get_endpoint(i)
			corners.append(Vector2(corner.x, corner.z))
	var hull := Geometry2D.convex_hull(corners)
	var rect := Rect2(hull[0], Vector2.ZERO)
	for point in hull:
		rect = rect.expand(point)
	var candidates := PackedVector3Array()
	var margins := PackedFloat32Array()
	var gaps := PackedFloat32Array()
	for x in 19:
		for z in 19:
			var p := rect.position + rect.size * Vector2(x+1,z+1) / 20.0
			if not Geometry2D.is_point_in_polygon(p, hull):
				continue
			var margin := INF
			for edge in range(1,hull.size()):
				var a := hull[edge-1]
				var b := hull[edge]
				var normal := (b-a).orthogonal().normalized().abs()
				var distance := p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
				margin = minf(margin, distance - WIDTH * 0.5 * (normal.x + normal.y))
			var nearest := INF
			var top := -INF
			var local_top := -INF
			for box in bounds:
				var dx := maxf(0.0,maxf(box.position.x-p.x,p.x-box.end.x))
				var dz := maxf(0.0,maxf(box.position.z-p.y,p.y-box.end.z))
				var d := dx*dx + dz*dz
				if d < nearest:
					nearest = d
					top = box.end.y
				if d < 43.0*43.0:
					local_top = maxf(local_top,box.end.y)
			var y := maxf(top, local_top) + 26.0 + HALF_HEIGHT
			if y + HALF_HEIGHT <= top + 75.0:
				margins.append(margin)
				candidates.append(Vector3(p.x,y,p.y))
				gaps.append(sqrt(nearest))
	var result := PackedVector3Array()
	for i in COUNT:
		var best := -INF
		var choice := -1
		for j in candidates.size():
			var point := candidates[j]
			var flat := Vector2(point.x,point.z)
			var spread := flat.length()
			var clearance := INF
			for used in result:
				var delta := (point-used).abs()
				clearance = minf(clearance,maxf(delta.x,delta.z))
				spread = minf(spread, flat.distance_to(Vector2(used.x,used.z)))
			if spread < 5.0:
				continue
			# Prefer disjoint activation boxes and keep the footprint inside the
			# hull. On undersized debug maps maximize the available separation.
			var priority := rect.size.length() + 50.0
			var score := spread + minf(gaps[j],43.0) + minf(margins[j],0.0)
			if clearance >= 2.0 * HALF_BOX.x:
				score += 8.0 * priority
			elif clearance >= WIDTH:
				score += 4.0 * priority
			else:
				score += clearance * 3.0
			if margins[j] >= 0.0:
				score += 2.0 * priority
			if gaps[j] >= 43.0:
				score += priority
			if score > best:
				best = score
				choice = j
		if choice < 0:
			return PackedVector3Array()
		result.append(candidates[choice])
	return result

func generate(chunks: Node3D) -> void:
	var bounds: Array[AABB] = []
	for tile in chunks.get_children():
		if tile.has_meta(&"collapsed"):
			continue
		for part in tile.get_children():
			if part is StaticBody3D and part.get_child_count() >= 2:
				var mesh := part.get_child(1) as MeshInstance3D
				if mesh:
					var box := mesh.global_transform * mesh.get_aabb()
					bounds.append(box)
					ceiling = maxf(ceiling,box.end.y)
	if not bounds.is_empty():
		spawn(choose_sites(bounds),ceiling+100.0)

func spawn(points: PackedVector3Array, sky: float) -> void:
	if points.size() != COUNT or not sites.is_empty():
		return
	sites = points
	ceiling = sky
	var shape: ConcavePolygonShape3D
	for point in sites:
		var solid := StaticBody3D.new()
		add_child(solid)
		solid.global_position = point
		var model := MODEL.instantiate() as Node3D
		solid.add_child(model)
		model.basis = Basis(Vector3.UP, MODEL_YAW).scaled(Vector3.ONE * SCALE_FACTOR)
		model.position = -MODEL_CENTER * SCALE_FACTOR
		# Bake the complete visual transform once, keeping physics at unit scale.
		if shape == null:
			shape = ConcavePolygonShape3D.new()
			var triangles := PackedVector3Array()
			for part in model.find_children("*","MeshInstance3D"):
				var mesh := part as MeshInstance3D
				var relative := solid.global_transform.affine_inverse() * mesh.global_transform
				triangles.append_array(relative * mesh.mesh.get_faces())
			shape.backface_collision = true
			shape.set_faces(triangles)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		solid.add_child(collision)
		var crystal := model.get_node("Crystal") as MeshInstance3D
		var outline := MeshInstance3D.new()
		outline.mesh = crystal.mesh
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.cull_mode = BaseMaterial3D.CULL_FRONT
		ink.albedo_color = Color.BLACK
		outline.material_override = ink
		outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bounds := crystal.get_aabb()
		outline.scale = Vector3.ONE + Vector3.ONE * 0.045 / bounds.size
		outline.position = bounds.get_center() * (Vector3.ONE - outline.scale)
		outline.hide()
		crystal.add_child(outline)
		outlines.append(outline)
		var voice := AudioStreamPlayer3D.new()
		voice.stream = SOUND
		voice.unit_size = 4.0
		voice.max_distance = 65.0
		solid.add_child(voice)
		voices.append(voice)
		var beam := MeshInstance3D.new()
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.20
		shaft.bottom_radius = 0.20
		shaft.radial_segments = 12
		shaft.height = maxf(1.0,ceiling-point.y)
		beam.mesh = shaft
		beam.position.y = shaft.height*0.5
		var light := StandardMaterial3D.new()
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.albedo_color = PINK
		beam.material_override = light
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.hide()
		solid.add_child(beam)
		beams.append(beam)

static func tint(t: float) -> Color:
	if t < 10.0:
		return Color.BLACK.lerp(Color.RED,t/10.0)
	return Color.RED.lerp(PINK,clampf((t-10.0)/3.5,0.0,1.0))

func display(i: int, previous: float) -> void:
	var t := timers[i]
	if t <= 0.0 or previous >= BEAM_AT:
		return
	var voice := voices[i]
	if previous <= 0.0:
		outlines[i].show()
		voice.play(t if t > 0.1 else 0.0)
	var pause := occupied[i] == 0 and t < DURATION
	if voice.stream_paused != pause:
		voice.stream_paused = pause
	if previous < DURATION:
		outlines[i].material_override.albedo_color = tint(t)
	beams[i].visible = t >= BEAM_AT

func advance(delta: float, players: PackedVector3Array) -> bool:
	if sites.size() != COUNT:
		return false
	var done := 0
	for i in COUNT:
		var before := timers[i]
		if before < DURATION:
			occupied[i] = 0
			for player in players:
				var offset := (player-sites[i]).abs()
				if offset.x <= HALF_BOX.x and offset.y <= HALF_BOX.y and offset.z <= HALF_BOX.z:
					occupied[i] = 1
					break
		if occupied[i] != 0 or before >= DURATION:
			timers[i] = minf(BEAM_AT,before+delta)
			for cutoff in [DURATION, BEAM_AT]:
				if absf(timers[i]-cutoff) < 0.000001:
					timers[i] = cutoff
		if timers[i] >= DURATION:
			done += 1
		display(i,before)
	if done == COUNT and not complete:
		complete = true
		return true
	return false

func timing() -> Dictionary:
	return {"times":timers,"inside":occupied}

func snapshot() -> Dictionary:
	var data := timing()
	data.sites = sites
	data.sky = ceiling
	data.complete = complete
	return data

func sync_timers(data: Dictionary) -> void:
	if sites.size() != COUNT or data.times.size() != COUNT or data.inside.size() != COUNT:
		return
	for i in COUNT:
		var before := timers[i]
		if data.times[i] < before:
			continue
		occupied[i] = data.inside[i]
		timers[i] = data.times[i]
		display(i,before)

func restore(data: Dictionary) -> void:
	spawn(data.sites,data.sky)
	sync_timers(data)
	complete = complete or data.complete
