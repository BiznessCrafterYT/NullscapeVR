extends Node3D

const FACING := preload("res://enemy_facing.gd")
const IDLE := preload("res://mart/beacon/idle.png")
const WAKEUP := preload("res://mart/beacon/wakeup.png")
const BASE_SPEED := 3.0
const MAX_SPEED := 6.0
const BIG_MAX_SPEED := 9.0
const FULL_SPEED_DISTANCE := 12.0
const FLEE_RANGE := 10.0
const PLAYER_BOOST_START_DISTANCE := 20.0
const PLAYER_BOOST_FULL_DISTANCE := 5.0
const EDGE_UPDATE_INTERVAL := 0.25

static var animations: SpriteFrames
var sprite := AnimatedSprite3D.new()
var radius := 1.5
var bigger := false
var radar_name := "Beacon Mart"
var previous_position := Vector3.ZERO
var edge_tile: Node3D
var edge_bounds: AABB
var rethink := 0.0
var returning := false
var settled := false
var return_offset := Vector3.ZERO


func _ready() -> void:
	if animations == null:
		animations = SpriteFrames.new()
		add_frames(&"wakeup", WAKEUP, 50, false)
		add_frames(&"idle", IDLE, 70, true)
	sprite.sprite_frames = animations
	sprite.pixel_size = radius * 2.0 / 120.0
	add_child(sprite)
	sprite.animation_finished.connect(sprite.play.bind(&"idle", 1.0, false))
	sprite.play(&"wakeup")
	var voice := AudioStreamPlayer3D.new()
	var loop := preload("res://mart/beacon/Beacon_imp_ambience.ogg").duplicate() as AudioStreamOggVorbis
	loop.loop = true
	voice.stream = loop
	voice.unit_size = 6.0
	voice.max_distance = 35.0
	voice.volume_db = -12.0
	add_child(voice)
	voice.play()


static func add_frames(name: StringName, sheet: Texture2D, count: int, loops: bool) -> void:
	animations.add_animation(name)
	animations.set_animation_speed(name, 20.0)
	animations.set_animation_loop(name, loops)
	for i in count:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2((i % 8) * 120, floori(i / 8.0) * 120, 120, 120)
		animations.add_frame(name, frame)


func advance(delta: float, target: Vector3, edges: Dictionary, home: Vector3) -> void:
	previous_position = global_position
	if settled:
		return
	if returning or edges.is_empty():
		returning = true
		var destination := home + return_offset + Vector3.UP * radius
		global_position = global_position.move_toward(destination, BASE_SPEED * delta)
		settled = global_position.is_equal_approx(destination)
		return

	rethink -= delta
	if rethink <= 0.0 or not is_instance_valid(edge_tile) or edge_tile.has_meta(&"collapsed"):
		rethink = EDGE_UPDATE_INTERVAL
		pick_edge(target, edges)

	var center := edge_bounds.get_center()
	center.y = edge_bounds.end.y + radius
	var flee := center - target
	flee.y = 0.0
	var away := flee.normalized() * 2.0
	var destination := center + away
	destination.x = clampf(destination.x, edge_bounds.position.x, edge_bounds.end.x)
	destination.z = clampf(destination.z, edge_bounds.position.z, edge_bounds.end.z)
	var edge_distance := INF
	for bounds: AABB in edges.values():
		var nearest := global_position.clamp(bounds.position, bounds.end)
		nearest.y = bounds.end.y + radius
		edge_distance = minf(edge_distance, global_position.distance_to(nearest))
	var speed := travel_speed(edge_distance, global_position.distance_to(target))
	global_position = global_position.move_toward(destination, speed * delta)


func travel_speed(edge_distance: float, player_distance: float) -> float:
	var edge_boost := clampf(edge_distance / FULL_SPEED_DISTANCE, 0.0, 1.0)
	var player_boost := clampf(inverse_lerp(PLAYER_BOOST_START_DISTANCE, PLAYER_BOOST_FULL_DISTANCE, player_distance), 0.0, 1.0)
	return lerpf(BASE_SPEED, BIG_MAX_SPEED if bigger else MAX_SPEED, maxf(edge_boost, player_boost))


func pick_edge(target: Vector3, edges: Dictionary) -> void:
	var best := INF
	var flee_weight := 1.4 * clampf(1.0 - global_position.distance_to(target) / FLEE_RANGE, 0.0, 1.0)
	for tile: Node3D in edges:
		var bounds: AABB = edges[tile]
		var point := bounds.get_center()
		point.y = bounds.end.y + radius
		var cost := global_position.distance_to(point) - flee_weight * target.distance_to(point)
		if cost < best:
			best = cost
			edge_tile = tile
			edge_bounds = bounds


func overlaps(point: Vector3) -> bool:
	return global_position.distance_squared_to(point) <= radius ** 2


func crossed(from: Vector3, to: Vector3, padding: float) -> bool:
	var start := from - previous_position
	var end := to - global_position
	var closest := Geometry3D.get_closest_point_to_segment(Vector3.ZERO, start, end)
	return closest.length_squared() <= (radius + padding) ** 2


static func misspelled_name() -> String:
	var options := ["WmwN", "eo@A", "RLfv", "TIlf"]
	var index := randi_range(0, options.size() - 1)
	var mart := "Mart"
	var replacement: String = options[index][randi_range(0, options[index].length() - 1)]
	if randf() < 0.5:
		return "Beacon " + mart.insert(index + 1, mart[index] if randf() < 0.5 else replacement)
	return "Beacon " + mart.substr(0, index) + replacement + mart.substr(index + 1)


func _process(_delta: float) -> void:
	FACING.update(sprite)
