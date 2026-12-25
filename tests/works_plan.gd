extends "res://tests/home_guide.gd"

func sweep(s):
	var planner := preload("res://works_plan.gd").new()
	var totals := {}
	var rounds := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			planner.base = home
			planner.draft = []
			planner.fill(1)
			for i in 6:
				if path&(1<<i): planner.draft[planner.SITES[i]] = (home+2)%3
			c.prioritize(planner.draft[0])
			c.restore_sites(planner.draft)
			var forecast = planner.forecast(c)
			assert(not c.tour.queues[0])
			for i in 9:
				var town: int = planner.draft[i]
				assert(c.goal()==town and c.sites==planner.draft)
				c.stock = c.price(town)
				assert(c.invest(s,town,solve(town,c.built.count(town)/2) if c.needs_job(town) else null))
			assert(not c.sites and c.built==planner.draft)
			c.tour.prepare(c)
			assert(c.tour.queues==forecast.tour.queues)
			var left: int = forecast.tour.remaining([0,0])
			totals[left] = totals.get(left,0)+1
			while not c.finished():
				c.arrive(s,c.LINES[c.tour.recommended()],[])
				left -= 1
				assert(left>=0)
			assert(left==0)
			rounds += 1
			# Reforecast a partially built road with a post clock and a
			# workplace order which takes precedence over that clock.
			var mid := preload("res://valley_council.gd").new()
			mid.home = home
			mid.built = planner.draft.slice(0,3)
			mid.plans.partner = home
			mid.plans.host = mid.built[0]
			mid.orders.sent[home] = [3-home-mid.plans.host]
			var revised = planner.forecast(mid)
			assert(not mid.tour.queues[0] and mid.tour.linked==[0,0,0])
			for i in range(3,9):
				var site: int = planner.draft[i]
				mid.stock = mid.price(site)
				assert(mid.invest(s,site,solve(site,mid.built.count(site)/2) if mid.needs_job(site) else null))
			mid.tour.prepare(mid)
			assert(mid.tour.queues==revised.tour.queues)
			assert(mid.tour.remaining([0,0])==revised.tour.remaining([0,0]))
	print("Forecasts matched ",rounds," tours ",totals)

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	if not render: sweep(s)
	game.build_shop(4)
	ui.chapter.enabled = true
	game.refresh()
	var c = s.council
	var g = ui.chapter.board.guide
	var p = ui.chapter.board.planner
	ui.open("council")
	press("Red Bluff")
	case_key(KEY_H)
	press("Nine works")
	assert(ui.page=="works_plan" and c.home<0)
	case_key(KEY_R)
	assert(p.draft==[2,2,0,2,2,0,2,2,0])
	await capture("plan-stage")
	fits()
	case_key(KEY_ESCAPE)
	assert(ui.page=="home_preview" and not g.sites and g.route)
	press("Nine works")
	case_key(KEY_B)
	await capture("plan-balanced")
	fits()
	case_key(KEY_1)
	press("Keep for practice")
	assert(g.target==2 and not g.route and c.home<0)
	case_key(KEY_H)
	press("Confirm permanent home")
	assert(c.goal()==2 and c.sites==[2,2,0,1,2,0,1,2,0] and c.opening)
	ui.open("council")
	press("Edit nine works")
	case_key(KEY_L)
	press("Save building order")
	assert(c.goal()==1 and not c.opening)
	ui.close()
	c.stock = c.price(1)
	assert(c.invest(s,1,solve(1,0)))
	c.orders.sent[1] = [0]
	c.prioritize(2)
	assert(c.sites==[1,2,0,1,1,0,1,1,0])
	ui.open("council")
	press("Edit nine works")
	case_key(KEY_1)
	assert(p.draft==c.sites)
	case_key(KEY_B)
	assert(p.draft.count(2)==3 and p.draft.count(1)==3)
	case_key(KEY_R)
	assert(p.draft[0]==1 and c.sites[3]==1)
	await capture("plan-progress")
	fits()
	press("Save building order")
	ui.close()
	assert(s.save_game(slot,1)==OK)
	var resume := Service.new()
	assert(resume.try_restore(slot)==1 and resume.council.sites==c.sites)
	assert(resume.council.goal()==2)
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	for bad in [[2,2,0,2,2,0,2,2,0],[1,1,0,2,2,0,2,2,0],[1,2,0,2,2,1,2,2,0],[1,2,0,2,2,0,2,"2",0],[],false]:
		data.set_value("station","works_plan",bad)
		assert(data.save(slot)==OK)
		var restored := Service.new()
		assert(restored.try_restore(slot)==1 and not restored.council.sites and restored.council.built==[1])
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Works plan tests passed")
	quit()
