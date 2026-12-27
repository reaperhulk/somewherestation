extends "res://tests/yard_timetable.gd"

const Builders = preload("res://builders_train.gd")

func compare_crews():
	var tables := {}
	var improved := 0
	var different := 0
	var checked := 0
	for path in 64:
		var c = preload("res://valley_council.gd").new()
		c.home = 0
		for i in 6:
			c.built.append(1+((path>>i)&1))
			if i%2: c.built.append(0)
		for stage in 3:
			var pair := Builders.stops(0,c.built[stage*3],c.built[stage*3+1])
			var key := [c.built.count(1),stage]
			if not tables.has(key):
				var yard = c.winter
				yard.supplied = [0,1,2].slice(0,stage)
				yard.prepare(c)
				tables[key] = yard
				c.winter = yard.get_script().new()
			var w = tables[key]
			w.job = stage
			w.tracks = w.initial(c,stage)
			w.builders = []
			var ordinary: int = w.workshop_route(c.built[0]).moves
			var best := []
			for front in pair:
				w.builders = Builders.route(c,stage,front)
				assert(w.builders.front()==front and w.builders.back()!=front)
				var moved: Array = w.crew_order(0,w.BUILDERS,range(9))
				assert(moved!=range(9) and w.crew_order(0,w.BUILDERS,moved)==range(9))
				var result: Dictionary = w.workshop_route(c.built[0])
				assert(result.moves<=ordinary)
				best.append(result.moves)
			checked += 1
			if best.min()<ordinary: improved += 1
			if best[0]!=best[1]: different += 1
	print("Builders, cases ",checked," improved ",improved," different ",different)
	assert(different>0 and improved>0)

func charter(leg: int,twin: bool):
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
	assert(c.found(s,0))
	if not render and leg<0:
		c.built = [1,2,0,1,2,0,1]
		c.yard.host = 1
		ui.open("council")
		await shot("late-council")
		case_key(KEY_B)
		await shot("late-plans")
		c.yard.host = -1
	c.built = [1]
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	case_key(KEY_B)
	assert(ui.page=="builders_train")
	if not twin and leg==0: await shot("builders-compare")
	case_key(KEY_1 if twin else KEY_2)
	var town := 1 if twin else 2
	assert(ui.page=="council" and c.goal()==town)
	c.stock = c.price(town)
	assert(c.invest(s,town,null if twin else solve(town,0)))
	ui.open("council")
	if not twin and leg==0: await shot("builders-council")
	case_key(KEY_B)
	if not twin and leg==0: await shot("builders-route")
	var pair := Builders.stops(0,1,town)
	var load: Array = c.yield_for(c.orders.corridor(c,pair[0],pair[1]))
	case_key(KEY_B)
	var cab = game.driver
	assert(cab and cab.school and cab.selected==2)
	var called := false
	for tick in 3500:
		game._process(.035)
		if not game.driver: break
		if cab.junction or cab.waiting>0.: continue
		if int(cab.second_leg)==leg and not called and cab.speed>1. and game.whistle_ready():
			case_key(KEY_X)
			called = true
		var gap: float = cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)
		if gap<=.16 and cab.lever!=2:
			if not twin and leg==0 and not cab.second_leg: await capture("builders-call")
			case_key(KEY_SPACE)
	for tick in 600:
		if not game.moving: break
		game._process(.04)
	assert(not game.driver and not game.moving)
	var front: int = pair[leg] if leg>=0 else -1
	assert(c.builders==[front,-1,-1])
	# Both stops hit gold even if the player skips the recruitment whistle.
	if not twin:
		assert(c.winter.sister_line==5)
		load[1] += 2
		load[2] += 2
	if leg>=0: load[front] += Builders.amount(c,front)
	assert(c.stock==load and reload_game(s).council.builders==c.builders)
	assert(Builders.open_run(c)==(leg<0))
	if leg==0 and not twin:
		c.built.append_array([0,2,1,0,1,2,0])
		c.tour.prepare(c)
		while not c.finished(): dispatch(s,c.tour.recommended())
		var w = c.winter
		assert(w.begin(c,0) and w.builders==[2,1])
		ui.open("winter")
		var board = await timetable()
		assert(board.positions.back()==w.goal)
		ui.open("winter")
		case_key(KEY_R)
		case_key(KEY_B)
		var panel = ui.sheet.get_node("Workshop")
		assert(panel.selected==w.BUILDERS)
		var after: Array = panel.at.duplicate()
		var tags: Array = panel.tags[1].duplicate()
		await shot("builders-winter")
		case_key(KEY_ENTER)
		assert(w.workshop_used and w.tracks==after and w.ids==tags)
		var saved = reload_game(s).council
		assert(saved.winter.builders==[2,1] and saved.winter.ids==tags and saved.winter.workshop_used)
		assert(not saved.winter.call_workshop(saved,w.BUILDERS))
		if not render:
			w.workshop_used = false
			w.store_slots = [0,4,2]
			w.pact_partner = 1
			c.plans.stage_hub = 0
			c.plans.express_from = 1
			c.plans.express_to = 2
			c.plans.driver_badges = 36
			w.fit_stage(c)
			ui.open("winter_workshop")
			await shot("full-workshop")
			c.plans.stage_hub = -1
			c.plans.express_from = -1
			c.plans.express_to = -1
			c.plans.driver_badges = 0
		ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	if render:
		for frame in 5: await RenderingServer.frame_post_draw
	await process_frame

func run():
	if not render: compare_crews()
	await charter(0,false)
	if not render:
		await charter(1,true)
		await charter(-1,false)
	DirAccess.remove_absolute(slot)
	print("Builders train tests passed")
	quit()
