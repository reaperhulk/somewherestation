extends "res://tests/clock_reload.gd"

func survey():
	var different := 0
	var saved := 0
	var examples := []
	var maximum := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var o = c.outings
			c.plans.links = 7
			for host in 3:
				var targets := []
				for hub in range(-1,3):
					c.plans.stage_hub = hub
					o.prepare(c,host,o.RELAY)
					targets.append(o.target)
					if hub<0: continue
					var before: int = o.target
					var double := false
					while o.host>=0:
						var line: int = o.suggest(c)
						o.arrive(c,line,[])
						var guests: Array = o.roster.filter(func(r):return r.size()==3)
						if guests.size()==2:
							assert(line==hub and guests[0][2]==guests[1][2])
							double = true
					assert(o.gold[host])
					o.sponsor = -1
					if before<targets[0]: saved += 1
					maximum = maxi(maximum,targets[0]-before)
					if home==0 and hub==2 and double and before<targets[2] and examples.size()<2:
						examples.append([c.built,host,targets])
				for other in 2:
					if targets[1+other]!=targets[3]: different += 1
	print("Third road choices ",different," of 1152, faster ",saved," of 1728, best ",maximum," examples ",examples)
	assert(different>0 and saved>0)

func connected(first: int):
	var s = opening_trip(first)
	joint(s,first,1-first)
	s.council.plans.focus = first
	joint(s,first,2)
	return reload_game(s)

func shot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func run():
	if not render:
		if "--exhaustive" in OS.get_cmdline_user_args(): survey()
		for first in 2:
			for hub in [1-first,2]:
				var sample = connected(first)
				assert(Flags.last_road(sample))
				joint(sample,3-first-hub,hub)
				var plans = reload_game(sample).council.plans
				assert(plans.links==7 and plans.stage_hub==hub and not plans.double_stage)
				assert(not Flags.last_road(sample))
	var s = connected(0)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	assert(ui.chapter.bay_routes()==[5,7] and "Last road" in ui.chapter.bay_button.text)
	assert("Link the last two towns" in ui.instruction.text)
	assert("Cottonwood the large stage" in ui.chapter.trains[1].text)
	await capture("last-desk")
	if render:
		s.council.plans.partner = -1
		case_key(KEY_1,true)
		await shot("last-priority")
		case_key(KEY_ESCAPE)
		s.council.plans.partner = 0
	case_key(KEY_1,true)
	assert(ui.page=="spare_bay")
	await shot("last-road")
	case_key(KEY_ESCAPE)
	assert(not s.done and not game.moving)
	ui.chapter.bay_button.pressed.emit()
	case_key(KEY_1)
	var cab = game.driver
	assert(cab and cab.flags.second_bay and game.spare_car)
	await stop_at(cab,0)
	assert("Red Bluff lent a spare compartment for Stage road." in s.register.entries[0].notes)
	var partial = reload_game(s)
	assert(partial.council.plans.stage_hub<0 and not Flags.last_road(partial))
	await stop_at(cab,1)
	assert(cab.flags.hub==2 and s.stamps==[3,3,3])
	assert("Three roads" in cab.label.text and game.spare_car.count==2)
	await capture("last-hub")
	case_key(KEY_W)
	case_key(KEY_UP)
	for tick in 22: game._process(.05)
	await capture("last-wagon")
	case_key(KEY_ESCAPE)
	game._process(35.)
	assert(not ui.chapter.bay_button.visible)
	game.free()
	await process_frame
	s = finish_opening(reload_game(s),0,0)
	var c = s.council
	assert(c.plans.stage_hub==2)
	for line in [3,4,5]: assert(c.winter_crew(line))
	s.fair.opened = true
	c.built = [2,1,0,2,1,0,2,2,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	var joint_plan = ui.chapter.board.joint
	joint_plan.begin(ui)
	press("Road relay")
	assert(joint_plan.forecast.plans.stage_hub==2)
	ui.close()
	ui.open("excursions")
	case_key(KEY_C)
	await shot("last-coaches")
	var buttons = ui.sheet.find_children("*","Button",true,false)
	buttons[3*o.coach_options(c).find(o.RELAY)+2].pressed.emit()
	assert(o.host==2 and o.target==7)
	await shot("last-spring")
	ui.close()
	var double := false
	while o.host>=0:
		var line: int = o.suggest(c)
		dispatch(s,line)
		if o.roster.filter(func(r):return r.size()==3).size()==2:
			assert(o.stage_origin==2 and line==2)
			double = true
		var copy = reload_game(s).council
		assert(copy.outings.pack()==o.pack() and copy.plans.stage_hub==2)
	assert(double and o.gold[2] and o.best[2].size()==7)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Last road tests passed")
	quit()
