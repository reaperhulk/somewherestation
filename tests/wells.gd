extends "res://tests/road_cisterns.gd"

func counts() -> Vector3i:
	for tick in 4: await RenderingServer.frame_post_draw
	return Vector3i(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))

func profile(stop):
	var tier: int = game.quality
	for j in 3:
		game.quality = j
		game.configure()
		stop.hide()
		var before := await counts()
		stop.show()
		var after := await counts()
		print("Cistern tier ",j," draw, primitive, shadow change ",after-before)
		assert(after.x-before.x<=2 and after.y-before.y<2300)
	game.quality = tier
	game.configure()

func run():
	var s = supply()
	var c = s.council
	var w = c.water
	for i in 3:
		w.prepare(c,6+i)
		while w.job>=0:
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	game = preload("res://station.tscn").instantiate()
	game.service = reload_game(s)
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.build_shop(4)
	game.refresh()
	ui.open("road_cisterns")
	await shot("wells-list")
	case_key(KEY_V)
	for i in 3:
		assert(game.cistern_visit==i and ui.page=="" and ui.chapter.keys==[-28,-29])
		var stop = game.cisterns[i]
		assert(stop.gilded and stop.get_child_count()==2)
		if i==0 and render and "--profile" in OS.get_cmdline_user_args(): await profile(stop)
		case_key(KEY_1)
		assert(stop.clock>0.)
		game._process(.74)
		await capture("well-%d"%i)
		if render:
			var stream = stop.batches[1].get_instance_transform(stop.flow)
			assert(stream.basis.y.length()>.14)
		game._process(3.)
		assert(not stop.clock)
		if i<2: case_key(KEY_RIGHT)
	case_key(KEY_ESCAPE)
	assert(game.cistern_visit<0 and ui.page=="road_cisterns")
	press("V    Visit")
	assert(game.cistern_visit==0)
	case_key(KEY_LEFT)
	assert(game.cistern_visit==2)
	case_key(KEY_2)
	assert(ui.page=="road_cisterns")
	ui.close()
	w = game.service.council.water
	w.wells.best[1] = 0
	w.wells.gold[1] = false
	game.fit_cisterns()
	assert(not game.cisterns[1])
	game.visit_cistern(0)
	case_key(KEY_RIGHT)
	assert(game.cistern_visit==2)
	case_key(KEY_ENTER)
	ui.close()
	w.wells.best[1] = 10
	game.fit_cisterns()
	assert(not game.cisterns[1].gilded)
	w.wells.gold[1] = true
	game.fit_cisterns()
	assert(game.cisterns[1].gilded)
	game.service.council.mail.delivered = [0]
	game.build_night_office()
	game.visit_cistern(0)
	await capture("well-office")
	game.leave_cistern()
	ui.close()
	game.reset_view()
	for i in 3:
		var road = preload("res://stage_road.gd").new()
		game.add_child(road)
		var original = preload("res://stage_road.gd").new()
		original.build(i)
		road.cistern = 2
		road.build(i)
		assert(original.get_child_count()==road.get_child_count() and original.batches.size()==road.batches.size())
		original.free()
		road.advance(8.)
		game.focus = road.position+road.carriage.position+Vector3(.08,.91,-.57)
		game.distance = 8.08
		game.pitch = .314
		game.yaw = -.114
		game.update_view()
		await capture("well-stop-%d"%i)
		road.free()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Town wells tests passed")
	quit()
