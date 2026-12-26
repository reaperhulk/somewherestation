extends "res://tests/home_guide.gd"

var jobs := {}

func railway(s,home: int,path: int,help: bool,pacts := true,exchanges := true) -> int:
	var c = s.council.get_script().new()
	c.home = home
	var trips := 0
	for i in 9:
		var town := home if i%3==2 else (home+1+((path>>(i-i/3))&1))%3
		c.prioritize(town)
		var supplier := -1
		while c.missing(town).max():
			if help:
				supplier = c.Bids.offer(c,town) if pacts else c.Bids.local_offer(c,town,c.missing(town))
				if not exchanges and supplier>=c.Bids.EXCHANGE:
					var cost: Array = c.Bids.bill(c,town,c.Bids.PACT,1)
					supplier = c.Bids.PACT if cost and not c.Bids.need(c,cost).max() else c.Bids.local_offer(c,town,c.missing(town))
				if supplier>=0: break
			c.arrive(s,c.LINES[c.suggestions(s).front()],[])
			trips += 1
			assert(trips<90)
		var units: int = 1 if supplier==c.Bids.PACT else c.missing(town).max()
		var before: Array = c.stock.duplicate()
		var key := [town,c.built.count(town)/2]
		if not jobs.has(key): jobs[key] = solve(town,key[1])
		var job = jobs[key] if c.needs_job(town) else null
		assert(not c.invest(s,town,job,town,c.built.count(town)+1))
		assert(not c.invest(s,town,job,0,-1))
		assert(before==c.stock)
		var cost: Array = c.Bids.bill(c,town,supplier,units)
		var forecast: String = c.Bids.next_work(c,cost)
		assert(c.invest(s,town,job,supplier,units))
		if i<8: assert(forecast==c.name_for(c.goal())+"    •    "+c.quantities(c.missing(c.goal())))
		else: assert(forecast=="")
		for k in 3: assert(c.stock[k]==before[k]-cost[k] and c.stock[k]>=0)
	return trips

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	if not render:
		var savings := []
		var difference := []
		var swaps := []
		for home in 3:
			for path in 64:
				var trips := railway(s,home,path,true)
				savings.append(railway(s,home,path,false)-trips)
				var prior := railway(s,home,path,true,true,false)
				swaps.append(prior-trips)
				difference.append(railway(s,home,path,true,false)-prior)
		print("Exchange alone ",swaps.min()," to ",swaps.max()," changed ",192-swaps.count(0))
		assert(swaps.max()>0)
		print("Pact alone ",difference.min()," to ",difference.max()," changed ",192-difference.count(0))
		assert(difference.max()>0)
		print("Council supply trips saved with first affordable offer across 192 paths ",savings.min()," to ",savings.max()," changed ",192-savings.count(0))
		assert(savings.max()>0)
	var c = s.council
	assert(c.found(s,1))
	game.build_shop(4)
	ui.chapter.enabled = true
	c.built = [0]
	c.prioritize(2)
	c.stock = c.price(2)
	assert(not c.Bids.bill(c,2,3,1))
	game.refresh()
	ui.open("council")
	await capture("pact-choice")
	fits()
	for second in [0,2]:
		c.report = ""
		c.built = [0,second]
		c.prioritize(1)
		assert(c.price(1)==[5,6,4])
		c.stock = [7,5,3] if not second else [6,4,5]
		assert(c.Bids.bill(c,1,3,1)==c.stock)
		assert(not c.Bids.bill(c,1,3,2))
		game.refresh()
		ui.open("council")
		press("Neighbours")
		var pact = ui.chapter.board.bids
		assert(pact.source==3 and pact.units==1)
		await capture("pact-guild" if not second else "pact-coop")
		fits()
		case_key(KEY_4)
		assert(pact.source==-1)
		case_key(KEY_4)
		assert(pact.source==3)
		press(ui.chapter.board.job.TITLES[1])
		assert(ui.chapter.board.job.supplier==3)
		press("Later")
		assert(c.stock==c.Bids.bill(c,1,3,1))
		assert(c.invest(s,1,solve(1,0),3,1) and c.stock==[0,0,0])
	c.report = ""
	c.built = [0,0,1]
	c.prioritize(2)
	c.sites = [0,0,1,2,0,1,0,2,1]
	c.stock = c.Bids.bill(c,2,0,2)
	c.stock[1] += 3
	assert(c.Bids.next_work(c,c.Bids.bill(c,2,0,2)).begins_with("Steel viaduct"))
	var before: Array = c.stock.duplicate()
	ui.close()
	game.refresh()
	assert(ui.chapter.keys[0]==-10 and ui.chapter.keys[1] in range(6))
	await capture("bids-depot")
	case_key(KEY_1)
	var b = ui.chapter.board.bids
	assert(ui.page=="works_bids" and b.source==0 and b.units==2)
	await capture("bids-jacks")
	fits()
	case_key(KEY_3)
	assert(b.source==0 and b.units==2)
	case_key(KEY_X)
	assert(b.source==-1 and b.units==0)
	case_key(KEY_2)
	assert(b.source==1 and b.units==1)
	await capture("bids-orchard")
	case_key(KEY_ESCAPE)
	assert(ui.page=="council" and c.stock==before)
	await capture("bids-council")
	fits()
	press("Neighbours")
	press("Set the playbill")
	var job = ui.chapter.board.job
	assert(job.supplier==0 and job.trades==2)
	press("Later")
	assert(c.stock==before and not c.invest(s,2,null,0,2))
	press("Neighbours")
	press("Set the playbill")
	for turn in 12:
		if job.solved(): break
		for step in job.hint(): case_key(KEY_1+step)
	press("Build Hiring hall")
	assert(c.built==[0,0,1,2] and c.stock==[0,3,0])
	c.prioritize(2)
	c.stock = c.Bids.bill(c,2,2,1)
	ui.open("council")
	press("Neighbours")
	assert(b.source==2 and b.units==1)
	await capture("bids-harvest")
	press("Build Traveling stage")
	assert(c.built==[0,0,1,2,2] and c.stock==[0,0,0])
	assert(s.save_game(slot,1)==OK)
	var copy := Service.new()
	assert(copy.try_restore(slot)==1 and copy.council.pack()==c.pack())
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.4).timeout
	print("Works bids tests passed")
	quit()
