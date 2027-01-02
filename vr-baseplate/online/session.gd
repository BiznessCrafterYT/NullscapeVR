extends Node

const SIZE_PROBES := preload("res://gorilla/size_probes.gd")
const Rules := preload("res://online/authority.gd")
const Check := preload("res://online/checkpoint.gd")
const GROUPS := ["bells","icbms","guardians","springers","telefraggers","red_marts","cadences"]
var rules := Rules.new()
var wire := preload("res://online/transport.gd").new()
var ttb := preload("res://online/ttb.gd").new()
var panel := preload("res://online/panel.gd").new()
var game
var poses := {}
var avatars := {}
var targets := {}
var last_snapshot := {}
var initial := {}
var round_id := 0
var world_seed := 0
var sequence := 0
var tick := 0.
var check_time := 0.
var sample_time := 0.
var frames := 0
var frozen := false
var resume_at := 0
var saved_position := Vector3.ZERO
var last_vote := -1
var hold := -1.
var vote_label := Label3D.new()
var dirty := false
var last_scene := ""
var last_frame := 0
var pose_seq := 0
var frame_seq := 0
var last_sync := 0
var dead := false
var promotion_attempted := false
var hit_sequence := 0
var last_hit := 0
var next_contact := {}
var contact_points := {}
var saved_motion := Vector3.ZERO
var reconnect_at := 0

func setup(parent) -> void:
	game = parent
	ttb.net = self
	wire.received.connect(receive)
	wire.changed.connect(changed)
	wire.departed.connect(departed)
	wire.lost.connect(suspend)
	add_child(wire)
	add_child(panel)
	panel.setup(self)
	vote_label.font_size = 34
	vote_label.pixel_size = 0.00085
	vote_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	vote_label.no_depth_test = true
	game.add_child(vote_label)
	vote_label.hide()

func active() -> bool:
	return wire.local != ""

func guest() -> bool:
	return active() and not wire.is_host()

func playing() -> bool:
	return game.in_level and not game.level_starting and not frozen

func changed() -> void:
	if not active():
		dead = false
		promotion_attempted = false
		if frozen:
			resume()
		for a in avatars.values():
			a.queue_free()
		avatars.clear()
		poses.clear()
		last_snapshot.clear()
		last_sync = 0
		last_frame = 0
		last_vote = -1
		rules = Rules.new()
		frozen = false
		vote_label.hide()
		return
	if rules.host != "" and rules.host != wire.host_id:
		var best := rules.successor()
		if wire.is_host() and wire.lobby and not promotion_attempted and best != "" and best != wire.local:
			var candidate = wire.lobby.get_member_by_product_user_id(best)
			if candidate:
				promotion_attempted = true
				candidate.promote_member_async()
		last_frame = 0
		var previous := rules.host
		departed(previous)
		suspend()
		if wire.is_host():
			resume_at = Time.get_ticks_msec()+2500
			sequence = last_sync
			hit_sequence = last_snapshot.get("hits",0)
			for key in rules.assignments:
				var a: Dictionary = rules.assignments[key]
				a.owner = wire.local
				a.epoch += 1
				a.seq = 0
	rules.host = wire.host_id
	rules.join(wire.local)
	for id in wire.routes:
		rules.join(id)
	dirty = true

func departed(id: String) -> void:
	rules.members.erase(id)
	poses.erase(id)
	if avatars.has(id):
		avatars[id].queue_free()
		avatars.erase(id)
	dirty = true

func suspend() -> void:
	if not active():
		return
	if not frozen and game.in_level and not game.level_starting:
		saved_position = game.rig.global_position
		saved_motion = game.rig.velocity
		game.geometry.hide()
		game.port.reset_motion()
	frozen = true
	reconnect_at = Time.get_ticks_msec()+1500
	if not wire.lobby and last_snapshot.get("next") == wire.local:
		reconnect_at -= 1000
	panel.notice("Intermission · Level %d\nSynchronizing host…" % game.level_number)

