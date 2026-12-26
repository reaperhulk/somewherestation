extends "res://tests/council.gd"

func audit():
	var tables := {}
	var games := 0
	var spans := []
	var shared := []
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			for host in 3:
				for direction in [1,2]:
					var done := []
					var moves := 0
					var o = c.outings
					o.prepare(c,host)
					var pos: Array = o.at
					var boarded := 0
					for stage in 3:
						var town: int = (host+direction*stage)%3
						var key := [c.built.count(0),c.built.count(1),stage,town if stage==2 else -1]
						if not tables.has(key):
							var board := preload("res://winter_freight.gd").new()
							board.supplied = done.duplicate()
							board.prepare(c)
							assert(board.goal.size()==9 and board.distances.size()<=1680)
							tables[key] = board
						var w = tables[key]
						w.supplied = done.duplicate()
						var at: Array = w.initial(c,town)
						assert(w.distances[at]==5+stage*2)
						var cache := {}
						while at!=w.goal:
							var hint: Array = w.shared_hint(c,at,pos,cache)
							assert(boarded+hint[0]==o.target)
							var line: int = hint[2]
							var seats: Array = o.riders(c,pos,line)
							if seats and not hint[3]:
								pos = o.step(pos,seats)
								boarded += 1
							assert(line in range(6))
							var after: Array = w.step(at,line)
							assert(w.step(after,line,true)==at and w.distances[after]==w.distances[at]-1)
							at = after
							moves += 1
						done.append(town)
					assert(boarded+o.distance(c,pos)==o.target)
					if "--examples" in OS.get_cmdline_user_args() and home==0 and host==2 and direction==1:
						print(c.built,"   ",boarded," of ",o.target)
					shared.append(boarded)
					spans.append(moves)
					games += 1
	print("Winter freight ",games," railways and delivery orders, ",spans.min()," to ",spans.max()," departures")
	print("Gold outing rides covered by freight per railway ",shared.min()," to ",shared.max())
	assert(games==1152)

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var yard := "--yard" in OS.get_cmdline_user_args()
	var roadside := "--roadside" in OS.get_cmdline_user_args()
	var shared := roadside or yard or "--shared" in OS.get_cmdline_user_args()
	if not render and not shared: audit()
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
	if roadside:
		c.plans.links = 4
		assert(c.winter_crew(3) and not c.winter_crew(4) and not c.winter_crew(5))
	elif yard:
		c.yard.host = 1
		assert(c.winter_crew(3) and c.winter_crew(5) and not c.winter_crew(4))
	elif shared:
		c.letters.choices[0] = [2]
		assert(c.letters.crew(3) and not c.letters.crew(4) and not c.letters.crew(0))
	var w = c.winter
	assert(not w.begin(c,1))
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	case_key(KEY_1)
	for town in [2,0,1]:
		assert(ui.page=="winter")
		await capture("winter-offer-%d"%town)
		press(c.NAMES[town])
		assert(w.job==town and w.sizes==[3,4,2])
		var board = ui.sheet.get_node("WinterBoard")
		await capture("winter-sidings-%d"%town)
		assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
		var line: int = w.suggest(w.tracks)
		case_key(KEY_H)
		assert(board.hint.text=="Try "+str(line+1))
		case_key(KEY_1+line)
		case_key(KEY_Z)
		assert(not w.plan)
		case_key(KEY_1+line)
		case_key(KEY_X)
		assert(not w.plan)
		for i in 18:
			if board.at==w.goal: break
			case_key(KEY_1+w.suggest(board.at))
		assert(board.at==w.goal and w.plan.size()==5+2*w.supplied.size())
		await capture("winter-planned-%d"%town)
		var saved: Array = w.pack().duplicate(true)
		var outbound: Array = w.loads()
		press("See load")
		assert(game.platform_mode and game.cargo.visible and game.cargo.winter_load==outbound)
		assert(game.cargo.winter_ids==w.loads(true) and w.ids==range(9))
		assert(ui.chapter.trains[0].text.contains(w.waybill(c)))
		assert(not w.staged(c,[0,-1]) and w.staged(c,[c.KEYS[line]/3,c.KEYS[line]%3])==outbound)
		await capture("winter-load-%d"%town)
		if town==1:
			var double: int = c.orders.corridor(c,w.supplied[0],w.supplied[1])
			w.plan = [double]
			game.refresh()
			assert(game.cargo.winter_load.size()==2 and game.cargo.winter_load[0].size()==2)
			await capture("winter-double")
			w.plan = saved[3].duplicate()
			game.refresh()
		case_key(KEY_2)
		assert(ui.page=="winter" and saved==w.pack())
		dispatch(s,(line+1)%6)
		assert(saved==w.pack())
		if town==2:
			# Override the booked Limited at the points. The crew carries
			# the ordinary fare and leaves all planned winter stock behind.
			press("Drive "+c.NAMES[line])
			assert(game.driver.junction and game.cargo.winter_load==outbound)
			game.driver.choose(1)
			case_key(KEY_ESCAPE)
			for tick in 1000:
				game._process(.06)
				if game.moving: assert(not game.cargo.winter_load and not game.cargo.winter_ids)
				if not game.moving and not game.driver: break
			assert(s.register.entries[0].train=="west" and saved==w.pack())
			assert(game.cargo.winter_load==outbound)
			case_key(KEY_1)
			assert(game.driver and game.cargo.winter_load==outbound)
			assert(line==3 and w.plan[1]<3 and not w.credit)
			var cab = game.driver
			for tick in 2000:
				if not game.driver: break
				if cab.booking.paused: case_key(KEY_ESCAPE)
				elif (not shared or cab.second_leg) and not cab.junction and cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23:
					case_key(KEY_SPACE)
				game._process(1./30.)
			assert(w.credit and not game.driver)
			if yard: assert(s.register.entries[0].notes.has("Transfer yard crew    •    Free local shunt earned"))
			elif roadside: assert(s.register.entries[0].notes.has("Roadside crew    •    Free local shunt earned"))
			elif shared: assert(s.register.entries[0].notes.has("Shared coach crew    •    Free local shunt earned"))
			for tick in 800:
				if not game.moving: break
				game._process(.06)
			assert(not game.moving)
			assert(game.cargo.winter_load==w.loads())
			assert(w.ids==w.step(range(9),line) and game.cargo.winter_ids==w.loads(true))
			assert(s.register.entries[0].notes.any(func(note): return note.contains(outbound.front().front())))
			assert(w.runs==1 and w.plan.size()==4 and ui.chapter.keys==[w.plan.front(),-5])
		else: ui.close()
		assert(s.save_game(slot,1)==OK)
		var copy := Service.new()
		assert(copy.try_restore(slot)==1 and copy.council.winter.pack()==w.pack())
		assert(copy.council.winter.ids==w.ids)
		assert(copy.register.entries[0].day==s.day-1)
		var legacy := preload("res://winter_freight.gd").new()
		legacy.restore(c,w.pack().slice(0,5))
		assert(legacy.plan==w.plan and legacy.tracks==w.tracks and not legacy.credit)
		if town==2:
			var council = copy.council
			council.tour.restart()
			council.finale = 0
			assert(copy.save_game(slot,1)==OK)
			var returning := Service.new()
			assert(returning.try_restore(slot)==1)
			council = returning.council
			dispatch(returning,council.winter.plan.front())
			assert(council.winter.pack()==w.pack())
			var day: int = s.day
			var funds: int = s.funds
			var after: Array = w.step(w.tracks,w.plan.front())
			case_key(KEY_2)
			await capture("winter-shunt")
			assert(ui.page=="winter" and ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
			case_key(KEY_S)
			assert(w.tracks==after and w.plan.size()==3 and w.runs==1)
			assert(not w.credit and not w.shunt(c) and s.funds==funds and s.day==day)
			ui.close()
		var broken := preload("res://winter_freight.gd").new()
		saved[3] = [77]
		broken.restore(c,saved)
		assert(not broken.plan and broken.tracks==saved[2])
		while w.job>=0: dispatch(s,w.plan.front())
		assert(w.supplied.back()==town and not w.plan and not w.begin(c,town))
		var receipt := {}
		s.pair_quote(town,town,receipt)
		assert(receipt["Winter freight"]==2)
		game.refresh()
		ui.open("council")
		press("Winter freight")
	assert(not game.cargo.winter_load)
	await capture("winter-home")
	if render:
		ui.close()
		ui.hide()
		game.platform_view(1)
		game.focus = Vector3(3.69,.765,5.58)
		game.distance = 3.12
		game.pitch = .37
		game.yaw = PI-.175
		game.update_view()
		for i in 3:
			for j in 2:
				var row: Array = w.LOADS[i]
				game.cargo.prepare("",-1,-1,-1,-1,-1,[[row[j]],[row[j+1]]])
				await capture("winter-cart-%d-%d"%[i,j])
		game.cargo.prepare("")
		ui.show()
	assert(w.supplied==[2,0,1] and w.fee(0,1)==5 and w.fee(0,2)==8 and w.fee(2,0)==8)
	var express := {}
	s.pair_quote(0,2,express)
	assert(express["Winter freight"]==8)
	var bad := preload("res://winter_freight.gd").new()
	bad.restore(c,[[0,0],1,[0,1,2],[],0])
	assert(not bad.supplied and bad.job<0)
	bad.restore(c,[[0],1,[0,0,0,0,0,0,0,0,0],[],0])
	assert(bad.supplied==[0] and bad.job<0)
	assert(s.save_game(slot,1)==OK)
	var loaded := Service.new()
	assert(loaded.try_restore(slot)==1 and loaded.council.winter.pack()==w.pack())
	DirAccess.remove_absolute(slot)
	ui.close()
	game.free()
	await create_timer(.35).timeout
	print("Winter tests passed")
	quit()
