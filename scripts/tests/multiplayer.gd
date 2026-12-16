extends SceneTree

const Rules := preload("res://online/authority.gd")
const Game := preload("res://baseplate.tscn")
const PORT := 43726
var games := []

class TestAltar extends "res://chance_altar.gd":
	func consume() -> void:
		used = true

func _initialize() -> void:
	run.call_deferred()

func exercise_rules() -> void:
	var r := Rules.new()
	r.host = "a"
	for id in ["a","b","c","d"]:
		r.join(id)
		for i in 10:
			r.sample(id,72.,72.,0.002,0.002,0.5)
	var a := r.assign("one","a",true,{pos=Vector3.ZERO})
	assert(a.owner=="a")
	for i in 14:
		r.sample("a",45.,72.,0.01,0.011,0.5)
	assert(not r.members.a.ready and a.owner=="a")
	var b := r.assign("one","a",true,a.state)
	assert(b.owner!="a" and b.target=="a" and b.personal)
	assert(not r.accept("one","a",a.epoch,1,a.state))
	assert(r.accept("one",b.owner,b.epoch,1,a.state))
	assert(not r.accept("one",b.owner,b.epoch,1,a.state))
	for id in r.members:
		for i in 20:
			r.sample(id,48.,90.,0.012,0.009,0.5)
	var owners := {}
	for i in 8:
		owners[r.assign(str(i),"a",false,a.state).owner]=true
	assert(owners.size()==4)
	assert(r.propose("a",3,"Chance"))
	assert(not r.propose("b",3,"Chance"))
	r.cast("b",1,true)
	r.cast("b",1,true)
	assert(r.tick(0.,true)==-1)
	r.members.erase("c")
	assert(r.tick(0.,true)==3 and r.tick(0.,true)==-1)
	assert(not r.propose("d",3,"Chance"))
	assert(r.propose("d",4,"Chance"))
	r.cast("d",2,false)
	assert(r.counts()==Vector2i(0,1))
	assert(r.tick(12.,true)==-1 and not r.propose("d",4,"Chance"))
	r.tick(3.,true)
	r.members.erase("b")
	assert(r.propose("d",4,"Chance") and r.tick(0.,true)==4)
	r.host_altars=true
	assert(r.propose("d",5,"Chance") and r.tick(0.,true)==-1)
	r.cast("a",r.serial,true)
	assert(r.tick(0.,true)==5)
	assert(r.propose("a",6,"Chance") and r.tick(0.,false)==-1)
	print("Authority tests passed")

func run() -> void:
	exercise_rules()
	for i in 3:
		var g = Game.instantiate()
		root.add_child(g)
		games.append(g)
		assert(g.online.wire.start_lan("" if i==0 else "127.0.0.1",PORT))
	await create_timer(1.).timeout
	var h = games[0]
	var c = games[1]
	assert(h.online.rules.members.size()==3)
	assert(c.online.rules.members.size()==3 and c.online.guest())
	assert(h.online.poses.size()==3)
	c.intermission_shop.select(0)
	c.online.wire.send("1",{op="select",round=0,index=0})
	await create_timer(0.2).timeout
	assert(h.run_start_pending and c.run_start_pending)
	h.begin_new_run({})
	await create_timer(0.7).timeout
	assert(not c.run_start_pending)
	assert(c.intermission_shop.read_only)
	assert(c.intermission_shop.podium_labels[0].text==h.intermission_shop.podium_labels[0].text)
	print("Three ENet peers, host permissions and shop passed")
	h.enemy_counts[&"mart"] = 1
	h.finish_intermission({&"enemy":&"baby"})
	await create_timer(3.).timeout
	assert(h.online.playing() and c.online.playing())
	assert(h.geometry.pickups.size()==c.geometry.pickups.size())
	assert(h.babies.size()>0 and h.babies.size()==c.babies.size())
	for i in h.geometry.pickups.size():
		assert(h.geometry.pickups[i].global_position.is_equal_approx(c.geometry.pickups[i].global_position))
	for g in games:
		var altar := TestAltar.new()
		g.geometry.add_child(altar)
		altar.global_position = h.head.global_position - Vector3.UP*0.6
		g.geometry.altars.append(altar)
		g.tactilesensitive_mode = 2
	h.wish_charges = 1
	h.online.propose("1",0,h.head.global_position)
	await create_timer(0.2).timeout
	assert(c.online.vote_label.visible and c.online.rules.counts()==Vector2i(1,0))
	c.online.ballot(true)
	c.online.ballot(true)
	await create_timer(0.3).timeout
	assert(h.altars_used_this_level==1 and not h.online.rules.vote)
	assert(c.geometry.altars[0].used)
	print("Three-player vote and duplicate ballot passed")
	var point: Vector3 = h.geometry.pickups[0].global_position
	var before: int = h.geometry.total
	for guest in games.slice(1):
		guest.head.global_position = point
		for hand in guest.hands:
			hand.global_position = point
	await create_timer(0.6).timeout
	assert(h.geometry.total>before and h.geometry.total==c.geometry.total)
	var once: int = h.geometry.total
	await create_timer(0.4).timeout
	assert(h.geometry.total==once)
	print("Synchronized level and simultaneous collection passed")
	# Exercise a real remote attack owner, then drop it mid-lock.
	assert(h.marts.size()==1 and c.marts.size()==1)
	h.update_marts(0.012,Vector3.ZERO)
	await create_timer(0.15).timeout
	assert(c.online.rules.assignments.has("mart/0"))
	var remote: String = c.online.wire.local
	h.online.rules.members[remote].ready = true
	h.online.rules.members[remote].fps = 90.
	h.online.rules.members[remote].capacity = 1.
	h.online.poses[remote].head.origin = h.babies[0].global_position
	h.babies[0].remaining = 0.001
	h.online.ttb.step(0,0.01,PackedVector3Array(),{})
	assert(h.online.rules.assignments["0"].owner==remote)
	await create_timer(0.12).timeout
	c.online.ttb.step(0,0.01,PackedVector3Array(),{})
	await create_timer(0.12).timeout
	assert(h.babies[0].phase==1)
	c.shields = 1
	h.online.poses[remote].head.origin = h.babies[0].global_position
	h.online.check_contacts("0",h.babies[0],&"baby")
	await create_timer(0.15).timeout
	assert(c.shields==0 and not c.online.dead)
	print("Host contact and remote shield consumption passed")
	var old: int = h.online.rules.assignments["0"].epoch
	c.online.set_process(false)
	c.online.wire.peer.disconnect_peer(1)
	await create_timer(0.4).timeout
	c.online.wire.leave()
	h.online.ttb.step(0,0.01,PackedVector3Array(),{})
	assert(h.online.rules.assignments["0"].epoch>old)
	assert(h.babies[0].phase==1)
	print("Remote Baby lock and owner failover passed")
	var backup = games[2]
	h.geometry.collapse_tile(h.geometry.net_tiles[0])
	h.online.checkpoint()
	await create_timer(0.5).timeout
	assert(backup.geometry.route_tiles.size()==h.geometry.route_tiles.size())
	var saved: int = backup.geometry.total
	h.online.set_process(false)
	h.online.wire.peer.disconnect_peer(h.online.wire.routes[backup.online.wire.local])
	await create_timer(0.15).timeout
	h.online.wire.leave()
	await create_timer(4.).timeout
	assert(backup.online.wire.is_host() and not backup.online.frozen and backup.in_level)
	assert(backup.geometry.total==saved and backup.level_number==1)
	print("Collapse and LAN host loss passed")
	for g in games:
		g.online.wire.leave()
		g.queue_free()
	await process_frame
	quit()
