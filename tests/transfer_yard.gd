extends "res://tests/town_plans.gd"

func sweep():
	var faster := 0
	var changes := 0
	var count := 0
	var saved := 0
	var solo := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			c.tour.prepare(c)
			var plain: int = c.tour.remaining([0,0])
			var lengths := []
			for town in 3:
				if town not in c.built: continue
				c.yard.host = town
				var t = preload("res://closing_tour.gd").new()
				t.prepare(c)
				var n: int = t.remaining([0,0])
				assert(n<=plain)
				count += 1
				if n<plain: faster += 1
				saved = maxi(saved,plain-n)
				lengths.append(n)
				for i in 10:
					for j in 10:
						var at := [i,j]
						if not t.transfer(at): continue
						var after: Array = t.advance(at,t.next(at,0))
						assert(after.slice(0,2)==[i+1,j+1])
						if after!=[9,9]: assert(t.left(after)==t.tickets-1)
						assert(t.advance(at,t.next(at,1))==[i,j+1])
				# Only count actual positions reached by the dispatcher search.
				for key in t.costs.keys():
					var at := [key/10%10,key%10,t.tickets-key/100]
					if t.transfer(at) and t.recommended(at)==t.next(at,1): solo += 1
				while t.cursor!=[9,9]: assert(t.arrive(c,t.recommended()))
				assert(t.runs.size()==n and t.replay(t.record)==[9,9])
			if lengths.min()!=lengths.max(): changes += 1
	print("Yards ",count,", shorter ",faster,", host changes optimum ",changes,"/192, saves up to ",saved,", solo preferred ",solo)
	assert(faster>0 and changes>0 and solo>0)

func run():
	if not render: sweep()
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
	var y = c.yard
	assert(not y.buy(s,1))
	c.built = [1,1,0]
	c.sites = [1,1,0,1,1,0,2,1,0]
	c.focus = 1
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	await capture("junction-council")
	if render: await process_frame
	press("Transfer yard")
	assert(not y.buy(s,2))
	s.funds += 200
	game.refresh()
	var funds: int = s.funds
	s.funds = 0
	assert(not y.buy(s,1))
	s.funds = funds
	press("Red Bluff")
	assert(y.host<0 and s.funds==funds)
	press("Cottonwood")
	await capture("junction-price")
	if render: await process_frame
	var expected: Array = y.forecast(c,1)
	press("Build permanently")
	assert(s.funds==funds-140 and y.host==1 and not y.buy(s,0))
	press("Valley Limited")
	assert(game.driver)
	case_key(KEY_ESCAPE)
	for tick in 1600:
		if not game.driver and not game.moving: break
		game._process(.05)
	assert(y.origin==0)
	dispatch(s,2)
	assert(y.origin==0 and not y.collects(c,3) and y.collects(c,5) and y.collects(c,1))
	var restored = reload_game(s).council
	assert(restored.yard.host==1 and restored.yard.origin==0 and restored.yield_for(5)==c.yield_for(5))
	game.refresh()
	ui.open("council")
	press("Cottonwood yard")
	await capture("junction-waiting")
	if render: await process_frame
	ui.close()
	dispatch(s,5)
	assert(y.origin==2 and s.register.entries[0].notes.any(func(n): return "2 iron from Red Bluff" in n))
	dispatch(s,1)
	assert(y.origin<0)
	dispatch(s,3)
	c.stock = [60,60,60]
	for i in range(3,9):
		var town: int = c.sites[i]
		var job = solve(town,c.built.count(town)/2) if c.needs_job(town) else null
		assert(c.invest(s,town,job))
	assert(y.origin<0)
	var t = c.tour
	t.prepare(c)
	assert(t.remaining([0,0])==expected[1])
	while not t.transfer(t.cursor) and not c.finished(): dispatch(s,t.recommended())
	assert(t.transfer(t.cursor))
	game.refresh()
	ui.open("council")
	var at: Array = t.cursor.duplicate()
	case_key(KEY_1)
	var board = ui.sheet.get_node("TourBoard")
	assert(board.numbers[0][at[0]]==1 and board.numbers[1][at[1]]==1)
	case_key(KEY_Z)
	case_key(KEY_2)
	assert(board.at==[at[0],at[1]+1])
	case_key(KEY_Z)
	await capture("junction-tour")
	if render: await process_frame
	case_key(KEY_1)
	var resumed = reload_game(s).council
	assert(resumed.tour.plan==t.plan and resumed.tour.cursor==at and resumed.tour.transfer(at))
	ui.close()
	dispatch(s,t.plan.front())
	assert(t.cursor.slice(0,2)==[at[0]+1,at[1]+1] and t.left(t.cursor)==t.tickets-1)
	var midway = reload_game(s).council
	assert(midway.tour.cursor==t.cursor and midway.tour.left(t.cursor)==1)
	while not c.finished(): dispatch(s,t.recommended())
	assert(reload_game(s).council.tour.record==t.record)
	# A different railway where a premature transfer costs a departure.
	c.built = [1,1,0,2,2,0,2,2,0]
	y.host = 0
	c.tour = preload("res://closing_tour.gd").new()
	t = c.tour
	for line in [1,2,3,2]: assert(t.arrive(c,line))
	assert(t.transfer(t.cursor) and t.left(t.cursor)==1 and t.recommended()==4)
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	press("Ask the dispatcher")
	await capture("junction-solo")
	if render: await process_frame
	case_key(KEY_1)
	var spent: Array = ui.sheet.get_node("TourBoard").at.duplicate()
	assert(not t.left(spent))
	case_key(KEY_Z)
	case_key(KEY_2)
	var held: Array = ui.sheet.get_node("TourBoard").at.duplicate()
	assert(t.left(held)==1 and t.remaining(held)<t.remaining(spent))
	ui.close()
	if render: await process_frame
	DirAccess.remove_absolute(slot)
	# Let short single-view Vulkan runs reach the same frame count as the gallery.
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Transfer yard tests passed")
	quit()