func resume() -> void:
	if frozen and game.in_level and not game.level_starting:
		game.geometry.show()
		if wire.is_host():
			game.geometry.remove_meta(&"replica")
			for id in rules.members:
				rules.members[id].erase("sample")
		game.rig.global_position = saved_position
		game.rig.velocity = saved_motion
	frozen = false
	if is_instance_valid(game.intermission_shop):
		game.intermission_shop.read_only = guest()
		if wire.is_host() and not game.intermission_shop.complete:
			game.intermission_shop.refresh()
	resume_at = 0

func begin() -> void:
	if not active():
		return
	if wire.is_host():
		round_id += 1
		world_seed = randi()
		initial = Check.read(game,Check.RUN)
	rules.vote = {}
	rules.cooldown = 0.
	rules.activated.clear()
	rules.assignments.clear()
	ttb.reset()
	targets.clear()
	dead = false
	last_hit = 0
	hit_sequence = 0
	next_contact.clear()
	contact_points.clear()
	hold = -1.
	for m in rules.members.values():
		m.alive = true
	seed(world_seed)

func ready_world() -> void:
	if not active():
		return
	var g = game.geometry
	g.net_gems.assign(g.pickups)
	g.net_tiles.assign(g.route_tiles)
	for i in g.net_tiles.size():
		g.net_tiles[i].set_meta(&"net_tile",i)
	g.gihs_changed.connect(mark_world)
	g.golden_gihs_collected.connect(mark_world)
	g.tile_removed.connect(mark_world)
	for i in game.babies.size():
		var b = game.babies[i]
		b.attack_rng = RandomNumberGenerator.new()
		b.attack_rng.seed = world_seed + i
	dirty = true
	if guest() and last_snapshot.get("round") == round_id:
		restore(last_snapshot)

func mark_world(_value = null) -> void:
	if wire.is_host():
		dirty = true

func waist(id: String) -> Vector3:
	if id == wire.local or not poses.has(id):
		return game.head.global_position-Vector3.UP*game.body_depth*0.5
	return poses[id].head.origin-Vector3.UP*poses[id].depth*0.5

func pose() -> Dictionary:
	pose_seq += 1
	return {seq=pose_seq,head=game.head.global_transform,left=game.hands[0].global_transform,right=game.hands[1].global_transform,depth=game.body_depth,size=game.player_size,floor=game.rig.is_on_floor(),arms=game.arms_up,raised=game.just_raised}

func accept_pose(id: String,p: Dictionary) -> bool:
	var value = p.get("size", 1.0)
	if not (value is float or value is int) or float(value) not in game.SIZE_STEPS:
		return false
	var size := float(value)
	for key in ["head","left","right"]:
		if not p.get(key) is Transform3D or not p[key].is_finite() or p[key].origin.length()>100000.:
			return false
		if p[key].origin.distance_to(p.head.origin)>4. * size:
			return false
	if not p.get("floor") is bool or not p.get("arms") is bool or not p.get("raised") is bool:
		return false
	if not p.get("seq") is int or not p.get("depth") is float or p.depth < 0.2 * size or p.depth>3. * size:
		return false
	if poses.has(id) and p.seq <= poses[id].seq:
		return false
	poses[id] = p
	return true

func draw_players(delta: float) -> void:
	for id in avatars.keys():
		if not rules.members.has(id):
			avatars[id].queue_free()
			avatars.erase(id)
	for id in poses:
		if id == wire.local or not rules.members.has(id):
			continue
		if not avatars.has(id):
			var model := Node3D.new()
			game.add_child(model)
			avatars[id] = model
			for size in [0.135,0.07,0.07]:
				var part := MeshInstance3D.new()
				part.mesh = SphereMesh.new()
				part.mesh.radius = size
				part.mesh.height = size*2
				part.material_override = StandardMaterial3D.new()
				part.material_override.albedo_color = Color.SKY_BLUE
				model.add_child(part)
			var label := Label3D.new()
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.pixel_size = 0.001
			model.add_child(label)
		var avatar = avatars[id]
		avatar.visible = rules.members[id].alive
		for i in 3:
			var pos: Vector3 = poses[id][["head","left","right"][i]].origin
			avatar.get_child(i).position = avatar.get_child(i).position.lerp(pos,1.-exp(-36.*delta))
			avatar.get_child(i).scale = Vector3.ONE * float(poses[id].get("size",1.0))
		avatar.get_child(3).text = "★ HOST" if id == rules.host else "Player "+id.right(4)
		avatar.get_child(3).scale = Vector3.ONE * float(poses[id].get("size",1.0))
		avatar.get_child(3).position = avatar.get_child(0).position+Vector3.UP*0.25*float(poses[id].get("size",1.0))

