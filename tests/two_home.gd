extends "res://tests/tour_loans.gd"

func compare():
	var shorter := 0
	var longer := 0
	var count := 0

	for path in 64:
		var c = preload("res://valley_council.gd").new()
		c.home = 0
		for i in 6:
			c.built.append(1+((path>>i)&1))
			if i%2: c.built.append(0)
		c.first.seals = 7^(1<<c.built[0])
		var t = c.tour
		t.prepare(c)
		while not c.finished(): assert(t.arrive(c,t.recommended()))
		var o = c.outings
		for base in 3:
			c.winter.supplied = [base]
			var link: int = o.relief_route(c)
			if link==o.RELIEF: continue
			for host in 3:
				o.prepare(c,host,o.RELIEF)
				var old: int = o.target
				o.prepare(c,host,link)
				count += 1
				if old>o.target:
					shorter += 1
				if path%8==0: assert(o.target==preload("res://tests/excursions.gd").exhaustive(c,o,o.at,{}))
				if old<o.target: longer += 1
	print("Two home ",shorter," shorter ",longer," longer of ",count)
	assert(shorter>0 and not longer)

func conversation(cab):
	var view = cab.spring_view
	assert(view.voices==[0,1,2] and view.carvings.size()==3)
	var film := render and "--film" in OS.get_cmdline_user_args()
	for guest in 3:
		var previous: Array = view.angles.duplicate()
		case_key(KEY_1+guest)
		assert(view.angles==previous and view.speaker==guest)
		assert(cab.label.text==view.HOME_TALK[1][guest])
		for frame in (42 if film else 32):
			game._process(1./24.)
			if frame==10:
				assert(view.heights[guest]>.7)
				assert(view.angles[1].x<0. if guest<2 else view.angles[1].x>0.)
				await shot("carving-%d"%guest)
			if film:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("build/voices-%03d.jpg"%(guest*42+frame),.98)
		assert(view.angles[0].x>0. and view.angles[2].x<0.)
		if guest==1: assert(view.angles[1].x>0.)
		assert(not view.lifting.has(true))
	if render and "--profile" in OS.get_cmdline_user_args():
		var regular = preload("res://model.gd").new()
		var batch: MultiMesh = view.batches[0]
		var trim := batch.mesh
		var original: int = game.quality
		for level in 3:
			game.quality = level
			game.configure()
			for full in [true,false]:
				batch.mesh = regular.part_mesh(0) if full else trim
				for frame in 4: await RenderingServer.frame_post_draw
				print("Carvings tier ",level," full ",full," calls ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," primitives ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
				root.get_texture().get_image().save_png("build/carving-%d-%d.png"%[level,int(full)])
		game.quality = original
		game.configure()
		regular.free()
	case_key(KEY_1)
	game._process(.17)
	var mid: Array = view.angles.duplicate()
	case_key(KEY_3)
	assert(mid==view.angles)
	case_key(KEY_L)
	case_key(KEY_L)
	assert(view.speaker==-1)
	for angle in view.angles: assert(angle.is_zero_approx())

func run():
	if not render: compare()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,1,1,0]
	c.first.seals = 5
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	assert(c.tour.relay_stops&1)
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	var o = c.outings
	var targets: Array = w.relief_targets(c)
	ui.open("winter")
	await shot("two-winter")
	ui.close()
	assert(w.begin(c,1))
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	var link: int = o.relief_route(c)
	assert(link!=o.RELIEF and targets[1][0]==7)
	var check = o.get_script().new()
	check.restore(c,[-1,[[],[],[]],0,[],[-1,-1,-1,o.RELIEF]])
	assert(check.target==8 and check.charter==o.RELIEF)
	assert(not check.replay(c,0,[],o.HOMEWARD+2))
	# A charter can open a second line while the first ticket is active.
	var earned: int = c.tour.relay_stops
	c.tour.relay_stops |= 4
	check.restore(c,[-1,[[],[],[]],0,[3],[-1,-1,-1,link]])
	assert(check.charter==link and check.target==7 and check.at==[1,1,1])
	assert(o.relief_route(c)!=link)
	c.tour.relay_stops = earned
	if not render:
		var j = ui.chapter.board.joint
		j.begin(ui)
		j.select(ui,link)
		assert(j.offers.size()==6)
		for item in j.offers:
			check.prepare(c,item.host,link)
			assert(check.forecast(c,item.plan,item.held).left==item.left)
		ui.close()
	game.refresh()
	ui.open("excursions")
	case_key(KEY_C)
	await shot("two-coaches")
	var buttons = ui.sheet.find_children("*","Button",true,false)
	buttons[3*o.coach_options(c).find(link)].pressed.emit()
	assert(o.host==0 and o.charter==link and o.target==7)
	await shot("two-outing")
	case_key(KEY_4)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	assert(cab.spring_view and o.relief_stops==[1,0,1] and o.relief_base==1)
	assert("Two home" in cab.report.text)
	await shot("two-coach")
	await conversation(cab)
	case_key(KEY_P)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving)
	while o.host>=0:
		var copy = reload_game(s).council.outings
		assert(copy.charter==link and copy.at==o.at and copy.target==7)
		dispatch(s,o.suggest(c))
	var record = reload_game(s).council.outings
	assert(record.records[0]==link and record.gold[0] and record.best[0].size()==7)
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Two home tests passed")
	quit()
