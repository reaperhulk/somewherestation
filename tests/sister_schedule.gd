extends "res://tests/early_services.gd"

const Schedule = preload("res://sister_schedule.gd")

func joined(line: int):
	var s = Service.new()
	var c = s.council
	var key: int = c.KEYS[line]
	var outside := 3-key/3-key%3
	for ticket in [0,4,8,key,key%3*3+key/3,4*outside]:
		assert(s.book_pair(ticket/3,ticket%3) and s.serve(2) and s.dispatch()>0)
		if s.level<2 and s.ready_to_build(): assert(s.improve())
	assert(s.level==2 and s.charter.sister_line(c)==line)
	return s

func audit():
	var panel = Schedule.new()
	var g = preload("res://home_guide.gd").new()
	g.today = true
	panel.guide = g
	var faster := 0
	var count := 0
	for line in range(3,6):
		var s = joined(line)
		for h in 3:
			if Schedule.Early.platform(s,line,h): continue
			g.town = h
			for t in 3:
				if h==t: continue
				g.target = t
				for cargo in [-1,0,1,2,3]:
					s.first_load = cargo
					var normal: int = panel.forecast(s,[]).path.size()
					for modes in [[0],[1],[0,1]]:
						var row := panel.forecast(s,modes)
						g.route = row.path
						g.orders = row.orders
						var result = g.rehearsal(s)
						assert(result.stock==row.stock and not result.missing(t).max())
						assert(s.council.home==-1 and row.path.size()<=normal)
						count += 1
						if row.path.size()<normal:
							faster += 1
							assert(row.orders)
	panel.free()
	print(faster," shorter plans of ",count)
	assert(faster>0)

func picture(title: String):
	await process_frame
	await process_frame
	await capture(title)
	assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func recover(s,expected: Array):
	var c = s.council
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.build_shop(2)
	game.refresh()
	case_key(KEY_1)
	var cab = game.driver
	for tick in 300:
		if not cab.junction: break
		game._process(.05)
	assert(cab.planned_bonus and cab.sister_pairs==1)
	finish(3)
	assert(c.stock==[1,1,0] and c.held_supply==2)
	assert(reload_game(s).council.held_supply==2 and c.morning==[1,4])
	assert("Collect on Canyon Mail" in ui.chapter.trains[1].text)
	var expired = reload_game(s)
	expired.level = 3
	expired.town_lamps = false
	expired.stamps = [3,3,3]
	expired.funds = 100
	assert(expired.improve() and expired.council.held_supply==-1)
	assert(Schedule.reserve(c,[1,1,0],[1,1,0],[1,4])==1)
	assert(Schedule.reserve(c,[1,1,0],[0,0,1],[1,4])==-1)
	case_key(KEY_1)
	finish(1)
	assert(c.held_supply==2)
	await capture("freight-held")
	case_key(KEY_1)
	cab = game.driver
	var seen := false
	for tick in 3800:
		if not game.driver: break
		if cab.junction:
			game._process(.05)
			continue
		if cab.booking.paused or (cab.trade and cab.trade.paused): case_key(KEY_ESCAPE)
		elif cab.second_leg and cab.waiting<=0.:
			if not seen and cab.target-cab.metres<21. and "Freight held" in cab.label.text:
				seen = true
				await capture("freight-call")
			if cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23: case_key(KEY_SPACE)
		game._process(1./30.)
	finish(4)
	assert(seen and c.stock==expected and c.held_supply==-1)
	assert(reload_game(s).council.held_supply==-1)
	assert(s.register.entries[0].notes.any(func(note): return note.begins_with("Freight collected")))
	c.held_supply = 3
	assert(reload_game(s).council.held_supply==-1)
	game.free()
	await process_frame

func run():
	audit()
	var s = joined(3)
	var c = s.council
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.build_shop(2)
	game.refresh()
	ui.open("council")
	press(c.NAMES[0])
	var g = ui.chapter.board.guide
	if g.target!=2: case_key(KEY_F)
	case_key(KEY_H)
	assert(g.route.size()==4)
	case_key(KEY_J)
	assert(ui.page=="sister_schedule")
	await picture("schedule-options")
	case_key(KEY_ESCAPE)
	assert(g.route.size()==4 and not g.orders)
	case_key(KEY_J)
	var panel = ui.sheet.get_node("SisterSchedule")
	var row = panel.rows[2]
	assert("On route" in row.recovery and "Extra trip" in panel.rows[1].recovery)
	assert(row.orders==[1,-1,-1] and row.miss.max() and row.held==2)
	case_key(KEY_3)
	assert(g.route==row.path and g.orders==row.orders and c.home==-1)
	await picture("schedule-preview")
	case_key(KEY_6)
	assert(g.orders==row.orders)
	case_key(KEY_1)
	case_key(KEY_Z)
	assert(g.orders==row.orders)
	press("Confirm permanent home")
	game.refresh()
	assert(c.morning==row.path and c.morning_orders==row.orders)
	var retry = reload_game(s)
	var copy = reload_game(s)
	assert(copy.council.morning_orders==row.orders)
	for bad in [[1],["1",-1,-1],[1,0,-1],[2,-1,-1]]:
		copy.council.morning_orders = bad
		assert(not reload_game(copy).council.morning_orders)
	case_key(KEY_2)
	assert(ui.page=="home_preview" and g.orders==row.orders)
	press("Save plan")
	case_key(KEY_1)
	var cab = game.driver
	for tick in 300:
		if not cab.junction: break
		game._process(.05)
	assert(not cab.junction and cab.sister_pairs==1)
	for tick in 3800:
		if not game.driver: break
		if cab.booking.paused or (cab.trade and cab.trade.paused): case_key(KEY_ESCAPE)
		elif cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23: case_key(KEY_SPACE)
		game._process(1./30.)
	finish(3)
	assert(c.stock==[1,1,1] and c.held_supply==-1)
	assert(c.morning==row.path.slice(1) and not c.morning_orders)
	for line in row.path.slice(1):
		case_key(KEY_1)
		finish(line)
	assert(not c.morning and not c.morning_orders and c.stock==row.stock)
	game.free()
	await process_frame
	await recover(retry,row.stock)
	DirAccess.remove_absolute(slot)
	print("Sister schedule tests passed")
	quit()
