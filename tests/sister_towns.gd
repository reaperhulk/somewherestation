extends "res://tests/transfer_car.gd"

func check_workshops():
	var opportunities := [0,0]
	var saved := [0,0]
	for home in 3:
		for path in [0,7,63]:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			c.tour.cursor = [9,9]
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var w = c.winter
			assert(w.begin(c,home))
			var base: int = w.workshop_route(c.built[0]).moves
			for line in range(3,6):
				w.sister_line = line
				w.fit_sisters(c)
				var action: int = w.SIX if w.sister_slots.size()==6 else w.SISTERS
				var ids: Array = w.crew_order(0,action,range(9))
				assert(w.crew_order(0,action,ids)==range(9))
				var moved := 0
				for i in 9:
					if ids[i]!=i: moved += 1
				assert(moved==w.sister_slots.size())
				var index := int(moved==6)
				opportunities[index] += 1
				var best: Dictionary = w.workshop_route(c.built[0])
				assert(best.moves<=base)
				saved[index] += base-best.moves
				if home+3==line:
					var guide := preload("res://engine_route.gd").new()
					guide.find(c,true)
					assert(guide.trains==preload("res://tests/yard_timetable.gd").departures(c,false))
	print("Four and six wagon offers ",opportunities," ordinary departures saved ",saved)
	assert(opportunities.min()>0 and saved.min()>0)

func check_links():
	for line in range(3,6):
		var s := Service.new()
		var c = s.council
		var key: int = c.KEYS[line]
		var a := key/3
		var b := key%3
		for pair in [0,4,8,key,b*3+a]:
			assert(s.book_pair(pair/3,pair%3) and s.serve(2) and s.dispatch()>0)
		assert(s.charter.sister_line(c)==line and not s.charter.sister_goods(c,line))
		assert(c.found(s,a))
		for other in 6:
			assert(s.charter.sister_goods(c,other).is_empty()==(other!=line))
		for n in 5:
			var goods: Array = s.charter.sister_goods(c,line)
			assert(goods[a]==mini(n+1,3) and goods[b]==1 and goods[3-a-b]==0)
			var offers := preload("res://sister_trade.gd").quotes(goods)
			assert(offers.size()==2 and offers[1][3-a-b]==1)
			for m in range(1,4):
				var broad := goods.duplicate()
				broad[b] = m
				var options := preload("res://sister_trade.gd").quotes(broad)
				assert(options.size()==1+mini(broad[a],m))
				for k in options.size():
					assert(options[k][a]==broad[a]-k and options[k][b]==m-k)
					assert(options[k][3-a-b]==k*(2 if options.size()>2 else 1))
			c.built.append(b)
		c.built.resize(9)
		assert(not s.charter.sister_goods(c,line))

func ride(miss: int,trade := false):
	var s = ui.s
	var c = s.council
	var cab
	if trade:
		var before: Array = c.stock.duplicate()
		var day: int = s.day
		ui.open("council")
		await capture("sister-supply")
		press("Shift J    ♥ Supply Switch forge")
		assert(ui.page=="sister_quote")
		case_key(KEY_3)
		case_key(KEY_ESCAPE)
		assert(ui.page=="council" and c.stock==before and s.day==day)
		case_key(KEY_J,true)
		var quote = ui.sheet.get_node("SisterQuote")
		assert(quote.selected==0 and quote.loads==[[0,2,2],[2,1,1],[4,0,0]])
		case_key(KEY_2)
		assert(quote.selected==1)
		await capture("sister-quote")
		case_key(KEY_D)
		cab = game.driver
		assert(cab)
		for tick in 300:
			if not cab.junction: break
			game._process(.05)
		assert(cab.sister_pairs==1 and cab.sister_load==[2,1,1])
	else:
		cab = launch(5)
		assert(cab.sister_load==[0,1,1])
	if trade or miss>=0:
		var distance: float = cab.metres
		case_key(KEY_J)
		assert(cab.sister_trade)
		game._process(.1)
		assert(cab.metres==distance)
		case_key(KEY_4)
		assert(cab.sister_trade)
		if trade:
			await process_frame
			await process_frame
			assert(root.get_visible_rect().encloses(cab.sister_trade.get_child(0).get_global_rect()))
			var slip = cab.sister_trade
			assert(slip.needs(c,0,slip.loads[0])=="2 iron")
			assert(slip.needs(c,0,slip.loads[1])=="Ready")
			assert(slip.needs(c,0,slip.loads[2])=="1 food  ·  1 hand")
			await capture("sister-trade")
		if trade:
			case_key(KEY_1)
			assert(cab.sister_pairs==0 and cab.sister_load==[0,2,2])
			case_key(KEY_J)
		case_key(KEY_2)
		assert(not cab.sister_trade and cab.sister_load==([2,1,1] if trade else [1,0,0]))
		cab.sister_button.pressed.emit()
		case_key(KEY_ESCAPE)
		assert(not cab.sister_trade and cab.sister_pairs==1)
	var stock: Array = c.stock.duplicate()
	assert("♥ 0/2" in cab.buttons.get_child(2).text)
	if miss<0 and not trade: await capture("sister-train")
	var stopped := false
	for tick in 3800:
		if not game.driver: break
		if not stopped and cab.waiting>0.:
			stopped = true
			assert(not cab.sister_button.visible)
			case_key(KEY_J)
			assert(not cab.sister_trade)
			assert(("♥ 1/2" in cab.buttons.get_child(2).text)==(miss!=0))
			if cab.booking.paused: case_key(KEY_ESCAPE)
			if miss<0:
				assert(cab.sister_label in cab.label.text+cab.report.text)
				if not trade: await capture("sister-stop")
		if cab.booking.paused: case_key(KEY_ESCAPE)
		elif int(cab.second_leg)!=miss and cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23: case_key(KEY_SPACE)
		game._process(1./30.)
	assert(stopped)
	home()
	if miss<0:
		if trade: stock[0] += 2
		stock[1] += 1
		stock[2] += 1
	assert(c.stock==stock and reload_game(s).council.stock==stock)
	assert(s.register.entries[0].notes.any(func(note): return note.begins_with("Sister towns"))==(miss<0))

