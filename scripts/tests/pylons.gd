extends SceneTree
const Field = preload("res://pylons/field.gd")
func _initialize():
	call_deferred("test")
func test():
	for size in [15,35,100,250]:
		var boxes: Array[AABB] = []
		for i in range(-size,size+1,5):
			boxes.append(AABB(Vector3(i,0,-2),Vector3(5,1,4)))
			boxes.append(AABB(Vector3(-2,0,i),Vector3(4,1,5)))
		var pts = Field.choose_sites(boxes)
		assert(pts.size()==4)
		for pt in pts:
			assert(pt.y-Field.HALF_HEIGHT>=26 and pt.y+Field.HALF_HEIGHT<=76)
			if size >= 100:
				for other in pts:
					if other != pt:
						assert(maxf(absf(pt.x-other.x),absf(pt.z-other.z)) >= 30)
				assert(minf(absf(pt.x),absf(pt.z)) >= 27.0)
	var field = Field.new()
	root.add_child(field)
	var pts = PackedVector3Array([Vector3(0,30,0),Vector3(40,30,0),Vector3(0,30,40),Vector3(40,30,40)])
	field.spawn(pts,120)
	assert(field.voices[0].stream.get_length()>70)
	var solid = field.get_child(0)
	var bounds := AABB()
	for v in solid.get_child(1).shape.get_faces():
		bounds = bounds.expand(v)
	assert(bounds.get_center().length() < 0.001)
	assert(bounds.size.distance_to(Vector3(25,34.61975,25)) < 0.001)
	assert(solid.get_child(0).scale.is_equal_approx(Vector3.ONE * Field.SCALE_FACTOR))
	for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
		for sign_dir in [-1,1]:
			var edge = axis * sign_dir * (bounds.size * 0.5 + Vector3.ONE * 2.5)
			field.advance(1,[pts[0]+edge*1.001])
			assert(field.timers[0]==0)
			field.advance(0,[pts[0]+edge*0.999])
			assert(field.occupied[0]==1)
	field.advance(10,[pts[0],pts[0]])
	await physics_frame
	await physics_frame
	assert(field.timers[0]==10 and field.outlines[0].material_override.albedo_color==Color.RED)
	field.advance(1,[])
	assert(field.timers[0]==10 and field.voices[0].stream_paused)
	field.advance(2.5,[pts[0]])
	field.advance(1,[])
	assert(field.timers[0]==12.5 and field.voices[0].stream_paused)
	field.advance(0.99,[pts[0]])
	field.advance(1,[])
	assert(field.voices[0].stream_paused)
	field.advance(0.01,[pts[0]])
	field.advance(0,[])
	assert(not field.voices[0].stream_paused)
	assert(field.outlines[0].material_override.albedo_color.is_equal_approx(Field.PINK))
	field.advance(1.49,[])
	assert(not field.beams[0].visible)
	field.advance(0.02,[])
	assert(field.beams[0].visible)
	assert(field.advance(13.5,pts))
	assert(not field.advance(1,pts))
	var guest = Field.new()
	root.add_child(guest)
	guest.restore(field.snapshot())
	assert(guest.complete and guest.beams[0].visible and not guest.beams[1].visible)
	guest.advance(0.51,[])
	assert(guest.beams[1].visible)
	field.queue_free()
	guest.queue_free()
	await create_timer(0.35).timeout
	print("Pylon checks passed")
	quit()
