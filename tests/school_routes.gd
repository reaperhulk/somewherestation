extends "res://tests/school_parcels.gd"

func compare():
	var cases := 0
	var saved := 0
	for home in 3:
		for split in 7:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+int(i>=split))%3)
				if i%2: c.built.append(home)
			if split%2: c.Contract.restore(c,[home,(home+1)%3,2])
			var m = c.markets
			m.prepare(c)
			var f = m.comparison
			for warehouse in 3:
				var row := []
				for day in 6:
					var costs: Array = f.minimums(m,day,warehouse)
					for source in 3:
						assert(costs[source]==m.search(day,warehouse,m.opening,source)[0])
						cases += 1
					row.append(costs)
				f.costs.append(row)
				var regular: Array = f.totals(m,warehouse)
				for i in 9:
					if regular!=f.totals(m,warehouse,1<<i): saved += 1
	print("School comparisons ",cases," warehouse forecasts changed ",saved)
	assert(saved>0)

func verify_roads():
	var shown := 0
	var exhaustive := "--exhaustive" in OS.get_cmdline_user_args()
	for home in 3:
		for path in (range(64) if exhaustive else [31]):
			var c:=preload("res://valley_council.gd").new()
			c.home=home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2:c.built.append(home)
			for links in [3,5,6,1,2,4]:
				c.plans.links=links
				c.plans.double_stage=links if links in [1,2,4] else 0
				c.outings.sponsor=path%3
				var m=c.markets
				var expected:=0
				for school in 3:
					if school==home or school not in c.built:continue
					for source in 3:
						if c.plans.linked(source,school) or (school==c.outings.stage(c) and source==c.outings.terminal(c)):
							expected|=1<<(school*3+source)
				var sample := preload("res://excursions.gd").new()
				sample.sponsor = c.outings.sponsor
				for offer in m.comparison.find_roads(c):
					assert(offer.bit&expected)
					expected ^= offer.bit
					shown += 1
					sample.prepare(c,offer.host,offer.coach)
					var bit := 0
					for line in offer.steps:
						var seats: Array = sample.riders(c,sample.at,line)
						assert(seats and not bit)
						bit = sample.road_bit(c,sample.at,line,seats)
						sample.at = sample.step(sample.at,seats)
					assert(bit==offer.bit)
					assert(offer.steps.size()+sample.distance(c,sample.at)-sample.target==offer.extra)
				assert(not expected)
	print("School transfer drafts replayed ",shown)

func run():
	if not render:
		verify_roads()
		compare()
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
	c.built = [1,1,0,2,2,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	c.winter.supplied = [2,0,1]
	var o = c.outings
	for town in 3:
		o.begin(c,town)
		while o.host>=0: dispatch(s,o.suggest(c))
	finish_seasons(s)
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	for i in 6:
		c.coach.begin(c,i)
		c.coach.record(c.coach.par)
	c.coach.begin(c,-1)
	game.build_shop(4)
	game.refresh()
	var m = c.markets
	var f = m.comparison
	var day: int = s.day
	ui.open("market_days")
	await shot("school-warehouse")
	c.plans.links = 6
	case_key(KEY_S)
	assert(f.offers.size()==3)
	case_key(KEY_3)
	await shot("school-options")
	case_key(KEY_ESCAPE)
	c.plans.links = 0
	case_key(KEY_S)
	assert(ui.page=="school_routes" and f.offers.size()==1)
	assert(f.offers[0].bit==128 and f.totals(m,2)[3]==10 and f.totals(m,2,128)[3]==9)
	await shot("school-totals")
	case_key(KEY_1)
	await shot("school-proposal")
	assert(m.supplier<0 and f.selected==0 and not m.school_routes and o.host<0 and s.day==day)
	case_key(KEY_ESCAPE)
	assert(ui.page=="market_days" and m.supplier<0)
	press("S    Schools")
	assert(f.selected<0)
	case_key(KEY_1)
	case_key(KEY_P)
	assert(ui.page=="spring_plan" and o.host>=0 and o.plan.steps==f.offers[0].steps)
	assert(reload_game(s).council.outings.plan.steps==o.plan.steps)
	await shot("school-draft")
	ui.close()
	while o.plan.steps: dispatch(s,o.plan.steps.front())
	assert(m.school_routes==128 and m.supplier<0)
	while o.host>=0: dispatch(s,o.suggest(c))
	game.refresh()
	ui.open("market_days")
	case_key(KEY_3)
	assert(m.supplier==2)
	case_key(KEY_S)
	assert(ui.page=="school_routes" and not f.offers and f.totals(m,2)[3]==9)
	await shot("school-accepted")
	case_key(KEY_ESCAPE)
	case_key(KEY_4)
	assert(m.job==3 and m.search(3,2,m.state,2)[0]==9)
	assert(reload_game(s).council.markets.school_routes==128)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("School routes tests passed")
	quit()
