extends "res://tests/town_plans.gd"

func survey():
	var checked := 0
	var blocked := 0
	var faster := 0
	var longest := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			c.water.served = [home]
			c.outings.sponsor = c.built[0]
			c.winter.supplied = [home,c.built[0],3-home-c.built[0]]
			c.shift.school.restore(c,7)
			var m = c.mail
			m.prepare(c,path%3)
			for lead in [-1,home,c.built[0]]:
				m.riders.first = lead
				var lengths := []
				for city in 3:
					for source in 3:
						if not m.meets[city]&(1<<source) or city not in m.signatures: continue
						var route: Array = m.parcels.find_route(m,city,source)
						if not route:
							if not blocked:
								var original: Array = m.pack().duplicate(true)
								assert(m.parcels.alternative(c,city,source).begins_with("Try "))
								assert(m.pack()==original)
							blocked += 1
							continue
						m.plan = route[0]
						var at: Array = m.trace(m.plan)
						assert(at and at.back()==m.END and m.plan.size()>=m.target)
						assert(lead<0 or m.riders.preview(m,at)==4)
						assert(m.wagon(at[route[1]-1])==city and m.plan[route[1]-1]==source)
						m.parcels.restore(m,route[1])
						assert(m.parcels.handoff==route[1])
						lengths.append(m.plan.size())
						longest = maxi(longest,m.plan.size())
						checked += 1
				if lengths.size()==2 and lengths[0]!=lengths[1]: faster += 1
	print("Blocked ",blocked," Routes ",checked," differing choices ",faster," longest ",longest)
	assert(checked==900 and blocked==126 and faster==210)

func run():
	if not render: survey()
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
	c.shift.school.restore(c,7)
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	c.winter.supplied = [2,0,1]
	c.outings.begin(c,1)
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	var m = c.mail
	for town in [0,1,2]:
		assert(not m.unlocked(c))
		c.water.prepare(c,town)
		while c.water.job>=0:
			var w = c.water
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	assert(m.unlocked(c))
	game.build_shop(4)
	game.refresh()
	m.prepare(c,0)
	ui.open("autumn_mail")
	case_key(KEY_P)
	case_key(KEY_1)
	case_key(KEY_F)
	assert(ui.page=="parcel_routes" and m.parcels.rows.size()==2)
	await capture("parcel-routes")
	case_key(KEY_ESCAPE)
	assert(ui.page=="autumn_mail" and m.plan==[0])
	case_key(KEY_F)
	case_key(KEY_1)
	var p = m.parcels
	assert(p.handoff>1 and m.trace(m.plan).back()==m.END)
	print("Route ",m.plan," at ",p.handoff)
	var saved = reload_game(s).council.mail
	assert(saved.parcels.handoff==p.handoff)
	saved.parcels.restore(saved,1)
	assert(not saved.parcels.handoff)
	case_key(KEY_Z)
	assert(p.handoff)
	press("Clear")
	assert(not p.handoff)
	case_key(KEY_F)
	case_key(KEY_1)
	await capture("parcel-handoff")
	assert(ui.sheet.get_parent().size.y<=720)
	var n: int = p.handoff
	case_key(KEY_C)
	for tick in 8000:
		if not c.dispatcher.banner and game.driver and not game.driver.junction: break
		game._process(.06)
	assert(game.driver and game.driver.wagon_trip==[1,0,0] and m.runs==n and not p.handoff)
	case_key(KEY_K)
	var view = game.driver.spring_view
	for i in view.order: case_key(KEY_1+i)
	case_key(KEY_K)
	case_key(KEY_ESCAPE)
	for tick in 3000:
		if not game.moving: break
		game._process(.06)
	assert(m.contracts[1]==0)
	if m.plan:
		ui.open("autumn_mail")
		case_key(KEY_C)
		for tick in 8000:
			if not c.dispatcher.banner: break
			game._process(.06)
	assert(m.job<0 and reload_game(s).council.mail.contracts==m.contracts)
	DirAccess.remove_absolute(slot)
	if render:
		for frame in 12: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Parcel routes tests passed")
	quit()
