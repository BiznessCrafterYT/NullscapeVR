extends SceneTree
const Presentation := preload("res://celestial/presentation.gd")
const Display := preload("res://celestial/dialogue_display.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	var p := Presentation.new()
	root.add_child(p)
	p.setup(camera)
	p.set_process(false)
	assert(is_equal_approx(p.sprite.texture.get_height()*p.sprite.pixel_size,10.0))
	assert(p.aura.circles[0].mesh.size == Vector2(6,6))
	assert(is_equal_approx(Display.SPAWN_INTERVAL,p.AURA.SPAWN_INTERVAL/3.0))
	var d = p.display
	d.show_line("I HOLD NO ANSWERS FOR YOU, I DO NOT POSSESS AN ESCAPE.")
	d.set_alpha(1.0)
	d.advance(Display.SPAWN_INTERVAL)
	assert(d.cursor==1)
	assert(d.peak_opacities[0]>=0.2 and d.peak_opacities[0]<=0.5)
	assert(is_zero_approx(d.opacity_at(0)))
	d.advance(0.25)
	assert(d.cursor==16)
	assert(is_equal_approx(d.envelope(0.25),1.0))
	assert(is_equal_approx(d.opacity_at(0),d.peak_opacities[0]))
	for i in range(16):
		assert(d.peak_opacities[i]>=0.2 and d.peak_opacities[i]<=0.5)
		var inside := false
		for line in d.lines:
			if line.grow(0.00001).encloses(d.bounds[i]):
				inside = true
		assert(inside)
	d.advance(0.25)
	assert(is_zero_approx(d.opacity_at(0)))
	assert(d.cursor==0)
	d.show_line("NEXT")
	assert(d.cursor==0 and d.lines.size()==1)
	for i in Display.POOL_SIZE:
		assert(is_zero_approx(d.opacity_at(i)))
	print("10m Celestial, 6m aura, 60 rectangles/s, 0.25s fades, 20–50% opacity, and line bounds passed")
	p.queue_free()
	camera.queue_free()
	await process_frame
	quit()