func checkpoint() -> void:
	if game.level_starting or frozen or not wire.routes:
		check_time = 0.
		dirty = false
		return
	sequence += 1
	var mode := "play" if game.in_level else ("start" if game.run_start_pending else "shop")
	var msg := {op="checkpoint",mode=mode,round=round_id,seq=sequence,run=Check.read(game,Check.RUN),members=rules.members,vote=rules.vote,serial=rules.serial,cooldown=rules.cooldown,activated=rules.activated,host_altars=rules.host_altars}
	if game.in_level:
		msg.hits = hit_sequence
		msg.world = Check.world(game.geometry)
		msg.initial = initial
		msg.world_seed = world_seed
		msg.actors = rules.assignments
		msg.marts = ttb.mart_nodes.keys()
		msg.hunger = game.hunger_snapshot(true)
	elif is_instance_valid(game.intermission_shop) and not game.intermission_shop.complete:
		msg.shop = Check.read(game.intermission_shop,Check.SHOP)
	if is_instance_valid(game.celestial):
		if not game.in_level or (game.celestial.cutscene and game.celestial.running):
			msg.celestial_elapsed = game.celestial.elapsed
		if not game.in_level and game.intermission_waiting_for_notices != null:
			msg.celestial_waiting = Check.clean(game.intermission_waiting_for_notices)
	if not wire.lobby:
		msg.addresses = wire.addresses
		msg.hashes = {}
		for id in wire.tickets:
			msg.hashes[id] = wire.tickets[id].sha256_text()
		msg.next = rules.successor()
	wire.broadcast(msg)
	dirty = false
	check_time = 0.

func restore(msg: Dictionary) -> void:
	if game.level_starting:
		return
	if msg.mode == "play" and (not game.in_level or round_id != msg.round):
		if game.in_level:
			game.in_level = false
		round_id = msg.round
		world_seed = msg.world_seed
		initial = msg.initial
		Check.apply_run(game,initial)
		game.run_start_pending = false
		if msg.has("celestial_elapsed"):
			game.restore_celestial_cutscene(float(msg.celestial_elapsed), false)
		elif is_instance_valid(game.celestial) and game.celestial.cutscene:
			game.celestial.begin_cutscene(game.celestial.lines,game.celestial.total_duration)
		game.enter_level()
		return
	rules.members = msg.members
	if rules.members.has(wire.local) and not rules.members[wire.local].alive:
		dead = true
	rules.vote = msg.vote
	rules.serial = msg.serial
	rules.cooldown = msg.cooldown
	rules.activated = msg.activated
	rules.host_altars = msg.host_altars
	if msg.mode != "play":
		dead = false
	var new_level: bool = game.level_number != msg.run.level_number
	Check.apply_run(game,msg.run)
	if msg.mode == "play":
		if msg.has("celestial_elapsed"):
			game.restore_celestial_cutscene(float(msg.celestial_elapsed), true)
		Check.apply_world(game.geometry,msg.world)
		game.sync_hunger(msg.get("hunger", {}))
		for key in ttb.mart_nodes.keys():
			if key not in msg.marts:
				ttb.remove_mart(key)
		for key in msg.actors:
			ttb.receive(wire.host_id,{key=key,lease=msg.actors[key]})
		game.refresh_wrists()
	else:
		var start: bool = msg.mode == "start"
		if game.in_level or game.run_start_pending != start or last_scene != msg.mode or new_level:
			game.run_start_pending = start
			game.return_to_intermission()
		if is_instance_valid(game.celestial) and msg.has("celestial_elapsed"):
			game.celestial.resync(float(msg.celestial_elapsed))
			if msg.has("celestial_waiting"):
				game.intermission_waiting_for_notices = msg.celestial_waiting
		if msg.has("shop") and is_instance_valid(game.intermission_shop):
			var shop = game.intermission_shop
			Check.write(shop,Check.SHOP,msg.shop)
			shop.refresh()
			shop.stage_label.text += "\nWaiting for host"
			if start:
				shop.refresh_modpacks(game.selected_modpacks)
	last_scene = msg.mode
	if frozen:
		resume()

