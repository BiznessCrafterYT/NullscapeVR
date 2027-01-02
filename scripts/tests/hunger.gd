extends SceneTree

const VBM := preload("res://mart/voidbound/enemy.gd")
const Packs := preload("res://modpacks/registry.gd")
const Rails := preload("res://grindrails.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	assert(not Packs.allows(&"hunger", {}))
	assert(Packs.allows(&"hunger", {"community": true}))
	assert(Packs.PACKS.keys()[1] == "community")
	var mart := VBM.new()
	mart.size = 3.0
	root.add_child(mart)
	assert(is_zero_approx(mart.gravity_radius()))
	mart.advance(1.25, Vector3.ZERO)
	assert(is_equal_approx(mart.gravity_radius(), 6.0))
	mart.advance(1.25, Vector3.ZERO)
	assert(is_equal_approx(mart.gravity_radius(), 12.0))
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
	mart.free()
	var rails := Rails.new()
	var rail := Rails.Rail.new()
	rail.curve = Curve3D.new()
	rail.curve.add_point(Vector3.ZERO)
	rail.curve.add_point(Vector3(10, 0, 0))
	assert(rails.overlaps_sphere(rail, Vector3(5, 1, 0), 1.0))
	assert(not rails.overlaps_sphere(rail, Vector3(5, 2, 0), 1.0))
	rails.free()
	print("Hunger: modpack, transformation, gravity falloff, contact, growth, speed and rail overlap passed")
	quit()
