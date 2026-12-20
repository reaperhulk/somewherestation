extends SceneTree

func _init():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		printerr("Use a Vulkan display and pass -- --integration")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	var g = preload("res://station.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.service.stamps = [1,1,1]
	g.service.level = 2
	g.build_shop(2)
	g.service.bluff_street.dates = [1,2,3,4,5]
	g.service.parcels.ledger.resize(10)
	g.service.parcels.ledger.fill([0,1,2,1])
	var book = g.service.juniper
	book.dates = [1,2,3,4]
	book.guests = [5,6,7,8]
	var waves := "--waves" in OS.get_cmdline_user_args()
	if waves:
		book.guests[0] = 0
		g.service.day = 40
	else:
		book.signed_on = [9,10,11,12]
		book.badge = [16,14,13,15]
	g.refresh()
	if waves:
		g.desk.reserve(0,book.KEYS[0]/3)
		g.desk.reserve(1,book.KEYS[0]%3)
		g.desk.choose(2)
		g.run_west(true,true)
		g.desk.ride_map.toggle_tour()
		g._process(g.bluff.arrival+.9)
		assert(g.bluff.picnic_guest==0 and g.bluff.visitors==4)
	var party = g.bluff.party
	g.desk.controls.hide()
	var shots := {"rest":0.,"listen":.74,"dusk":1.61,"platform":.74,"valley":3.}
	if waves: shots = {"wave":.9,"rise":.52,"reach":1.21,"arms":0.,"wide":0.}
	for tier in [1,0,2]:
		g.quality = tier
		g.configure()
		for shot in shots:
			if waves: g.desk.ride_map.watch_halt()
			else: g.puppy_view()
			party.set_process(false)
			if shot in ["platform","wide"]: g.halt_view()
			if shot=="valley": g.whole_line()
			party.arrival(shots[shot])
			g.evening = float(shot=="dusk")
			g.lighting()
			g.update_view()
			for i in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier,row)
			assert(root.get_texture().get_image().save_png("build/porter-"+shot+str(tier)+".png")==OK)
	quit()
