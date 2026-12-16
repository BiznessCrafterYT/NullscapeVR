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
	game.level_number = 10
	var blueprint := func(o): return o.id == &"dimensional_beams"
	game.temporary_enemy_counts[&"scrapmaw"] = 1
	assert(not game.greater_pool().any(blueprint))
	game.apply_greater(&"dimensional_beams")
	assert(not game.greater_owned.has(&"dimensional_beams"))
	var shop = preload("res://intermission_shop.gd").new()
	root.add_child(shop)
	var offers: Array = game.greater_pool(false, true).filter(blueprint)
	var stage_data := {"kind": &"greater", "pool": offers, "enemy_counts": game.enemy_counts, "skip_enemy_requirements": true}
	assert(shop.eligible_choices(stage_data).is_empty())
	shop.selections[&"enemy"] = &"scrapmaw"
	assert(shop.eligible_choices(stage_data).size() == 1)
	shop.free()
	game.temporary_enemy_counts.clear()
	game.enemy_counts.scrapmaw = 1
	game.level_number = 9
	assert(not game.greater_pool().any(blueprint))
	game.level_number = 10
	assert(game.greater_pool().any(blueprint))
	game.apply_greater(&"dimensional_beams")
	assert(game.greater_owned.has(&"dimensional_beams") and not game.greater_pool().any(blueprint))
	game.greater_owned.clear()
	game.enemy_counts.scrapmaw = 0
	var cross := func(o): return o.id == &"cross_beams"
	assert(not game.normal_pool().any(cross))
	var supersonic := func(o): return o.id == &"supersonic_lasers"
	assert(not game.normal_pool().any(supersonic))
	var coolant := func(o): return o.id == &"efficient_coolant"
	assert(not game.normal_pool().any(coolant))
	game.level_number = 24
	assert(not game.available_enemies(true,true,true).any(func(o): return o.id == &"scrapmaw"))
	assert(not game.encounter_can_spawn(&"scrapmaw", true))
	game.level_number = 25
	assert(game.available_enemies().any(func(o): return o.id == &"scrapmaw"))
	game.record_enemy_selection(&"scrapmaw")
	game.record_enemy_selection(&"scrapmaw")
	assert(game.enemy_counts.scrapmaw == 1)
	assert(game.normal_pool().any(coolant))
	assert(game.normal_pool().any(supersonic))
	assert(game.normal_pool().any(cross))
	game.add_permanent_curse(&"cross_beams")
	assert(game.normal_stacks.has(&"cross_beams") and not game.normal_pool().any(cross))
	game.remove_permanent_curse(&"cross_beams")
	assert(game.normal_pool().any(cross))
	game.add_permanent_curse(&"supersonic_lasers")
	assert(game.normal_stacks.has(&"supersonic_lasers") and not game.normal_pool().any(supersonic))
	game.remove_permanent_curse(&"supersonic_lasers")
	assert(game.normal_pool().any(supersonic))
	game.add_permanent_curse(&"efficient_coolant")
	assert(game.normal_stacks.has(&"efficient_coolant") and not game.normal_pool().any(coolant))
	game.remove_permanent_curse(&"efficient_coolant")
	assert(game.normal_pool().any(coolant))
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
		assert(m.beams.fire_started and m.beams.global_position.y == p.y)
		assert(m.advance(1.18,p,look,points,PARTS,false).is_empty())
		assert(m.advance(0.02,p,look,points,PARTS,false).keys() == [3])
		assert(m.advance(0.08,p,look,points,PARTS,false).is_empty())
		m.advance(0.02,p,look,points,PARTS,false)
		assert(not m.beams.visible and is_instance_valid(m.aimed) == Rules.extreme)
		if Rules.extreme:
			assert(m.aimed.multimesh.visible_instance_count == 1)
			assert((-m.aimed.global_basis.z).is_equal_approx(look))
			assert(m.advance(0.98,p,look,points,PARTS,false).is_empty())
			assert(m.advance(0.02,p,look,points,PARTS,false).has(0))
		m.advance(0.51,p,look,points,PARTS,false)
		assert(not m.active() and not m.beams.visible and not m.hull.visible)
		m.dimensional_beams = true
		m.begin(p)
		points.fill(p)
		m.advance(5.51,p,look,points,PARTS,false)
		assert(m.followup.visible and m.followup.multimesh.visible_instance_count == 50)
		assert(m.followup.global_basis.x.is_equal_approx(Vector3.UP))
		assert(is_zero_approx(m.followup.global_basis.z.y))
		var center := p
		m.advance(1.0,p,look,points,PARTS,false)
		assert(m.beams.visible and m.followup.visible)
		assert(m.beams.material_override.albedo_color != m.followup.material_override.albedo_color)
		m.advance(1.3,p,look,points,PARTS,false)
		assert(m.active() and not m.beams.visible)
		p += Vector3(50,4,75)
		points.fill(p)
		points[3].y = center.y
		assert(m.advance(0.68,p,look,points,PARTS,false).is_empty())
		assert(m.followup.global_position.is_equal_approx(Vector3(p.x,center.y,p.z)))
		var hits = m.advance(0.02,p,look,points,PARTS,false)
		assert(hits.has(0) and not hits.has(3))
		m.advance(0.1,p,look,points,PARTS,false)
		assert(not m.followup.visible and m.active() == Rules.extreme)
		if Rules.extreme:
			assert(m.aimed.visible and m.aimed.multimesh.visible_instance_count == 1)
			assert(m.advance(1.0,p,look,points,PARTS,false).has(0))
			m.advance(0.2,p,look,points,PARTS,false)
			assert(not m.active())
		m.efficient_coolant = true
		for combined in [false, true]:
			m.dimensional_beams = combined
			m.begin(p)
			points.fill(p)
			var count := 4 if combined else 2
			for i in count:
				var fire_at := 6.5 + 2.0 * i
				m.advance(fire_at - 0.05 - m.elapsed,p,look,points,PARTS,false)
				var row = m.beams if i % 2 == 0 else m.followup
				assert(row.visible and m.hull.visible == (i == 0))
				assert(row.global_basis.x.is_equal_approx(Vector3.UP) == (combined and i % 2 == 1))
				points[3] = p + row.global_basis.x * 4.0
				assert(m.advance(0.04,p,look,points,PARTS,false).is_empty())
				assert(m.advance(0.02,p,look,points,PARTS,false).has(3))
				points.fill(p)
				m.advance(0.1,p,look,points,PARTS,false)
				assert(not row.visible)
				if Rules.extreme:
					assert(m.aimed.visible)
					assert(m.advance(1.0,p,look,points,PARTS,false).has(0))
					m.advance(0.1,p,look,points,PARTS,false)
			assert(not m.active())
		m.supersonic_lasers = true
		m.begin(p)
		points.fill(p)
		for i in 4:
			var fire_at := 6.5 + 2.0 * i
			m.advance(fire_at - 0.5 - m.elapsed,p,look,points,PARTS,false)
			var row = m.beams if i % 2 == 0 else m.followup
			assert(is_equal_approx(row.drift.length(), 1.0))
			assert(is_equal_approx(absf(row.drift.y), float(i % 2)))
			assert(row.global_position.is_equal_approx(p + row.drift * 2.5))
			points[3] = p + row.drift * 7.0
			points[4] = p + row.drift * 4.0
			assert(m.advance(0.49,p,look,points,PARTS,false).is_empty())
			assert(m.advance(0.02,p,look,points,PARTS,false).keys() == [3])
			m.advance(0.05,p,look,points,PARTS,false)
			assert(row.global_position.is_equal_approx(p + row.drift * 3.0))
			points.fill(p)
			m.advance(0.05,p,look,points,PARTS,false)
			if Rules.extreme:
				points[3] = p + m.aimed.drift
				assert(m.advance(1.0,p,look,points,PARTS,false).keys() == [3])
				assert(m.aimed.global_position.is_equal_approx(points[3]))
				points.fill(p)
				m.advance(0.1,p,look,points,PARTS,false)
		assert(not m.active())
		m.cross_beams = true
		for combined in [false, true]:
			m.dimensional_beams = combined
			m.supersonic_lasers = combined
			m.begin(p)
			points.fill(p)
			for i in (4 if combined else 2):
				var vertical: bool = combined and i % 2 == 1
				var fire_at := 6.5 + 2.0 * i
				m.advance(fire_at - 0.05 - m.elapsed,p,look,points,PARTS,false)
				var row = m.beams if i % 2 == 0 else m.followup
				var partner = row.partner
				if vertical:
					assert(not partner.visible)
				else:
					assert(partner.visible and partner.multimesh.visible_instance_count == 50)
					assert(is_zero_approx(row.global_basis.z.dot(partner.global_basis.z)))
					assert(is_equal_approx(partner.drift.length(), float(combined)))
					var lane: Vector3 = partner.global_basis.x * 4 + partner.drift * 3
					points[3] = p + lane
					points[4] = points[3] + row.global_basis.x * 4 + row.drift * 3
					assert(m.advance(0.04,p,look,points,PARTS,false).is_empty())
					var grid_hits = m.advance(0.02,p,look,points,PARTS,false)
					assert(grid_hits.size() == 2 and grid_hits.has(3) and grid_hits.has(4))
					assert(m.advance(0.02,p,look,points,PARTS,false).is_empty())
				points.fill(p)
				m.advance(fire_at + 0.11 - m.elapsed,p,look,points,PARTS,false)
				assert(not partner.visible)
				if Rules.extreme:
					var second = m.aimed.partner
					assert((is_instance_valid(second) and second.visible) == vertical)
					if vertical:
						assert(second.multimesh.visible_instance_count == 1)
						assert(is_zero_approx(m.aimed.global_basis.z.dot(second.global_basis.z)))
						points[3] = p + second.drift + second.global_basis.z * 10
						m.advance(0.98,p,look,points,PARTS,false)
						assert(m.advance(0.02,p,look,points,PARTS,false).has(3))
						points.fill(p)
					m.advance(fire_at + 1.3 - m.elapsed,p,look,points,PARTS,false)
			assert(not m.active())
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
