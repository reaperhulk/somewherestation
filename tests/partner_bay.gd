extends "res://tests/music_opening.gd"

func signed(a: int):
	var s = opening_trip(a) if a<2 else alternate(a)
	if a==2:
		var flags := Flags.new()
		flags.calls = Flags.offers(s,[1,0])
		assert(s.book_pair(1,0) and s.serve(2) and s.dispatch()>0 and flags.collect(s))
	assert(s.stamps==[1,1,1])
	s.council.plans.focus = a
	while s.stamps[a]<3:
		assert(s.book_pair(a,a) and s.serve(2) and s.dispatch()>0)
	assert(s.council.plans.partner==a)
	var unsigned = reload_game(s)
	unsigned.council.plans.partner = -1
	assert(not Flags.loan(unsigned))
	s = reload_game(s)
	assert(Flags.loan(s))
	return s

func verify_bay(a: int,f: int):
	var p := 3-a-f
	var s = signed(a)
	joint(s,p,f)
	assert(not Flags.loan(s) and s.council.plans.loan_from==f)
	s = finish_opening(reload_game(s),a,a)
	var c = s.council
	assert(c.plans.loan_from==f and c.plans.links==(1<<a))
	assert(c.winter_crew(5-a))
	var guide = c.plans.Guide.new()
	guide.town = a
	guide.target = p
	guide.route = [5-f]
	assert(guide.rehearsal(s).plans.loan_from==f)
	for line in 6:
		var gain: Array = c.yield_for(line)
		c.plans.loan_from = -1
		var base: Array = c.yield_for(line)
		c.plans.loan_from = f
		if line==5-f: base[f] += 2
		assert(gain==base)
	dispatch(s,5-f)
	assert(c.plans.loan_note(c) in s.register.entries.front().notes)
	assert(reload_game(s).council.plans.loan_from==f)

func compare_supplies():
	var changed := 0
	var different := 0
	var s = opening()
	s.celebrated = true
	var c = s.council
	var guide = c.plans.Guide.new()
	for a in 3:
		c.plans.partner = a
		c.plans.links = 1<<a
		for home in 3:
			guide.town = home
			for target in 3:
				if home==target: continue
				guide.target = target
				var routes := []
				for f in 3:
					if f==a: continue
					c.plans.loan_from = f
					guide.route = guide.suggest(s)
					assert(not guide.rehearsal(s).missing(target).max())
					routes.append(guide.route)
				if routes[0]!=routes[1]: changed += 1
				if routes[0].size()!=routes[1].size():
					different += 1
					print("Partner ",a," home ",home," target ",target," routes ",routes)
	print("Partner bay changed ",changed," of 18 first routes and ",different," lengths")
	assert(changed>0)

func run():
	if not render:
		compare_supplies()
		for a in 3:
			for f in 3:
				if f!=a: verify_bay(a,f)
		var triangle = connected(0)
		assert(Flags.last_road(triangle) and not Flags.loan(triangle))
		joint(triangle,1,2)
		assert(reload_game(triangle).council.plans.loan_from<0)
	var s = signed(0)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	assert(ui.chapter.bay_routes()==[5,7])
	case_key(KEY_1,true)
	assert(ui.page=="spare_bay")
	await shot("partner-bay")
	case_key(KEY_ESCAPE)
	assert(not s.done and not game.moving)
	case_key(KEY_1,true)
	case_key(KEY_2)
	var cab = game.driver
	assert(cab and cab.bay_local and cab.flags.second_bay)
	await stop_at(cab,0)
	var saved = reload_game(s)
	assert(saved.council.plans.loan_from<0 and Flags.unfinished(saved).size()==1)
	await stop_at(cab,1)
	assert(s.council.plans.loan_from==1)
	case_key(KEY_ESCAPE)
	game._process(35.)
	assert(not ui.chapter.bay_button.visible)
	ui.open("town_plans")
	await shot("partner-supplies")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Partner bay tests passed")
	quit()