func receive(id: String, m: Dictionary) -> void:
	if not m.get("op") is String:
		return
	if guest():
		if id != wire.host_id:
			return
		if m.op == "checkpoint" and m.get("seq") is int and m.seq > last_sync:
			last_sync = m.seq
			last_snapshot = m
			restore(m)
		elif m.op == "frame" and m.get("round") == round_id and m.get("seq",0)>last_frame:
			last_frame = m.seq
			for player in m.poses:
				if player != wire.local:
					accept_pose(player,m.poses[player])
			if playing():
				game.sync_hunger(m.get("hunger", {}))
			targets = m.groups
			if playing() and m.has("pylons") and is_instance_valid(game.geometry.pylons):
				game.geometry.pylons.sync_timers(m.pylons)
		elif m.op == "actor" and playing() and m.get("round") == round_id:
			ttb.receive(id,m)
		elif m.op == "merge" and playing() and m.get("round")==round_id and m.get("key") is String and m.key.begins_with("mart/"):
			ttb.remove_mart(m.key)
		elif m.op == "contact" and playing() and m.get("round") == round_id and m.get("seq",0) > last_hit and not dead:
			last_hit = m.seq
			var parts := PackedInt32Array([-1,-1,-1,0,1])
			if game.damage_is_lethal(m.hits,parts,m.cause):
				game.end_run(&"mart_death" if m.cause == &"mart" else &"")
		elif m.op == "respawn" and m.get("round") == round_id and playing():
			game.reset_level_spawn()
			dead = false
		return
	if frozen or not rules.members.has(id) or m.get("round") != round_id:
		return
	# No remote selection/purchase commands exist. All input is attributed to its transport peer.
	match m.op:
		"pose":
			if m.get("pose") is Dictionary and accept_pose(id,m.pose) and playing() and rules.members[id].alive:
				collect(id)
		"stats":
			if m.get("values") is PackedFloat32Array and m.values.size()==4:
				var v: PackedFloat32Array = m.values
				var now := Time.get_ticks_msec()
				var member: Dictionary = rules.members[id]
				var elapsed := (now-int(member.get("sample",now-500)))*0.001
				if elapsed < 0.35:
					return
				member.sample = now
				member.stability = lerpf(member.stability,clampf(0.55/elapsed,0.,1.),0.2)
				if m.get("ack") is int:
					member.sync = clampi(m.ack,0,sequence)
				rules.sample(id,v[0],v[1],v[2],v[3],minf(elapsed,1.))
		"actor":
			if playing():
				ttb.receive(id,m)
		"propose":
			if m.get("index") is int and poses.has(id):
				propose(id,m.index,poses[id].head.origin)
		"ballot":
			if m.get("vote") is int and m.get("yes") is bool:
				rules.cast(id,m.vote,m.yes)
				dirty = true
		"death":
			if playing() and poses.has(id):
				knockout(id)
				if rules.eligible().is_empty():
					game.end_run(&"")

func collect(id: String) -> void:
	var p: Dictionary = poses[id]
	var g = game.geometry
	var before: int = g.total+g.golden_gihs_picked_up
	var body := PackedVector3Array([p.head.origin,waist(id),p.head.origin-Vector3.UP*p.depth])
	g.collect_near(body,PackedVector3Array([p.left.origin,p.right.origin]),game.collection_radius,1./30.,game.gift_magnet_stacks*0.5/3.57,0.0,PackedFloat32Array(),0.0,0.0,0.0,float(p.get("size",1.0)))
	if g.beacon_open and g.beacon_contains(waist(id)):
		game.try_beacon(waist(id))
		return
	if before != g.total+g.golden_gihs_picked_up:
		dirty = true

