extends SceneTree

# Record with --write-movie at 24 fps. Use the same hinge and paper
# sound as a click. Start at the last page of a restored book.
func _init():
	call_deferred("run")

func run():
	if "--integration" not in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":
		quit(1)
		return
	var g = preload("res://station.tscn").instantiate()
	root.add_child(g)
	var s = g.service
	s.stamps[1] = 3
	s.orchard.dates = [4,5,6,6,7,8]
	s.packing.dates = [9,10,11]
	s.packing.casks.dates = [12,13,14]
	s.packing.verses = 3
	s.packing.book.dates = [15,16,17]
	var guest := "--guest" in OS.get_cmdline_user_args()
	if guest: s.packing.chair.keys = [7,5,4]
	s.day = 21 if guest else 18
	g.refresh()
	g.desk.controls.hide()
	g.record_train = true
	if guest:
		g.lunch_view()
		for i in 101:
			if i==26: g.little_chair_view()
			var t := smoothstep(0.,26.,i)
			g.distance = lerpf(3.28,1.85,t)
			g.focus = g.flats.Lunch.VIEWS[2].lerp(g.flats.Lunch.SMALL,t)
			g.pitch = lerpf(.49,.205,t)
			g.yaw = lerpf(-.31,.09,smoothstep(0.,98.,i))
			g.update_view()
			await RenderingServer.frame_post_draw
		assert(g.visiting_child() and not g.flats.lunch.visitor.greeting.is_running())
	else:
		g.recipes_view()
		assert(g.flats.lunch.spread==2)
		for i in 149:
			if i in [37,78,119]: g.turn_recipe()
			var t := smoothstep(0.,35.,i)
			g.distance = lerpf(2.59,.62,t)
			g.focus = g.flats.Lunch.VIEWS[2].lerp(g.flats.Lunch.BOOK,t)
			g.pitch = lerpf(.57,1.21,t)
			g.yaw = lerpf(-.24,.09,smoothstep(0.,139.,i))
			g.update_view()
			await RenderingServer.frame_post_draw
		assert(g.flats.lunch.spread==2)
	g.record_train = false
	g.silence_train()
	g.porch_music.silence()
	g.ambience.mix_at(0,false)
	g.sounds.stop()
	for frame in 12: await RenderingServer.frame_post_draw
	print("Recipe film finished")
	quit()
