extends SceneTree

const VBM := preload("res://mart/voidbound/enemy.gd")
const Packs := preload("res://modpacks/registry.gd")
const Rails := preload("res://grindrails.gd")
const Effect := preload("res://mart/voidbound/player_effect.gd")
const Blue := preload("res://mart_enemy.gd")
const Pickup := preload("res://mart/voidbound/pickup_effect.gd")

class PickupTestLevel extends "res://generated_level.gd":
	func _ready() -> void:
		add_child(highlight)

	func _process(_delta: float) -> void:
		pass

	func check_beacon_unlock() -> void:
		pass

func test_gem(level: PickupTestLevel, tile: Node3D, point: Vector3, trih := false) -> Node3D:
	var gem := Node3D.new()
	tile.add_child(gem)
	gem.position = point
	gem.set_meta(&"rest_position", gem.position)
	level.register_hunger_item(gem)
	if trih:
		level.trihs[gem] = true
	else:
		level.pickups.append(gem)
	var cell := level.pickup_cell(gem.global_position)
	if not level.pickup_cells.has(cell):
		level.pickup_cells[cell] = []
	level.pickup_cells[cell].append(gem)
	return gem

func test_pickups() -> void:
	assert(Pickup.advance(Vector3.ZERO, 2.0, Vector3(6,0,0), 0.5).is_equal_approx(Vector3(5,0,0)))
	assert(Pickup.advance(Vector3.ZERO, 2.0, Vector3(2.75,0,0), 0.2).is_equal_approx(Vector3(2.125,0,0)))
	assert(Pickup.advance(Vector3.ZERO, 2.0, Vector3(2.4,0,0), 0.04).is_equal_approx(Vector3(2.2,0,0)))
	assert(Pickup.advance(Vector3.ZERO, 2.0, Vector3(8.1,0,0), 1.0).is_equal_approx(Vector3(8.1,0,0)))
	assert(is_equal_approx(Pickup.music_gain(0.0,8.0), 0.2))
	assert(is_equal_approx(Pickup.music_gain(4.0,8.0), 0.6))
	assert(is_equal_approx(Pickup.music_gain(8.0,8.0), 1.0))
	var level := PickupTestLevel.new()
	root.add_child(level)
	var tile := Node3D.new()
	level.add_child(tile)
	level.required_gihs = 10
	var normal := test_gem(level, tile, Vector3(2.4,0,0))
	var trih := test_gem(level, tile, Vector3(2.4,0,0), true)
	var tally := {"silent": false, "gold": 0, "bonus": 0.0}
	level.gihs_changed.connect(func(_count): tally.silent = level.hunger_silent_collection)
	level.golden_gihs_collected.connect(func(amount): tally.gold += amount)
	level.fanny_pack_tile_completed.connect(func(amount): tally.bonus += amount)
	assert(level.advance_hunger_pickups(Vector3.ZERO, 2.0, 0.1) == 2)
	assert(level.total == 1 and not normal.visible and tally.silent)
	assert(not level.trihs.has(trih) and trih.is_queued_for_deletion())
	level.reset_hunger_for_golden_phase()
	assert(normal.position.is_equal_approx(Vector3(2.4,0,0)))
	normal.show()
	level.golden_phase = true
	level.golden_required = 2
	level.fanny_pack_tiles[tile] = Vector2i(2, 1) # Other Gih was picked up normally.
	assert(level.advance_hunger_pickups(Vector3.ZERO, 2.0, 0.1) == 1)
	assert(level.golden_gihs_picked_up == 1 and tally.gold == 0)
	assert(not level.fanny_pack_tiles.has(tile) and is_equal_approx(tally.bonus, 2.0))
	var passage := test_gem(level, tile, Vector3(2.4,0,0))
	passage.set_meta(&"passage_gold", true)
	assert(level.advance_hunger_pickups(Vector3.ZERO, 2.0, 0.1) == 1)
	assert(tally.gold == 0 and level.golden_gihs_picked_up == 1)
	level.free()


func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	test_pickups()
	assert(not Packs.allows(&"hunger", {}))
	assert(Packs.allows(&"hunger", {"community": true}))
	assert(Packs.PACKS.keys()[1] == "community")
	var player := Effect.new()
	assert(not player.grace_available(false, false))
	assert(not player.grace_available(true, true))
	assert(player.grace_available(true, false))
	assert(player.slingshot(Vector3(3, -4, 12)).is_equal_approx(Vector3(6, -8, 24)))
	assert(player.immune() and not player.grace_available(true, false))
	player.advance(0.99)
	assert(player.immune())
	player.advance(0.02)
	assert(not player.immune() and not player.grace_available(true, false))
	player.reset()
	assert(player.grace_available(true, false))
	assert(player.slingshot(Vector3.ZERO).is_zero_approx())
	var blue := Blue.new()
	blue.size = 4.0
	blue.bigger_stacks = 2
	assert(is_equal_approx(blue.hunger_size(), 8.0))
	blue.water_kind = 1
	assert(is_equal_approx(blue.hunger_size(), 3.0))
	blue.sprite.free()
	blue.bubble.free()
	blue.free()
	var mart := VBM.new()
	mart.size = 3.0
	root.add_child(mart)
	assert(is_zero_approx(mart.gravity_radius()))
	mart.advance(1.25, Vector3.ZERO)
	assert(is_equal_approx(mart.gravity_radius(), 6.0))
	mart.advance(1.25, Vector3.ZERO)
	assert(is_equal_approx(mart.gravity_radius(), 12.0))
	assert(mart.contains_gravity(Vector3.ZERO))
	assert(mart.contains_gravity(Vector3(11.99, 0, 0)))
	assert(not mart.contains_gravity(Vector3(12, 0, 0)))
	assert(is_equal_approx(mart.acceleration_at(Vector3(6, 0, 0)).x, -3.0))
	assert(mart.acceleration_at(Vector3(12, 0, 0)).is_zero_approx())
	assert(mart.touches(Vector3(2.99, 0, 0)))
	assert(not mart.touches(Vector3(3.01, 0, 0)))
	mart.grow(0.1)
	mart.grow(2.0)
	assert(is_equal_approx(mart.size, 5.1))
	mart.advance(1.0, Vector3(20, 0, 0))
	assert(is_equal_approx(mart.position.x, 2.0))
	mart.bigger = true
	mart.advance(1.0, Vector3(20, 0, 0))
	assert(is_equal_approx(mart.position.x, 5.0))
	mart.grow(10000.0)
	assert(is_equal_approx(mart.size, 10005.1))
	mart.free()
	var rails := Rails.new()
	var rail := Rails.Rail.new()
	rail.curve = Curve3D.new()
	rail.curve.add_point(Vector3.ZERO)
	rail.curve.add_point(Vector3(10, 0, 0))
	assert(rails.overlaps_sphere(rail, Vector3(5, 1, 0), 1.0))
	assert(not rails.overlaps_sphere(rail, Vector3(5, 2, 0), 1.0))
	rails.free()
	print("Hunger: modpack, transformation, gravity falloff, contact, uncapped growth, speed, Grace Wings, slingshot, silent pickups, stepped pull, Fanny Pack, music fade and rail overlap passed")
	quit()
