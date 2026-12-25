extends "res://tests/town_plans.gd"

func audit():
	var tables := {}
	var saved := []
	var changed := 0
	var total := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var key := [c.built.count(0),c.built.count(1)]
			if not tables.has(key):
				c.winter.prepare(c)
				tables[key] = c.winter
			var j = preload("res://joint_service.gd").new()
			j.forecast = c.get_script().new()
			j.forecast.built = c.built.duplicate()
			j.forecast.home = home
			j.forecast.winter = tables[key]
			var choices := {}
			for route in c.outings.routes(c):
				j.compare(c,route)
				assert(j.offers.size()==9)
				for item in j.offers:
					var at: Array = j.forecast.winter.initial(c,item.town)
					var o = c.outings
					o.prepare(c,item.host,route)
					var n := 0
					for line in item.plan:
						at = j.forecast.winter.step(at,line)
						var seats: Array = o.riders(c,o.at,line)
						if seats and not item.held&(1<<n):
							assert(o.names(o.at,seats)==item.riders[n])
						if not item.held&(1<<n): o.arrive(c,line,[])
						n += 1
					assert(at==j.forecast.winter.goal and n==5)
					assert(o.history.size()==item.shared and item.shared+item.left==o.target)
					assert(item.total==5+item.left and item.left==o.distance(c,o.at))
					choices[item.total] = true
					saved.append(item.shared)
					total += 1
					o.host = -1
			if choices.size()>1: changed += 1
	print("Joint forecasts ",total," trips saved ",saved.min()," to ",saved.max()," paths with different costs ",changed)
	assert(total==4644 and changed>0)

func run():
	if not render: audit()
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
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var j = ui.chapter.board.joint
	var w = c.winter
	var o = c.outings
	ui.open("council")
	await capture("pair-council")
	press("Pair winter")
	await capture("pair-table")
	assert(ui.page=="joint_service" and j.offers.size()==9)
	press("Extra coach    /    Valley Limited")
	await capture("pair-extra")
	var index: int = j.offers.find_custom(func(item): return item.town==2 and item.host==1)
	var pick: Dictionary = j.offers[index]
	j.inspect(ui,index)
	await capture("pair-choice")
	press("Show timetable")
	await capture("pair-preview")
	case_key(KEY_ESCAPE)
	assert(j.chosen<0 and ui.page=="joint_service")
	case_key(KEY_ESCAPE)
	assert(ui.page=="council" and w.job<0 and o.host<0 and o.sponsor<0 and not w.plan)
	ui.close()
	case_key(KEY_2)
	assert(ui.page=="joint_service" and j.route==-1)
	press("Extra coach    /    Valley Limited")
	j.inspect(ui,index)
	press("Plan it myself")
	assert(ui.page=="winter" and not w.plan and w.job==2 and o.host==1 and o.charter==3 and not j.forecast)
	ui.open("council")
	press("Pair winter")
	assert(j.offers.size()==1)
	j.inspect(ui,0)
	press("Show timetable")
	press("Use this timetable")
	assert(ui.page=="winter" and w.plan==pick.plan and w.held==pick.held and o.charter==3)
	assert(not j.available(c) and w.preview()==w.goal)
	await capture("pair-yard")
	ui.close()
	for town in [2,0,1]:
		if w.job<0:
			game.refresh()
			ui.open("council")
			press("Pair winter")
			index = j.offers.find_custom(func(item): return item.town==town)
			assert(index>=0)
			pick = j.offers[index]
			j.inspect(ui,index)
			press("Show timetable")
			await capture("pair-next-%d"%town)
			press("Use this timetable")
			ui.close()
		assert(c.season_title().contains(w.TARGETS[town]))
		while w.plan:
			var copy = reload_game(s).council
			assert(copy.winter.pack()==w.pack() and copy.outings.pack()==o.pack())
			dispatch(s,w.plan.front())
		assert(w.supplied.back()==town and w.job<0)
		if o.host>=0: assert(o.distance(c,o.at)==pick.left)
		else: assert(o.gold[pick.host] and pick.left==0)
	assert(not j.available(c))
	while o.host>=0: dispatch(s,o.suggest(c))
	game.refresh()
	assert(c.water.available(c) and ui.chapter.keys.front()==-7 and "Summer" in c.season_title())
	DirAccess.remove_absolute(slot)
	if render: await process_frame
	game.free()
	await create_timer(.35).timeout
	print("Joint service tests passed")
	quit()
