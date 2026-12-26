extends "res://tests/town_plans.gd"

func country(road):
	var terrain = preload("res://stage_country.gd")
	var ridge = terrain.ridges[road.town]
	assert(ridge and ridge.get_surface_count()==1)
	var triangles: int = ridge.surface_get_array_index_len(0)/3
	assert(triangles>0 and triangles<180*48)
	var found := 0
	for child in road.get_children():
		if child is MeshInstance3D and child.mesh==ridge:
			assert(child.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			found += 1
	assert(found==1)

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	var o = c.outings
	assert(c.found(s,0))
	c.built = [1,2,0,2,2,0,1,1,0]
	assert(o.stage(c)==0 and o.routes(c)==[-1,5])
	c.built = [1,1,0,2,2,0,2,1,0]
	assert(o.stage(c)==2 and o.routes(c)==[-1,3])
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	press("Pair winter")
	press("Valley Limited + stage")
	var joint = ui.chapter.board.joint
	assert(joint.route==3 and joint.offers.size()==9)
	joint.inspect(ui,0,true)
	assert(ui.page=="joint_service")
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	assert(o.host<0 and o.sponsor<0 and c.winter.job<0)
	ui.open("excursions")
	case_key(KEY_C)
	assert(ui.page=="spring_coaches")
	await capture("stage-tickets")
	assert(ui.sheet.get_parent().size.y<=720)
	var buttons = ui.sheet.find_children("*","Button",true,false)
	assert(buttons.size()==10 and o.coach_options(c).back()==o.Pass.ID)
	buttons[3].pressed.emit()
	assert(o.host==0 and o.charter==3 and o.hub==1)
	assert(o.riders(c,o.at,3)==[0,1,2] and o.riders(c,o.at,4).size()==2)
	assert(o.riders(c,[6,6,0],3)==[])
	assert(o.riders(c,[6,0,0],3)==[1,2])
	await capture("stage-board")
	assert(ui.sheet.get_parent().size.y<=720)
	case_key(KEY_4)
	assert(game.driver and game.party.badges.size()==3)
	for tick in 500:
		if not game.driver.junction: break
		game._process(.03)
	assert(o.at==[1,1,1] and o.roster.size()==3)
	assert("Silver Bend stage" in str(s.register.entries[0].notes))
	case_key(KEY_P)
	assert(game.driver.spring_view and game.driver.spring_view.seats.size()==3)
	assert(o.roster[2][2]==2)
	case_key(KEY_3)
	assert(game.driver.report.text=="Change at Cottonwood")
	await capture("stage-guests")
	var view = game.driver.spring_view
	var before: Transform3D = game.camera.transform
	var pos: float = game.driver.metres
	case_key(KEY_S)
	assert(view.road and view.road.town==2 and view.road.legs.size()==8)
	country(view.road)
	var skyline = preload("res://stage_country.gd").ridges[2]
	if "--road-film" in OS.get_cmdline_user_args():
		for i in 201:
			if i: game._process(1./24.)
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg("res://build/stage-frame-%03d.jpg"%i,.97)==OK)
		game.free()
		await process_frame
		DirAccess.remove_absolute(slot)
		quit()
		return
	for i in 60: game._process(.06)
	assert(view.road.miles>4 and view.road.miles<6 and game.driver.metres==pos)
	assert(view.road.carriage.get_child_count()==4)
	var spin: Transform3D = view.road.carriage.batches[0].get_instance_transform(view.road.spokes[0][0])
	var saved_miles: float = view.road.miles
	await capture("stage-road")
	if render:
		var initial: int = game.quality
		for tier in [0,1,2]:
			game.quality = tier
			game.configure()
			for i in 4: await RenderingServer.frame_post_draw
			print("Stage tier ",tier," camera ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," primitives ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," shadows ",root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			if tier!=1: await capture("road-tier-%d"%tier)
		game.quality = initial
		game.configure()
	for i in 90: game._process(.06)
	assert(view.road.elapsed==8. and view.road.miles==12.)
	assert("Arrived" in game.driver.report.text)
	await capture("stage-end")
	case_key(KEY_ESCAPE)
	assert(not view.road and game.camera.transform.is_equal_approx(before))
	case_key(KEY_S)
	assert(view.road and view.road.elapsed==0.)
	assert(preload("res://stage_country.gd").ridges[2]==skyline)
	for tick in 120: game._process(.03)
	assert(is_equal_approx(view.road.miles,saved_miles))
	assert(view.road.carriage.batches[0].get_instance_transform(view.road.spokes[0][0]).is_equal_approx(spin))
	case_key(KEY_P)
	# Reopen the passenger window with the other two destinations.
	var cab = game.driver
	var original: Array = cab.spring_seats
	for city in [0,1]:
		cab.spring_seats = original.duplicate(true)
		cab.spring_seats[2][2] = city
		o.stage_origin = 1-city
		case_key(KEY_P)
		view = cab.spring_view
		case_key(KEY_S)
		var stop = view.road
		await capture("stage-approach-%d"%city)
		country(stop)
		assert(preload("res://stage_country.gd").ridges[city]!=skyline)
		var start_pose: Transform3D = stop.wave_arm[1]
		for tick in 140: game._process(.06)
		assert(stop.town==city and stop.elapsed==8.)
		if render:
			var raised: Transform3D = stop.batches[1].get_instance_transform(stop.wave_arm[0])
			assert(not start_pose.is_equal_approx(raised))
			assert((start_pose*Vector3(0,.5,0)).is_equal_approx(raised*Vector3(0,.5,0)))
		await capture("stage-arrival-%d"%city)
		case_key(KEY_P)
	cab.spring_seats = original
	o.stage_origin = 1
	case_key(KEY_ESCAPE)
	for tick in 1800:
		if not game.driver and not game.moving: break
		game._process(.06)
	assert(not game.driver and not game.moving)
	var copy = reload_game(s).council.outings
	assert(copy.charter==3 and copy.at==o.at and copy.history==[3])
	while o.host>=0: dispatch(s,o.suggest(c))
	copy = reload_game(s).council.outings
	assert(copy.records[0]==3 and copy.gold[0])
	assert(o.best[0].size()==o.target)
	print("Stage from Cottonwood to Silver Bend in ",o.target," trains")
	if render:
		# Give software Vulkan time to present the railway again after
		# the final stage view, even when the ride already drew 34 frames.
		var end_frame := maxi(34,Engine.get_frames_drawn()+12)
		while Engine.get_frames_drawn()<end_frame: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Stagecoach tests passed")
	quit()
