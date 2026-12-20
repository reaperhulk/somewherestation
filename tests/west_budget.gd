extends SceneTree

# Optional paired capture on Mesa. Freeze the wind, smoke and camera so
# each pair isolates a single change in the renderer.
func _init():
	call_deferred("run")

func sample() -> Array:
	for frame in 5: await RenderingServer.frame_post_draw
	return [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		root.get_texture().get_image()]

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		printerr("Use a Vulkan display and pass -- --integration")
		quit(1)
		return
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.service.stamps = [1,1,1]
	game.service.level = 2
	game.build_shop(2)
	# Isolate the full western scenery with just two buildings back home.
	game.service.bluff_street.dates = [1,2,3,4,5]
	for shop in 5:
		for town in [1,2]:
			var day: int = 6+4*shop+2*(town-1)
			game.service.parcels.ledger.append([shop,day,day+1,town])
	game.service.juniper.dates = [26,27,28,29]
	game.refresh()
	game.desk.controls.hide()
	Engine.time_scale = 0.
	paused = true
	var stones = game.scenery.scatter
	var passed := true
	for tier in 3:
		game.quality = tier
		game.configure()
		game.west_view()
		var trimmed := await sample()
		stones.multimesh = stones.home
		stones.home.visible_instance_count = stones.active.size()
		var full := await sample()
		var same: bool = trimmed[2].get_data()==full[2].get_data() and not trimmed[2].is_empty()
		print("DOCK ",tier," calls ",full[0]," -> ",trimmed[0]," primitives ",full[1]," -> ",trimmed[1]," identical ",same)
		passed = passed and same and trimmed[0]<=full[0] and trimmed[1]>0 and trimmed[1]<full[1]
		game.reset_view()
		game.update_view()
	game.service.juniper.guests = [30,31,32,33]
	game.refresh()
	game.evening = 1.
	game.sunset = true
	game.lighting()
	game.picnic_view()
	var party = game.bluff.party
	party.stop_visit()
	for tier in 3:
		game.quality = tier
		game.configure()
		game.bluff.halt_model.light_platform(1.)
		var lit := await sample()
		game.bluff.halt_model.light_platform(0.)
		var dim := await sample()
		var warmed := 0
		var scale := Vector2(lit[2].get_size())/root.get_visible_rect().size
		for actor in party.actors:
			var coat: Vector3 = party.to_global(actor[1].origin+Vector3.UP*.57)
			var center := Vector2i(game.camera.unproject_position(coat)*scale)
			if not Rect2i(Vector2i.ZERO,lit[2].get_size()).grow(-5).has_point(center): continue
			var gain := Color(0,0,0,0)
			for x in range(-5,6):
				for y in range(-5,6):
					var pixel := center+Vector2i(x,y)
					gain += lit[2].get_pixelv(pixel)-dim[2].get_pixelv(pixel)
			# Compare the average red and blue gains rather than absolute
			# color. The jackets range from navy to bright red.
			gain /= 121.
			if gain.r-gain.b>.025 and gain.get_luminance()>.018:
				warmed += 1
			else:
				printerr("Insufficient light at ",center," gain ",gain)
		print("JUNIPER ",tier," calls ",lit[0]," primitives ",lit[1]," warmed ",warmed)
		passed = passed and warmed==4 and lit[0]==dim[0] and lit[1]==dim[1]
	# The signed print should cost nothing in the depot overview.
	game.service.juniper.signed_on = [35,37,34,36]
	game.refresh()
	var portrait = game.bluff.portrait
	for tier in 3:
		game.quality = tier
		game.configure()
		for close in [false,true]:
			if close: game.print_view()
			else:
				game.reset_view()
				game.update_view()
			portrait.hide()
			var blank := await sample()
			portrait.show()
			var framed := await sample()
			var calls: int = framed[0]-blank[0]
			var primitives: int = framed[1]-blank[1]
			var same: bool = framed[2].get_data()==blank[2].get_data()
			print("PRINT ",tier," close ",close," extra calls ",calls," primitives ",primitives," identical ",same)
			if close:
				passed = passed and not same and calls>0 and primitives>0
			else:
				passed = passed and same and calls==0 and primitives==0
	paused = false
	Engine.time_scale = 1.
	game.queue_free()
	for frame in 4: await process_frame
	quit(0 if passed else 1)
