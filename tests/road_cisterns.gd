extends "res://tests/express_stage.gd"

func supply():
	var s = connected(0)
	joint(s,1,2)
	s = finish_opening(reload_game(s),0,0)
	var c = s.council
	c.built = [1,1,0,2,2,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	c.winter.supplied = [2,0,1]
	c.outings.begin(c,1)
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	var w = c.water
	for i in [1,2,0]:
		w.prepare(c,i)
		while w.job>=0:
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	return reload_game(s)

func audit():
	var totals := []
	var improved := 0
	var jobs := 0
	var varied := 0
	var distinct := 0
	var cache := {}
	for home in 3:
		for path in 64:
			if "--exhaustive" not in OS.get_cmdline_user_args() and path not in [0,9,63]: continue
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var w = c.water
			var p = c.plans
			for first in 3:
				w.served = [first,(first+1)%3,(first+2)%3]
				var layouts := []
				for network in [[4,0,-1,0,1],[2,0,-1,0,2],[4,0,-1,1,0],[1,0,-1,1,2],[1,1,-1,-1,-1],[2,2,-1,-1,-1],[4,4,-1,-1,-1],[7,0,0,-1,-1],[7,0,1,-1,-1],[7,0,2,-1,-1],[6,0,-1,-1,-1],[5,0,-1,-1,-1],[4,0,-1,-1,-1],[1,0,-1,-1,-1],[2,0,-1,-1,-1]]:
					p.links = network[0]
					p.double_stage = network[1]
					p.stage_hub = network[2]
					p.express_from = network[3]
					p.express_to = network[4]
					var key := [c.built.count(0),c.built.count(1),c.built[0],c.built[1],first,network]
					if not cache.has(key):
						w.prior = w.served.duplicate()
						w.fit_pump(c)
						w.set_limits(c)
						w.wells.fit(c)
						var paths: Dictionary = w.search(w.START)
						var plain: Dictionary = w.search(w.START,[],false)
						var total := 0
						var changes := 0
						var goals := []
						for site in 3:
							w.wells.assign(w,site,paths,plain)
							assert(w.target==paths[w.goal][0] and w.goal.min()>=0)
							if not plain.has(w.goal) or plain[w.goal][0]>w.target: changes += 1
							total += w.target
							goals.append(w.goal)
						cache[key] = [total,changes,goals]
					var result: Array = cache[key]
					if result[2][0]!=result[2][1] and result[2][1]!=result[2][2] and result[2][0]!=result[2][2]: distinct += 1
					if result[2] not in layouts: layouts.append(result[2])
					jobs += 3
					improved += result[1]
					totals.append(result[0])
				if layouts.size()>1: varied += 1
	assert(distinct==totals.size() and improved==jobs and varied==totals.size()/15)
	print("Water roads ",jobs," jobs ",improved," benefit, ",totals.min()," to ",totals.max()," trains. Different orders ",distinct," of ",totals.size()," varied ",varied)

func split_checks():
	var c := preload("res://valley_council.gd").new()
	var w = c.water
	w.served = [1,2,0]
	c.plans.links = 4
	c.plans.express_from = 0
	c.plans.express_to = 1
	for amount in [1,2]:
		c.built = [1,1,2,1,0,2,1,1,2]
		if amount==2: c.built[6] = 0
		w.prepare(c,6)
		assert(w.wells.loads.size()==1)
		var move: int = w.wells.loads.keys()[0]
		assert(w.line(c,move)==0 and w.step(w.START,move)==[1,amount,0,12-amount])
		assert(not w.step([0,0,13-amount,amount],move))
		assert(not w.step([0,w.limits[1],0,13-w.limits[1]],move))
		w.pending = move
		w.arrive(c,1,[])
		assert(w.tanks==w.START and not w.runs)
	c.plans.express_from = -1
	c.plans.express_to = -1
	c.plans.double_stage = 4
	w.prepare(c,7)
	assert(w.wells.loads.values()==[2,2])
	w.prepare(c,1)
	assert(not w.wells.loads and w.step(w.START,12))

func run():
	split_checks()
	if "--audit" in OS.get_cmdline_user_args():
		audit()
		quit()
		return
	var s = supply()
	var c = s.council
	var w = c.water
	assert(w.served==[1,2,0] and c.plans.stage_hub==2)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.build_shop(4)
	game.refresh()
	ui.open("water_trains")
	await shot("cistern-menu")
	for i in 3:
		case_key(KEY_R)
		assert(ui.page=="road_cisterns")
		if i==0: await shot("cistern-orders")
		case_key(KEY_1+i)
		assert(w.job==6+i and w.wells.loads.size()==6)
		var original: int = c.ditch.price(c,i)
		var fee: int = w.fee(i)
		if i==0:
			case_key(KEY_4)
			assert(not w.step(w.tanks,12))
			var stage = ui.sheet.find_children("*","Button",true,false)[5]
			stage.grab_focus()
			await shot("cistern-split")
			case_key(KEY_Z)
			assert(w.source<0)
			case_key(KEY_H)
			await shot("cistern-hint")
			case_key(KEY_Z)
			case_key(KEY_4)
			case_key(KEY_6)
			var cab = game.driver
			assert(cab)
			for k in 500:
				if not cab.junction: break
				game._process(.03)
			assert(w.tanks==[0,2,1,10] and w.runs==1)
			assert(game.water_wagon.stage_town==1 and game.water_wagon.count==3)
			case_key(KEY_W)
			await capture("cistern-wagon")
			case_key(KEY_ESCAPE)
			game._process(45.)
			assert(not game.moving)
		else: ui.close()
		while w.job>=0:
			var loaded = reload_game(s).council.water
			assert(loaded.tanks==w.tanks and loaded.job==w.job and loaded.goal==w.goal)
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
		var saved = reload_game(s).council
		assert(saved.water.wells.best==w.wells.best and saved.water.wells.best[i])
		assert(saved.ditch.price(saved,i)==original-40 and saved.water.fee(i)>=fee+2)
		if i: assert(saved.water.wells.gold[i])
		dispatch(s,i)
		var latest = reload_game(s).register.entries.front()
		assert(latest.day==s.day-1 and latest.charges["Water trains"]==w.fee(i))
		ui.open("water_trains")
	case_key(KEY_R)
	await shot("cistern-finished")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Road cistern tests passed")
	quit()
