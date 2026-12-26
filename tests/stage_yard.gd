extends "res://tests/stage_freight.gd"

const Check = preload("res://tests/yard_timetable.gd")
const Route = preload("res://engine_route.gd")

func survey():
	var improved := [0,0,0]
	var choices := 0
	var graphs := {}
	var compared := 0
	for home in 3:
		var c := preload("res://valley_council.gd").new()
		c.home = home
		c.plans.partner = home
		c.plans.host = (home+1)%3
		c.tour.cursor = [9,9]
		for path in (range(64) if "--exhaustive" in OS.get_cmdline_user_args() else [0,21,63]):
			c.built = []
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			for stage in 3:
				var key := [c.built.count(0),c.built.count(1),stage]
				c.plans.driver_badges = 0
				if not graphs.has(key):
					c.winter = c.winter.get_script().new()
					c.winter.supplied = [0,1,2].slice(0,stage)
					assert(c.winter.begin(c,stage))
					graphs[key] = c.winter
				var w = graphs[key]
				c.winter = w
				w.fit_stage(c)
				w.tracks = w.initial(c,stage)
				w.credit = true
				var base: int = w.workshop_route(c.built[0]).moves
				for kind in 3:
					c.plans.express_from = home if kind==0 else -1
					c.plans.express_to = (home+1)%3 if kind==0 else -1
					c.plans.double_stage = 1<<home if kind==1 else 0
					c.plans.stage_hub = home if kind==2 else -1
					c.plans.driver_badges = 0
					for line in 6:
						if c.plans.stage_source(line)>=0: c.plans.driver_badges |= 1<<line
					w.fit_stage(c)
					assert(w.stage_swaps.size()==1+int(kind==1))
					var hint: Dictionary = w.workshop_route(c.built[0])
					assert(hint.moves<=base)
					if hint.moves<base:
						assert(hint.town>=w.STAGE)
						improved[kind] += 1
					if path==21:
						var guide = Route.new()
						guide.find(c,true)
						assert(guide.trains==Check.departures(c,false))
						compared += 1
				choices += 1
	print("Stage yard ",choices," starts, faster express/double/triangle ",improved," verified timetables ",compared)
	assert(improved.min()>0 and compared==27)

func run():
	if not render: survey()
	game = preload("res://station.tscn").instantiate()
	game.service = network(0,-1)
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	var c = s.council
	s.fair.opened = true
	c.built = [1,1,0,1,2,0,1,1,0]
	c.peddler.partners[0] = 2
	c.shift.shop.owner = 0
	c.shift.shop.opened = 2
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	assert(w.begin(c,0) and not w.stage_swaps)
	w.credit = true
	ui.open("winter")
	case_key(KEY_R)
	var start: int = s.day
	for line in 2:
		case_key(KEY_V)
		var drive = game.stage_drive
		assert(drive and drive.line==line)
		for i in 3:
			var stop: bool = drive.course[i]==0
			case_key(KEY_1 if drive.course[i]==1 else KEY_2)
			for tick in 300:
				if stop and drive.stopping_point()>=drive.POSTS[i]: case_key(KEY_SPACE)
				drive.advance(.05)
				if drive.step!=i or drive.ended: break
		assert(drive.step==3 and w.stage_swaps.has(5+line))
		case_key(KEY_ESCAPE)
		assert(ui.page=="winter_workshop" and s.day==start and not w.workshop_used)
		if line==0: await shot("winter-stage-hire")
	ui.close()
	assert(w.stage_swaps.keys()==[5,6])
	w.tracks = w.crew_order(1,6,w.goal)
	assert(w.tracks!=w.goal and w.distances.has(w.tracks))
	var before: Array = w.pack().duplicate(true)
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_E)
	var panel = ui.sheet.get_node("Workshop")
	assert(panel.selected==6 and panel.at==w.goal)
	await shot("winter-stage-pairs")
	case_key(KEY_ESCAPE)
	assert(w.pack()==before)
	case_key(KEY_A)
	var board = ui.sheet.get_node("YardTimetable")
	while not board.labels: await process_frame
	assert(board.steps==["Stage"] and board.offers[0].trains==0)
	await shot("winter-stage-plan")
	var day: int = s.day
	case_key(KEY_ENTER)
	assert(s.day==day and w.credit and w.job<0 and w.supplied==[0])
	ui.close()
	assert(w.begin(c,1))
	w.tracks = w.initial(c,1)
	assert(w.workshop_move(1,5,w.tracks))
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_D)
	case_key(KEY_ENTER)
	assert(w.workshop_used and not w.call_workshop(c,6))
	var copy = reload_game(s).council.winter
	assert(copy.stage_swaps==w.stage_swaps and copy.pack()==w.pack())
	assert(copy.ids==w.crew_order(1,5,range(9)))
	ui.close()
	c.plans.double_stage = 0
	c.plans.stage_hub = 2
	c.plans.driver_badges = 8
	w.fit_stage(c)
	w.workshop_used = false
	w.tracks = w.crew_order(1,8,w.goal)
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_H)
	assert(ui.sheet.get_node("Workshop").selected==8)
	await shot("winter-stage-hub")
	case_key(KEY_ENTER)
	assert(w.job<0)
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Stage yard tests passed")
	quit()
