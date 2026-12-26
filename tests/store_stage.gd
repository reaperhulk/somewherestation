extends "res://tests/express_stage.gd"

func audit_stores():
	var c := preload("res://valley_council.gd").new()
	var o = c.outings
	var shop = c.shift.shop
	var saved := [0,0]
	var changed := 0
	for home in 3:
		c.home = home
		for path in 64:
			c.built = []
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			for host in 3:
				o.prepare(c,host)
				var normal: int = o.target
				var targets := []
				for owner in 2:
					shop.owner = owner
					o.prepare(c,host,o.STORE)
					var line: int = o.store_line
					var guild: bool = c.built[0]==c.built[1]
					assert(o.store_town!=o.store_stop and not (c.MASK[line]&(1<<o.store_town)))
					for stops in [[o.store_stop,o.store_town,o.store_town],[o.store_town,o.store_town,o.store_town],[o.store_stop,o.store_stop,o.store_town]]:
						var before: Array = o.stops.duplicate()
						for row in 3: o.stops[6*row] = stops[row]
						var seats: Array = o.riders(c,o.at,line)
						assert(seats==([] if stops[0]==o.store_town else [0,2] if not guild and stops[1]==o.store_stop else [0,1,2]))
						o.stops = before
					targets.append(o.target)
					if o.target<normal: saved[int(not guild)] += 1
					var n: int = o.target
					var pos: Array = o.at
					for i in n:
						var next: int = o.suggest_from(c,pos)
						pos = o.step(pos,o.riders(c,pos,next))
					assert(pos==o.END)
				if targets[0]!=targets[1]: changed += 1
	print("Store stage faster than ordinary [guild, co-op] ",saved," of 576 each. Owner changed target ",changed," of 576")
	assert(saved.min()>0 and changed>0)

func run():
	if "--survey" in OS.get_cmdline_user_args(): audit_stores()
	var s = network(0,1)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	c.built = [1,2,0,1,2,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	var o = c.outings
	assert(o.STORE not in o.coach_options(c))
	c.shift.shop.owner = 0
	c.shift.shop.opened = 2
	# Keep school trades from the store even if the best run changes.
	var links: int = c.plans.links
	# The founding coach also depends on those links. Isolate the store.
	var pioneer: int = c.plans.pioneer
	c.plans.pioneer = -1
	c.plans.links = 0
	for i in 2:
		c.shift.shop.owner = i
		var roads: Array = c.markets.comparison.find_roads(c)
		assert(roads.size()==1 and roads[0].coach==o.STORE and roads[0].town==i+1)
		o.sponsor = 0
		c.markets.restore_roads(c,511)
		assert(c.markets.school_routes==1<<(3*(i+1)))
		c.markets.school_routes = 0
		o.sponsor = -1
	c.plans.links = links
	c.plans.pioneer = pioneer
	c.shift.shop.owner = 0
	game.build_shop(4)
	game.refresh()
	var j = ui.chapter.board.joint
	j.begin(ui)
	press("Store stage")
	assert(j.route==o.STORE and j.forecast.outings.store_stop==0)
	for item in j.offers:
		var sample = o.get_script().new()
		sample.prepare(c,item.host,o.STORE)
		assert(sample.forecast(c,item.plan,item.held).left==item.left)
	await shot("store-joint")
	ui.close()
	ui.open("excursions")
	case_key(KEY_C)
	await shot("store-coaches")
	var buttons = ui.sheet.find_children("*","Button",true,false)
	buttons[3*o.coach_options(c).find(o.STORE)].pressed.emit()
	assert(o.host==0 and o.charter==o.STORE)
	var target: int = o.target
	var transfers := 0
	while o.host>=0:
		var line: int = o.suggest(c)
		var stage: int = o.transfer(o.at,line,o.riders(c,o.at,line))
		if stage>=0 and not transfers:
			game.refresh()
			ui.open("excursions")
			await shot("store-outing")
			case_key(KEY_1+line)
			var cab = game.driver
			for i in 500:
				if not cab.junction: break
				game._process(.03)
			case_key(KEY_P)
			case_key(KEY_S)
			assert(cab.spring_view.road.town==stage and "Store stage" in cab.report.text)
			await capture("store-road")
			case_key(KEY_S)
			case_key(KEY_P)
			for tick in 1800:
				game._process(.06)
				if not game.driver and not game.moving: break
			assert(not game.driver and not game.moving)
		else: dispatch(s,line)
		if stage>=0:
			transfers += 1
			assert(o.stage_origin==0 and stage==1 and c.markets.school_routes&8)
		var restored = reload_game(s).council.outings
		if o.host>=0: assert(restored.at==o.at and restored.charter==o.STORE)
		else: assert(restored.records[0]==o.STORE and restored.gold[0] and restored.best[0].size()==target)
	print("Store transfers ",transfers)
	assert(transfers)
	ui.open("excursions")
	await shot("store-gold")
	c.clocks.jewels = 7
	c.winter.supplied = [1]
	case_key(KEY_C)
	await shot("store-full")
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Store stage tests passed")
	quit()
