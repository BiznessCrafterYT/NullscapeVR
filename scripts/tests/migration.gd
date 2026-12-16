extends SceneTree

class TestAltar extends "res://chance_altar.gd":
	func consume() -> void:
		used = true

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var during_vote := "--vote" in OS.get_cmdline_user_args()
	var games := []
	for i in 3:
		var g = preload("res://baseplate.tscn").instantiate()
		root.add_child(g)
		games.append(g)
		assert(g.online.wire.start_lan("" if i==0 else "127.0.0.1",43729 if during_vote else 43728))
	await create_timer(0.75).timeout
	var h = games[0]
	h.begin_new_run({})
	await create_timer(1.1).timeout
	var title = h.intermission_shop.podium_labels[0].text
	if during_vote:
		h.finish_intermission({&"enemy":&"baby"})
		await create_timer(3.).timeout
		for g in games:
			var altar := TestAltar.new()
			g.geometry.add_child(altar)
			altar.global_position = g.head.global_position-Vector3.UP*0.6
			g.geometry.altars.append(altar)
		h.wish_charges = 1
		h.online.propose("1",0,h.head.global_position)
		await create_timer(0.45).timeout
		assert(h.online.rules.vote and games[1].online.rules.vote)
	h.online.checkpoint()
	var winner = h.online.rules.successor()
	await create_timer(0.1).timeout
	print("expected ",winner)
	h.online.set_process(false)
	for id in h.online.wire.routes.values():
		h.online.wire.peer.disconnect_peer(id)
	await create_timer(.2).timeout
	h.online.wire.leave()
	await create_timer(5.).timeout
	for g in games.slice(1):
		print(g.online.wire.local," host=",g.online.wire.host_id," frozen=",g.online.frozen," members=",g.online.rules.members.keys()," status=",g.online.wire.status)
		assert(g.online.rules.members.size()==2 and not g.online.frozen)
		assert(g.online.wire.host_id==winner)
		if during_vote:
			assert(g.online.rules.vote and g.online.rules.counts()==Vector2i.ZERO)
			g.online.ballot(true)
		else:
			assert(g.intermission_shop.read_only==g.online.guest())
			assert(g.intermission_shop.podium_labels[0].text==title)
	await create_timer(0.7).timeout
	for g in games.slice(1):
		if during_vote:
			assert(g.geometry.altars[0].used and g.altars_used_this_level == 1)
	print("Vote migration passed" if during_vote else "Intermission migration passed")
	for g in games:
		g.online.wire.leave()
		g.queue_free()
	await process_frame
	quit()
