extends "res://tests/partner_bay.gd"

func survey_bay():
	const Solver = preload("res://tests/excursions.gd")
	var wins := [0,0]
	var different := 0
	var cases := 0
	for path in 64:
		var c = preload("res://valley_council.gd").new()
		c.home = 0
		c.plans.partner = 0
		for i in 6:
			c.built.append(1+((path>>i)&1))
			if i%2: c.built.append(0)
		var o = c.outings
		assert(o.Bay.ID not in o.coach_options(c))
		for town in 3:
			o.prepare(c,town)
			var regular: int = o.target
			var counts := []
			for sender in [1,2]:
				c.plans.loan_from = sender
				if not c.built.has(sender):
					assert(o.Bay.ID not in o.coach_options(c))
					continue
				o.prepare(c,town,o.Bay.ID)
				if path in [0,1,21,42,63]: assert(o.target==Solver.exhaustive(c,o,o.at,{}))
				if o.target<regular: wins[o.Bay.capacity(c)-1] += 1
				counts.append(o.target)
				cases += 1
			if counts.min()!=counts.max(): different += 1
	print("Return bay ",cases," faster ",wins," switching supplier changed ",different)
	assert(wins.min()>0 and different>0)

func profile_window():
	var quality: int = game.quality
	for level in 3:
		game.quality = level
		game.configure()
		var original: float = game.camera.far
		assert(is_equal_approx(original,game.distance+.22))
		for depth in [3.5,original]:
			game.camera.far = depth
			for frame in 4: await RenderingServer.frame_post_draw
			var stats := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				stats.append(root.get_render_info(pass_type,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
				stats.append(root.get_render_info(pass_type,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
			print("Bay tier ",level," depth ",depth," camera and shadow ",stats)
			root.get_texture().get_image().save_png("build/bay-tier%d-%s.png"%[level,"full" if depth==3.5 else "close"])
		game.camera.far = original
	game.quality = quality
	game.configure()

func check_windows():
	for pair in [[0,1],[0,2],[1,2]]:
		for town in 3:
			var v = preload("res://spring_windows.gd").new()
			v.bay_seats = pair
			v.build([[town,0],[town,1],[town,2]])
			assert(v.carvings.size()==2 and v.voices==pair)
			for i in 2:
				var x := -.57+.38*int(pair[i])
				var hand: Array = v.gestures[pair[i]]
				assert((hand[3].origin.x-x)*(1-2*i)>0.)
				for piece in v.carvings[i]:
					assert(absf(piece[2].origin.x-x)<.07)
					assert(piece[1] in range(v.batches[piece[0]].instance_count))
				v.speaker = i
				v.start_angles.assign(v.angles)
				v.conversation_time = 0.
				for frame in 32: v.wave(1./24.)
				assert(v.angles[0].x>0. and v.angles[1].x<0. and not v.lifting.has(true))
			v.free()

func run():
	check_windows()
	if not render: survey_bay()
	var s = signed(0)
	joint(s,2,1)
	s = finish_opening(s,0,0)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	s.fair.opened = true
	var c = s.council
	for site in [1,2,0,1,2,0,1,2,0]:
		c.stock = c.price(site)
		assert(c.invest(s,site,solve(site,c.built.count(site)/2) if c.needs_job(site) else null))
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	ui.open("excursions")
	case_key(KEY_C)
	var buttons = ui.sheet.find_children("*","Button",true,false)
	var bay = buttons[3*o.coach_options(c).find(o.Bay.ID)]
	bay.grab_focus()
	await shot("spring-bay")
	bay.pressed.emit()
	assert(o.charter==o.Bay.ID and o.host==0)
	await shot("bay-picnic")
	assert(o.target==8)
	assert(o.riders(c,o.at,3)==[0,1,2])
	case_key(KEY_4)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	var far: float = game.camera.far
	case_key(KEY_P)
	assert(cab.spring_view.bay_seats==[0,1])
	var view = cab.spring_view
	case_key(KEY_3)
	assert(view.speaker==-1 and view.lifting[2])
	for i in 2:
		var pose: Array = view.angles.duplicate()
		case_key(KEY_1+i)
		assert(view.speaker==i and view.angles==pose and not view.lifting[2])
		if render and "--bay-film" in OS.get_cmdline_user_args():
			for frame in 48:
				game._process(1./24.)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("build/bay-talk-%03d.jpg"%(i*48+frame),.98)
		else:
			for tick in 10: game._process(.04)
		assert(view.angles[0].x>0. and view.angles[1].x<0.)
		await capture("bay-voice%d"%i)
		assert(cab.label.text==o.Bay.STORIES[1][i])
	for i in 99: game._process(.06)
	assert(not view.lifting.has(true))
	await capture("bay-story")
	if render and "--profile" in OS.get_cmdline_user_args(): await profile_window()
	case_key(KEY_3)
	assert(view.angles==[Vector2.ZERO,Vector2.ZERO] and view.speaker==-1)
	case_key(KEY_P)
	assert(game.camera.far==far)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving and o.at==[1,1,1])
	var copy = reload_game(s).council
	assert(copy.outings.charter==o.Bay.ID and copy.outings.at==o.at)
	var joint_board = ui.chapter.board.joint
	joint_board.begin(ui)
	assert(joint_board.forecast.outings.charter==o.Bay.ID)
	for item in joint_board.offers: assert(o.forecast(c,item.plan,item.held).left==item.left)
	await shot("bay-pair")
	ui.close()
	while o.host>=0: dispatch(s,o.suggest(c))
	assert(reload_game(s).council.outings.records[0]==o.Bay.ID)
	c.clocks.jewels = 7
	c.winter.supplied = [1]
	c.shift.shop.owner = 0
	c.plans.driver_badges = 2
	c.feeders = [-1,0,0]
	ui.open("spring_coaches")
	await shot("bay-full")
	ui.close()
	joint_board.begin(ui)
	joint_board.select(ui,o.Bay.ID)
	await shot("bay-full-joint")
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Spring bay tests passed")
	quit()
