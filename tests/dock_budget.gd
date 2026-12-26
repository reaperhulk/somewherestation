extends SceneTree

func _init():
	call_deferred("run")

func measure() -> Array:
	for frame in 4: await RenderingServer.frame_post_draw
	var row := []
	for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
		for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
			row.append(root.get_render_info(pass_type,metric))
	return row

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		printerr("Use a Vulkan display and pass -- --integration")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var s = game.service
	s.stamps = [3,3,3]
	var square := "--square" in OS.get_cmdline_user_args()
	var school := "--school" in OS.get_cmdline_user_args()
	var tram := "--tram" in OS.get_cmdline_user_args()
	var supper := "--supper" in OS.get_cmdline_user_args()
	if supper:
		s.orchard.dates = [4,5,6,6,7,8]
		s.orchard.order = [0,1,2,3,4,5]
		s.packing.dates = [9,10,11]
	if tram:
		s.mailbag.post.dates = [-9,10,-11,12]
		s.celebrated = true
	if square or school: s.seeds.dates = [9,10,11,12]
	s.day = 16
	s.level = 4 if tram else 3
	s.bluff_street.dates = [4,5,6,7,8]
	s.bluff_street.pipes.dates = [13,11,12]
	var juniper := "--juniper" in OS.get_cmdline_user_args()
	if juniper:
		for shop in 5:
			for town in [2,1]:
				var day: int = 14+4*shop+2*(2-town)
				s.parcels.ledger.append([shop,day,day+1,town])
		s.juniper.dates = [34,35,36,37]
		s.juniper.guests = [38,39,38,39]
		s.juniper.signed_on = [40,41,42,43]
		s.day = 44
	game.build_shop(s.level)
	game.refresh()
	game.desk.controls.hide()
	var rack = game.bluff.rack
	var passed := true
	Engine.time_scale = 0.
	paused = true
	print("Columns: visible calls, visible primitives, shadow calls, shadow primitives")
	var shots := ["clinic","garden","fountain","band"] if square else ["whole","chimes","west","east","lift"]
	if "--town" in OS.get_cmdline_user_args():
		game.bluff.set_press()
		shots = ["press","red-bluff","cottonwood","silver-bend"]
	if school: shots = ["duet","school"]
	if tram: shots = ["cart","window"]
	if supper:
		game.flats.furnish(3)
		game.flats.set_lunch(3)
		shots = ["ortega","lunch"]
	if juniper: shots = ["friends","rosa","print","halt"]
	for shot in shots:
		match shot:
			"friends": game.picnic_pair_view(0,2)
			"rosa": game.picnic_view()
			"print": game.print_view()
			"halt": game.halt_view()
			"press": game.bluff.press_view(game)
			"red-bluff": game.west_view()
			"cottonwood": game.cottonwood_view()
			"silver-bend": game.bend_view()
			"ortega": game.ortega_view()
			"lunch": game.lunch_view()
			"cart","window":
				game.muted = true
				s.mailbag.post.crossing(game)
				var line = game.bend_stop.tram
				line.advance(3.8 if shot=="cart" else 8.4)
				game.focus = line.cart.position+Vector3.UP*.4
				game.distance = 3.4 if shot=="cart" else 4.7
			"duet":
				game.players_view()
				game.distance = 3.2
				# Freeze both instruments on the same beat in every capture.
				game.cottonwood.plots.players.perform(game.cottonwood.plots,2,3.85)
			"school": s.seeds.visit(game,false)
			"clinic": game.bend_stop.clinic_view(game)
			"garden": s.seeds.visit(game,true)
			"fountain": game.bend_stop.fountain_view(game)
			"band": game.bend_stop.watch(game)
			"whole": game.whole_line()
			"chimes":
				game.bluff.ring(game)
				rack.advance(game,.12)
			"west":
				s.book_pair(1,0)
				s.serve(2)
				game.run_through()
				game._process(game.through.arrival+.01)
				game._process(1.29)
			"east":
				game._process(game.through.second-game.through.arrival)
			"lift":
				game._process(game.through.duration)
				s.book_pair(0,2)
				s.serve(2)
				game.run_bend()
				game._process(game.bend_stop.arrival+1.9)
		if juniper and shot in ["friends","rosa"]:
			game.bluff.party._process(.89)
			game.bluff.party.set_process(false)
		if game.moving:
			game.desk.ride_map.open()
			game.desk.ride_map.visit()
		game.update_view()
		for tier in 3:
			game.quality = tier
			game.configure()
			if shot=="whole":
				var whole := await measure()
				rack.hide()
				var hidden := await measure()
				rack.show()
				print(shot," ",tier," ",whole," hidden ",hidden)
				passed = passed and whole==hidden and whole[0]>0
				continue
			for phase in ["day","dusk"]:
				game.evening = 0. if phase=="day" else 1.
				game.lighting()
				var label := "%s-%d-%s"%[shot,tier,phase]
				game.sun.directional_shadow_mode = tier
				game.sun.directional_shadow_max_distance = 75.
				game.sun.directional_shadow_split_1 = .1
				var wide := await measure()
				var path := "build/dock-"+label
				passed = root.get_texture().get_image().save_png(path+"-wide.png")==OK and passed
				game.shadow_range = -1
				game.frame_shadows()
				var near := await measure()
				passed = root.get_texture().get_image().save_png(path+"-near.png")==OK and passed
				print(label," ",wide," -> ",near)
				passed = passed and near[0]>0 and wide.slice(0,2)==near.slice(0,2)
				passed = passed and near[2]<=wide[2] and near[3]<=wide[3]
	paused = false
	Engine.time_scale = 1.
	quit(0 if passed else 1)
