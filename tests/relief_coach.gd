extends "res://tests/express_stage.gd"

func survey_relief():
	const Solver = preload("res://tests/excursions.gd")
	var changed := 0
	var improved := 0
	var trips := []
	var c := preload("res://valley_council.gd").new()
	var o = c.outings
	for home in 3:
		c.home = home
		for path in 64:
			c.built = []
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			for host in 3:
				o.prepare(c,host)
				var normal: int = o.target
				var choices := []
				for base in 3:
					c.winter.supplied = [base]
					o.prepare(c,host,o.RELIEF)
					choices.append(o.target)
					trips.append(o.target)
					if o.target<normal: improved += 1
					if path in [0,7,21,63] or "--exhaustive" in OS.get_cmdline_user_args():
						assert(o.target==Solver.exhaustive(c,o,o.at,{}))
					var pos: Array = o.at
					for i in o.target:
						var line: int = o.suggest_from(c,pos)
						var seats: Array = o.riders(c,pos,line)
						if seats.size()==3:
							var dest := []
							for row in seats: dest.append(o.stops[row*6+pos[row]])
							if line<3: assert(line==base and c.built.count(base)>=3 and dest.count(base)==3)
							else: assert(dest.count(base)==1 and not dest.has(5-line))
						pos = o.step(pos,seats)
					assert(pos==o.END)
				if choices.max()!=choices.min(): changed += 1
	print("First crew changes ",changed," of 576 outings, shorter ",improved," of 1728, range ",trips.min()," to ",trips.max())
	assert(changed>0 and improved>0)

func check_local(c):
	for base in 3:
		var railway = c.get_script().new()
		railway.built = [0,1,2,0,1,2,0,1,2]
		railway.winter.supplied = [base]
		var o = railway.outings
		o.prepare(railway,base,o.RELIEF)
		o.at = [5,5,5]
		for row in 3: o.stops[6*row+5] = base
		o.arrive(railway,base,[])
		assert(o.host<0 and o.relief_base==base and o.relief_stops==[base,base,base])
		o.arrive(railway,base,[])
		assert(o.relief_base<0 and not o.relief_stops)

func ride():
	var o = ui.s.council.outings
	o.cards.wanted = 1
	case_key(KEY_4)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	var pos: float = cab.metres
	var far: float = game.camera.far
	case_key(KEY_P)
	var view = cab.spring_view
	assert(o.relief_base==1 and view.destinations==[1,0,0] and view.writer==0)
	assert(view.get_child_count()==4 and game.cars[2].lender==1 and game.coach_panels.lender==1)
	case_key(KEY_M)
	assert(view.letter)
	case_key(KEY_L)
	assert(not view.letter and view.chosen==-2 and game.camera.far==far)
	await capture("spring-loan")
	case_key(KEY_L)
	assert(view.chosen==-1 and "Cottonwood" in cab.label.text)
	await capture("spring-relief")
	if render and "--profile" in OS.get_cmdline_user_args():
		assert(is_equal_approx(game.camera.far,game.distance+.22))
		var quality: int = game.quality
		for tier in 3:
			game.quality = tier
			game.configure()
			var counts := []
			for depth in [far,game.camera.far]:
				game.camera.far = depth
				for frame in 3: await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("build/relief-depth-%d-%d.png"%[tier,counts.size()])
				counts.append(Vector3i(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)))
			print("Coach tier ",tier," visible calls / primitives / shadow calls ",counts[1]," saved ",counts[0]-counts[1])
		game.quality = quality
		game.configure()
	for i in 3:
		case_key(KEY_1+i)
		assert(view.chosen==i and cab.label.text==view.RELIEF_TALK[1][0][i])
		for tick in 10: game._process(.04)
		if i==1: await capture("spring-reply")
	case_key(KEY_P)
	assert(not cab.spring_view and cab.metres==pos and game.camera.far==far)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving and game.cars[2].lender<0)

func run():
	if "--survey" in OS.get_cmdline_user_args():
		survey_relief()
		quit()
		return
	var s = network(0,1)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	c.built = [1,1,0,1,2,0,1,2,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	var w = c.winter
	assert(o.RELIEF not in o.coach_options(c))
	check_local(c)
	var preview: Array = w.relief_targets(c)
	assert(not w.supplied and o.host<0)
	ui.open("winter")
	await shot("relief-base")
	ui.close()
	assert(w.begin(c,1))
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	assert(w.supplied==[1] and o.RELIEF in o.coach_options(c))
	game.refresh()
	c.clocks.jewels = 7
	var j = ui.chapter.board.joint
	j.begin(ui)
	press("Relief coach")
	assert(j.route==o.RELIEF and j.offers.size()==6)
	await shot("relief-freight")
	for item in j.offers:
		var sample = o.get_script().new()
		sample.prepare(c,item.host,o.RELIEF)
		assert(sample.forecast(c,item.plan,item.held).left==item.left)
	ui.close()
	ui.open("excursions")
	case_key(KEY_C)
	await shot("relief-coaches")
	var buttons = ui.sheet.find_children("*","Button",true,false)
	buttons[3*o.coach_options(c).find(o.RELIEF)].pressed.emit()
	assert(o.host==0 and o.charter==o.RELIEF and o.target==preview[1][0])
	await shot("relief-outing")
	await ride()
	var target: int = o.target
	while o.host>=0:
		dispatch(s,o.suggest(c))
		var copy = reload_game(s).council.outings
		if o.host>=0: assert(copy.charter==o.RELIEF and copy.at==o.at and copy.target==target)
		else: assert(copy.records[0]==o.RELIEF and copy.gold[0] and copy.best[0].size()==target)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Relief coach tests passed")
	quit()