func winter_crossing():
	var s = ui.s
	var c = s.council
	var w = c.winter
	assert(w.sister_line==5 and reload_game(s).council.winter.sister_line==5)
	s.fair.opened = true
	for site in [0,1,2,0,1,2,0]:
		if c.built.size()==6:
			const Trade = preload("res://sister_trade.gd")
			assert(Trade.stores(c)=="Empty")
			var ordinary: Array = c.yield_for(5)
			for i in 3: c.stock[i] = [7,7,6][i]-ordinary[i]
			ui.open("council")
			await process_frame
			await process_frame
			assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
			case_key(KEY_J,true)
			case_key(KEY_4)
			var table = ui.sheet.get_node("SisterQuote")
			assert(table.selected==3 and table.loads[3]==[6,0,0])
			await process_frame
			await process_frame
			assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
			var keep: Array = table.total(ordinary,table.loads[0])
			var swap: Array = table.total(ordinary,table.loads[1])
			assert(Trade.needs(c,1,keep)=="1 iron" and Trade.needs(c,2,keep)=="Ready")
			assert(Trade.needs(c,1,swap)=="Ready" and Trade.needs(c,2,swap)=="1 hand")
			case_key(KEY_2)
			await capture("sister-compare-loads")
			ui.close()
		if c.built.size()>2: c.stock = c.price(site)
		assert(c.invest(s,site,solve(site,c.built.count(site)/2) if c.needs_job(site) else null))
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var quote = preload("res://trade_forecast.gd").yard_for(c,1)
	assert(quote.winter.sister_slots.size()==6)
	assert(w.begin(c,1))
	var day: int = s.day
	w.tracks = [0,0,0,2,2,2,1,1,1]
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_X)
	var panel = ui.sheet.get_node("Workshop")
	assert(panel.at!=w.goal and panel.selected==w.SISTERS)
	case_key(KEY_C)
	assert(panel.at==w.goal and panel.tags[1]==[0,1,2,8,7,6,5,4,3])
	await capture("sister-winter")
	case_key(KEY_ESCAPE)
	assert(not w.workshop_used and w.tracks!=w.goal)
	case_key(KEY_A)
	var board = ui.sheet.get_node("YardTimetable")
	while not board.labels: await process_frame
	assert(board.steps==["Sisters ×6"] and board.offers[0].trains==0)
	assert("Sisters6" in board.offers[0].summary())
	case_key(KEY_ENTER)
	assert(s.day==day and w.job<0 and w.supplied==[1])
	ui.close()
	assert(w.begin(c,2))
	var target: Array = w.step(w.goal,3)
	w.tracks = w.crew_order(1,w.SISTERS,target)
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_X)
	case_key(KEY_ENTER)
	assert(w.workshop_used and w.tracks==target and not w.call_workshop(c,w.SISTERS))
	var resumed = reload_game(s).council.winter
	assert(resumed.pack()==w.pack() and resumed.ids==w.ids and resumed.sister_slots==w.sister_slots)
	w.sister_line = 4
	assert(reload_game(s).council.winter.sister_line==-1)

func run():
	if not render: check_workshops()
	check_links()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	assert(s.council.found(s,0) and s.charter.sister_line(s.council)==5)
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	await capture("sister-board")
	ui.close()
	for miss in [0,1,-1]:
		await ride(miss)
		assert(game.sister_board and game.sister_board.gilded==(miss<0))
		assert(s.council.winter.sister_line==(5 if miss<0 else -1))
	for site in [1,2]:
		s.council.stock = s.council.price(site)
		assert(s.council.invest(s,site,solve(site,0)))
	var fare: Array = s.council.yield_for(5)
	var bill: Array = s.council.price(0)
	for i in 3: s.council.stock[i] = bill[i]-fare[i]-[2,1,1][i]
	game.refresh()
	await ride(-1,true)
	assert(s.council.stock==bill)
	var resumed = reload_game(s)
	assert(resumed.council.invest(resumed,0,solve(0,0)))
	assert(resumed.council.stock==[0,0,0])
	assert(s.register.entries[0].notes.any(func(note): return "Traded 1" in note))
	await winter_crossing()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Sister towns tests passed")
	quit()
