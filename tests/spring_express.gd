extends "res://tests/express_stage.gd"

func audit():
	const Solver = preload("res://tests/excursions.gd")
	var results := [0,0,0]
	var varied := 0
	var transitions := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var o = c.outings
			for a in 2:
				for host in 3:
					var targets := []
					for b in [1-a,2]:
						c.plans.links = 1<<(3-a-b)
						c.plans.express_from = a
						c.plans.express_to = b
						o.prepare(c,host,o.RELAY)
						var before: int = o.target
						o.prepare(c,host,o.road_service(c))
						assert(o.charter==o.EXPRESS and o.express_line==5-b)
						results[1+signi(o.target-before)] += 1
						targets.append(o.target)
						if path in [0,3,63] or "--exhaustive" in OS.get_cmdline_user_args():
							var seen := {}
							assert(Solver.exhaustive(c,o,o.at,seen)==o.target)
							transitions += seen.size()
						var pos: Array = o.at
						for j in o.target:
							var line: int = o.suggest_from(c,pos)
							var seats: Array = o.riders(c,pos,line)
							assert(seats)
							if line>=3 and o.transfer(pos,line,seats)>=0:
								assert(line==5-b and o.transfer(pos,line,seats)==b)
								var n := 0
								for row in seats:
									if o.stops[row*6+pos[row]]==b: n += 1
								assert(n<seats.size() and (n==1 or c.built.count(a)>=2))
							pos = o.step(pos,seats)
						assert(pos==o.END)
					if targets[0]!=targets[1]: varied += 1
	print("Compared to local relay, faster / equal / slower ",results,", different destination costs ",varied," of 1152, verified positions ",transitions)
	assert(results[0]>0 and varied>0)

func check_capacity():
	var c := preload("res://valley_council.gd").new()
	c.home = 2
	c.plans.express_from = 0
	c.plans.express_to = 1
	c.plans.links = 4
	var o = c.outings
	for n in 3:
		c.built = [1,1,2,1,1,2,1,1,2]
		for i in n: c.built[i] = 0
		o.prepare(c,0,o.EXPRESS)
		o.stops.fill(1)
		assert(o.riders(c,o.at,4).is_empty())
		o.stops[12] = 0
		assert(o.riders(c,o.at,4)==([0,1,2] if n==2 else [0,2]))
		o.stops[6] = 2
		assert(o.riders(c,o.at,4)==[0,1,2] and o.riders(c,o.at,3)==[0,2])

func hit(view,slot: int,height: float,button := MOUSE_BUTTON_LEFT):
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = true
	click.position = game.camera.unproject_position(view.road.carriage.to_global(Vector3((slot-1)*.377,height,.389)))
	game._unhandled_input(click)

func run():
	check_capacity()
	if "--survey" in OS.get_cmdline_user_args():
		audit()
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
	c.built = [1,1,0,2,2,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	o.prepare(c,0,o.RELAY)
	o.arrive(c,4,[])
	var old = reload_game(s).council.outings
	assert(old.charter==o.RELAY and old.at==[0,1,0] and old.target==o.target)
	o.host = -1
	o.charter = -1
	o.history = []
	var j = ui.chapter.board.joint
	j.begin(ui)
	press("Express stage")
	assert(j.route==o.EXPRESS and j.offers.size()==9)
	for item in j.offers:
		var check = o.get_script().new()
		check.prepare(c,item.host,o.EXPRESS)
		assert(check.forecast(c,item.plan,item.held).left==item.left)
	ui.close()
	ui.open("excursions")
	case_key(KEY_C)
	await shot("spring-express-options")
	var buttons = ui.sheet.find_children("*","Button",true,false)
	buttons[3*o.coach_options(c).find(o.EXPRESS)].pressed.emit()
	assert(o.host==0 and o.charter==o.EXPRESS and o.riders(c,o.at,4)==[0,1,2])
	assert(o.road_bit(c,o.at,4,[0,1,2])==8)
	await shot("spring-express-queue")
	case_key(KEY_P)
	await shot("spring-express-plan")
	case_key(KEY_ESCAPE)
	case_key(KEY_5)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	assert(cab.spring_view.stage_groups.size()==2 and o.stage_origin==0 and c.markets.school_routes==8)
	case_key(KEY_S)
	assert(cab.spring_view.road.town==1 and "Canyon Mail" in cab.report.text)
	await capture("spring-express-road")
	if render and "--profile" in OS.get_cmdline_user_args():
		var quality: int = game.quality
		for i in 60: game._process(.06)
		for tier in 3:
			game.quality = tier
			game.configure()
			for frame in 4: await RenderingServer.frame_post_draw
			print("Express tier ",tier," calls ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," primitives ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," shadows ",root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			await capture("express-ride-%d"%tier)
		game.quality = quality
		game.configure()
	var view = cab.spring_view
	assert(view.road.travelers==[[1,view.styles[0]],[1,view.styles[2]]])
	assert(view.road.dispatch_town==0 and view.road.waving.size()==2)
	assert(view.road.carriage.get_child_count()==4)
	for i in 2:
		var limb: Array = view.road.waving[i]
		var shoulder: Vector3 = limb[1]*Vector3(0,.5,0)
		for tick in 481:
			var pose: Transform3D = view.road.window_pose(i,tick/60.)
			assert((pose*shoulder).is_equal_approx(shoulder))
			var hand: Vector3 = pose*limb[3].origin
			assert(absf(hand.x-(i-1)*.37)<.14 and hand.y<1.21)
			assert(hand.z+.027<.327 or hand.y-.027>.99)
	if view.road.elapsed<1.:
		for i in 60: game._process(.06)
	assert(view.road.tickets==[0,2])
	hit(view,2,1.11)
	hit(view,0,.817,MOUSE_BUTTON_RIGHT)
	hit(view,0,.4)
	assert(view.window<0)
	hit(view,1,.817)
	assert(view.window==1 and "first stake" in cab.label.text)
	hit(view,1,1.12)
	assert(view.window<0)
	hit(view,0,1.12)
	assert(view.window==0)
	hit(view,0,.817)
	assert(view.window<0)
	case_key(KEY_1)
	assert(view.window==0 and "Marta" in cab.label.text)
	await capture("express-window")
	view.controls.get_child(2).pressed.emit()
	assert(view.window==1 and cab.report.text==view.stage_groups[1])
	await capture("express-window-two")
	case_key(KEY_3)
	assert(view.window<0 and view.road)
	case_key(KEY_LEFT)
	assert(view.window==1 and "first stake" in cab.label.text)
	case_key(KEY_RIGHT)
	assert(view.window<0 and view.road)
	case_key(KEY_S)
	case_key(KEY_P)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving)
	while o.host>=0:
		var copy = reload_game(s).council.outings
		assert(copy.at==o.at and copy.pack()==o.pack() and copy.charter==o.EXPRESS)
		dispatch(s,o.suggest(c))
	var saved = reload_game(s).council.outings
	assert(saved.records[0]==o.EXPRESS and saved.best==o.best)
	c.clocks.jewels = 7
	ui.open("excursions")
	case_key(KEY_C)
	await shot("spring-express-full")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Spring express tests passed")
	quit()
