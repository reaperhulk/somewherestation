extends "res://tests/workshop_car.gd"

func sweep():
	var totals := []
	var signatures := {}
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			var draft := []
			for i in 6:
				draft.append((home+1+((path>>i)&1))%3)
				if i%2: draft.append(home)
			var p = c.peddler
			var forecast := []
			for town in 3: forecast.append(p.remaining(c,draft,town))
			var runs := [0,0,0]
			var profile := []
			for town in draft:
				c.built.append(town)
				var routes: Array = p.routes(c)
				for a in 3:
					var destinations := []
					for key in routes:
						if key/3==a:
							assert(key%3!=a and key%3 not in destinations)
							destinations.append(key%3)
					if destinations:
						assert(destinations.size()==2 and c.built.count(a)>=2)
						runs[a] += 1
						profile.append([c.built.size(),a,p.amount(c,a)])
			assert(runs==forecast and not p.routes(c))
			totals.append(runs[0]+runs[1]+runs[2])
			signatures[profile] = true
	print("Peddlers across ",totals.size()," paths, ",signatures.size()," distinct timetables, ",totals.min()," to ",totals.max()," chances")

func run():
	if not render: sweep()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,2))
	var p = c.peddler
	c.built = [0,1,2]
	assert(not p.routes(c))
	var draft := [0,1,2,0,1,2,0,1,2]
	assert(p.remaining(c,draft,0)==5 and p.remaining(c,draft,1)==4 and p.remaining(c,draft,2)==3)
	c.built = [0,0,2,0,0,2,0,0]
	assert(p.routes(c)==[1,2,6,7] and p.amount(c,0)==6 and p.amount(c,2)==3)
	p.restore(c,[8,2])
	assert(not p.used)
	c.built = [0,1,2,0,1,2]
	game.build_shop(4)
	game.refresh()
	assert(p.routes(c)==[1,2,3,5,6,7])
	c.stock = [1,4,3]
	assert(p.reason(s,1)=="Need 2 iron")
	p.pending = 1
	dispatch(s,2)
	assert(p.used==0 and p.aboard<0 and p.pending<0)
	for i in 6:
		p.clear()
		c.stock = [4,6,2]
		if i==5:
			c.yard.host = 2
			c.yard.origin = 0
		game.refresh()
		ui.open("council")
		if i==0:
			await capture("peddler-council")
			ui.chapter.board.planner.begin(ui)
			await capture("peddler-plan")
			case_key(KEY_ESCAPE)
			assert(ui.page=="council")
		case_key(KEY_J)
		assert(ui.page=="peddler")
		if i==0: await capture("peddler-board")
		if render: assert(ui.sheet.get_parent().size.y<=720)
		var key: int = p.routes(c)[i]
		var a := key/3
		var b := key%3
		var line: int = c.orders.corridor(c,a,b)
		var before: Array = c.stock.duplicate()
		var gain: Array = c.yield_for(line)
		case_key(KEY_1+i)
		var cab = game.driver
		assert(cab)
		for tick in 300:
			if not cab.junction: break
			game._process(.05)
		var car = game.transfer_car
		assert(car and car.trade==key and car.manifest[b]>=3,str(i," ",s.register.entries[0]))
		assert(p.used==1<<a and p.aboard==key)
		assert(car.get_child_count()<=4 and is_equal_approx(cab.thrust,1.65/car.weight()))
		assert(s.register.entries[0].train==c.LINES[line])
		gain[b] += 3
		gain[a] -= 2
		for j in 3: assert(c.stock[j]==before[j]+gain[j])
		case_key(KEY_W)
		for tick in 260:
			if cab.metres>6.: break
			game._process(.033)
		assert(cab.watching_wagon)
		if i in [0,1,2,5]: await capture("peddler-car-%d"%i)
		if i==5 and render: await profile(car)
		case_key(KEY_ESCAPE)
		home()
		assert(p.reason(s,key)=="Sent")
		assert(p.remaining(c,draft,a)==2 and p.remaining(c,draft,b)==3)
		var restored = reload_game(s)
		assert(restored.council.peddler.used==p.used and restored.council.stock==c.stock)
		if i==5:
			ui.open("peddler")
			await capture("peddler-sent")
	c.stock = [50,50,50]
	var town: int = c.goal()
	var job = solve(town,1)
	assert(c.invest(s,town,job))
	assert(not p.used and p.aboard<0)
	DirAccess.remove_absolute(slot)
	game.free()
	print("Peddler tests passed")
	quit()