func knockout(id: String) -> void:
	if not rules.members.has(id) or not rules.members[id].alive:
		return
	dirty = true
	if game.hope_lives > 0:
		game.hope_lives -= 1
		if id == wire.local:
			game.reset_level_spawn()
		else:
			wire.send(id,{op="respawn",round=round_id})
	else:
		rules.members[id].alive = false
		if id == wire.local:
			dead = true

func local_death() -> bool:
	if not playing() or not active():
		return false
	if guest():
		if not dead:
			wire.send(wire.host_id,{op="death",round=round_id})
			dead = true
		return true
	knockout(wire.local)
	return not rules.eligible().is_empty()

func propose(id: String,index: int,point: Vector3) -> void:
	if not playing() or index < 0 or index >= game.geometry.altars.size():
		return
	if guest():
		wire.send(wire.host_id,{op="propose",index=index,round=round_id})
		return
	var a = game.geometry.altars[index]
	if a.can_activate() and point.distance_to(a.global_position+Vector3.UP*0.6)<=2.5:
		if rules.propose(id,index,a.wrist_name()):
			dirty = true
			resolve_vote(0.)

func resolve_vote(delta: float) -> void:
	var available := false
	if rules.vote:
		var i: int = rules.vote.index
		available = i >= 0 and i < game.geometry.altars.size() and game.geometry.altars[i].can_activate()
	var was := not rules.vote.is_empty()
	var chosen := rules.tick(delta,available)
	if chosen >= 0:
		var altar = game.geometry.altars[chosen]
		game.commit_altar(altar)
		if not altar.used:
			rules.activated.erase(chosen)
			rules.cooldown = 3.
	if was and not rules.vote:
		dirty = true

func rumble(duration: float) -> void:
	if game.tactilesensitive_mode == 0 and not game.desktop_preview:
		game.hands[1].trigger_haptic_pulse(&"haptic",0.,0.2,duration,0.)

func ballot(yes: bool) -> void:
	if guest():
		wire.send(wire.host_id,{op="ballot",round=round_id,vote=rules.vote.id,yes=yes})
	else:
		rules.cast(wire.local,rules.vote.id,yes)
		dirty = true

func vote_ui(delta: float) -> void:
	vote_label.visible = playing() and rules.vote.size() > 0 and wire.local in rules.eligible()
	if not vote_label.visible:
		hold = -1.
		return
	var pressed: bool = game.hands[0].is_button_pressed(&"ax_button")
	if last_vote != rules.vote.id:
		last_vote = rules.vote.id
		rumble(0.5)
		hold = -2. if pressed else -1.
	var counts := rules.counts()
	vote_label.global_position = game.hands[1].global_position+Vector3.UP*0.23
	vote_label.text = "%s%s\nYes %d   No %d   %.1fs\nX · Yes    Hold X · No" % [rules.vote.title," · Host only" if rules.host_altars else "",counts.x,counts.y,rules.vote.remaining]
	if not pressed:
		if hold >= 0.:
			ballot(true)
		hold = -1.
	elif hold != -2.:
		hold = maxf(0.,hold)+delta
		if hold >= 1.5:
			ballot(false)
			rumble(0.12)
			hold = -2.

