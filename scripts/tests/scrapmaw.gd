extends SceneTree

const Maw := preload("res://scrapmaw/encounter.gd")
const Rules := preload("res://modpacks/registry.gd")
const Game := preload("res://baseplate.gd")
const Mist := preload("res://hand_loss_fx.gd")
var PARTS := PackedInt32Array([-1,-1,-1,0,1])

func _initialize():
	call_deferred("run")

func run():
	var game = Game.new()
	game.level_number = 24
	assert(not game.available_enemies(true,true,true).any(func(o): return o.id == &"scrapmaw"))
	assert(not game.encounter_can_spawn(&"scrapmaw", true))
	game.level_number = 25
	assert(game.available_enemies().any(func(o): return o.id == &"scrapmaw"))
	game.record_enemy_selection(&"scrapmaw")
	game.record_enemy_selection(&"scrapmaw")
	assert(game.enemy_counts.scrapmaw == 1)
	assert(not game.available_enemies(true).any(func(o): return o.id == &"scrapmaw"))
	var stage := Node3D.new()
	root.add_child(stage)
	game.geometry = stage
	game.spawn_enemy(&"scrapmaw", Vector3.ZERO)
	game.spawn_enemy(&"scrapmaw", Vector3.ZERO)
	assert(stage.get_child_count() == 1)
	var sigil = game.SIGIL.new()
	stage.add_child(sigil)
	game.sigils.append(sigil)
	assert(not game.scrapmaw_blocked())
	sigil.phase = game.SIGIL.Phase.CHARGING
	assert(game.scrapmaw_blocked())
	sigil.phase = game.SIGIL.Phase.IDLE
	game.void_icbm = game.VOID_ICBM.new()
	stage.add_child(game.void_icbm)
	game.void_icbm.phase = game.ICBM.Phase.LOCK
	assert(game.scrapmaw_blocked())
	game.void_icbm.phase = game.ICBM.Phase.WAIT
	assert(not game.scrapmaw_blocked())
	var telegraph = game.scrapmaw
	assert(is_equal_approx(telegraph.bounds.size.z,80))
	for mode in ["standard","casual","extreme"]:
		Rules.casual = mode == "casual"
		Rules.extreme = mode == "extreme"
		var m = Maw.new()
		stage.add_child(m)
		var low := 30.0 if Rules.casual else 20.0
		assert(m.cooldown >= low and m.cooldown <= low + 10.0)
		var p := Vector3(5,2,8)
		var look := Vector3.RIGHT
		var points := PackedVector3Array([p,p,p,p,p])
		m.advance(41,p,look,points,PARTS,true)
		assert(not m.active())
		m.advance(0.01,p,look,points,PARTS,false)
		assert(m.marker.visible and is_equal_approx(m.landing.distance_to(p),100.0))
		points[0] = m.landing - m.heading * 50.0
		assert(m.advance(3.25,p,look,points,PARTS,false).is_empty())
		assert(m.hull.global_position.is_equal_approx(points[0]))
		points[0] = m.landing
		assert(m.advance(0.25,p,look,points,PARTS,false).has(0))
		assert(m.beams.multimesh.visible_instance_count == 50)
		p.y += 25.0
		points.fill(p)
		points[3] = p + m.beams.global_basis.x * 4
		assert(m.advance(1.81,p,look,points,PARTS,false).is_empty())
		assert(m.fire_started and m.beams.global_position.y == p.y)
		assert(m.advance(1.18,p,look,points,PARTS,false).is_empty())
		assert(m.advance(0.02,p,look,points,PARTS,false).keys() == [3])
		assert(m.advance(0.08,p,look,points,PARTS,false).is_empty())
		m.advance(0.02,p,look,points,PARTS,false)
		assert(m.beams.visible == Rules.extreme)
		if Rules.extreme:
			assert(m.beams.multimesh.visible_instance_count == 1)
			assert((-m.beams.global_basis.z).is_equal_approx(look))
			assert(m.advance(0.98,p,look,points,PARTS,false).is_empty())
			assert(m.advance(0.02,p,look,points,PARTS,false).has(0))
		m.advance(0.51,p,look,points,PARTS,false)
		assert(not m.active() and not m.beams.visible and not m.hull.visible)
		m.queue_free()
	var spot := Vector3(3,2,1)
	Mist.red_mist(stage, spot)
	var mist = stage.get_child(-1)
	assert(mist.global_position == spot)
	await create_timer(2.15).timeout
	assert(not is_instance_valid(mist))
	stage.queue_free()
	# Game is off-tree here, so its HUD children have not been parented yet.
	for orphan in [game.temporary_curse_bar, game.gih_wrist, game.update_prompt, game.fire_status.burning_audio, game.fire_status]:
		orphan.free()
	game.free()
	await create_timer(0.3).timeout
	print("Scrapmaw checks passed")
	quit()