func _process(delta: float) -> void:
	if not active():
		return
	var now := Time.get_ticks_msec()
	if frozen:
		if not wire.lobby and not wire.peer and now >= reconnect_at:
			var next: String = last_snapshot.get("next","")
			if next and last_snapshot.addresses.has(next):
				reconnect_at = now+3000
				wire.recover_lan(next,last_snapshot.addresses[next],last_snapshot.hashes)
			else:
				wire.leave()
				game.reset_after_death()
			return
		if wire.is_host() and resume_at and now >= resume_at:
			wire.migrating = false
			for id in rules.members.keys():
				if id != wire.local and not wire.routes.has(id):
					departed(id)
			resume()
			dirty = true
		elif wire.lobby and not wire.peer and now >= reconnect_at:
			reconnect_at = now+2000
			wire.reconnect()
		return
	if is_instance_valid(game.intermission_shop):
		game.intermission_shop.read_only = guest()
	draw_players(delta)
	vote_ui(delta)
	if playing():
		if wire.is_host():
			resolve_vote(delta)
		ttb.render(delta)
		if guest():
			for group in GROUPS:
				var nodes = game.get(group)
				var points: Array = targets.get(group,[])
				for i in mini(nodes.size(),points.size()):
					if is_instance_valid(nodes[i]):
						nodes[i].global_position = nodes[i].global_position.lerp(points[i],1.-exp(-40.*delta))
	tick += delta
	frames += 1
	sample_time += delta
	if sample_time >= 0.5:
		var rate := Engine.physics_ticks_per_second
		var values := PackedFloat32Array([frames/sample_time,rate,Performance.get_monitor(Performance.TIME_PROCESS),Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)])
		if guest():
			wire.send(wire.host_id,{op="stats",values=values,round=round_id,ack=last_sync},false)
		else:
			rules.sample(wire.local,values[0],values[1],values[2],values[3],sample_time)
		sample_time = 0.
		frames = 0
	if tick >= 1./30.:
		tick = fmod(tick,1./30.)
		if guest():
			wire.send(wire.host_id,{op="pose",round=round_id,pose=pose()},false)
		else:
			poses[wire.local] = pose()
			var groups := {}
			if playing():
				for key in GROUPS:
					groups[key] = game.get(key).map(func(n): return n.global_position if is_instance_valid(n) else Vector3.ZERO)
			frame_seq += 1
			var frame := {op="frame",seq=frame_seq,poses=poses,round=round_id,groups=groups}
			if playing():
				frame.hunger = game.hunger_snapshot()
			if playing() and is_instance_valid(game.geometry.pylons):
				frame.pylons = game.geometry.pylons.timing()
			wire.broadcast(frame,false)
	if wire.is_host():
		check_time += delta
		if dirty or check_time >= 0.35:
			checkpoint()


# Validate replicated contact geometry centrally. The target applies the normal
# shield, Spirit, invulnerability and hand-loss rules exactly once per event.
func check_contacts(key: String, actor, cause: StringName) -> void:
	if not wire.is_host():
		return
	var a: Dictionary = rules.assignments.get(key,{})
	if not a:
		return
	var now := Time.get_ticks_msec()
	var start: Vector3 = contact_points.get(key,actor.global_position)
	contact_points[key] = actor.global_position
	for id in rules.eligible():
		if id == wire.local or not poses.has(id) or (a.personal and a.target!=id):
			continue
		var pair: String = key+":"+id
		if now < next_contact.get(pair,0):
			continue
		var p: Dictionary = poses[id]
		var size := float(p.get("size",1.0))
		var points := SIZE_PROBES.body(PackedVector3Array([p.head.origin,waist(id),p.head.origin-Vector3.UP*p.depth]),size,p.depth)
		var mapping := PackedInt32Array()
		mapping.resize(points.size())
		mapping.fill(0)
		for hand in 2:
			for sample in SIZE_PROBES.hand(p[["left","right"][hand]].origin,size):
				points.append(sample)
				mapping.append(3 + hand)
		var hits := {}
		if cause == &"baby":
			actor.touches(start,actor.global_position,points,hits)
		else:
			hits = game.sphere_probe_hits(points,actor.global_position,actor.radius())
		if not hits:
			continue
		var mapped := {}
		for probe in hits:
			mapped[mapping[probe]] = hits[probe]
		hits = mapped
		next_contact[pair] = now+120
		hit_sequence += 1
		wire.send(id,{op="contact",round=round_id,seq=hit_sequence,hits=hits,cause=cause})



