extends "res://tests/town_plans.gd"

func sweep():
	var c := preload("res://valley_council.gd").new()
	c.built = [1,1,0,1,1,0,2,1,0]
	var totals := []
	for winter in 3:
		c.winter.supplied = [(winter+1)%3,(winter+2)%3,winter]
		for spring in 3:
			c.outings.sponsor = spring
			for summer in 3:
				c.water.served = [summer,(summer+1)%3,(summer+2)%3]
				for first in 3:
					for direction in [1,2]:
						var m = c.mail
						m.delivered = []
						var total := 0
						for i in 3:
							m.prepare(c,(first+i*direction)%3)
							assert(m.target>=5 and m.routes[3].size()==(1 if summer==spring else 2))
							assert(m.office==(-1 if i==0 else first))
							assert(m.routes[winter].size()==2)
							total += m.target
							m.delivered.append(m.job)
						totals.append(total)
	print("Autumn mail ",totals.size()," orders, ",totals.min()," to ",totals.max()," trains")
	assert(totals.size()==162 and totals.min()<totals.max())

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
	c.built = [1,1,0,1,1,0,2,1,0]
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
	assert(ui.chapter.keys.front()==-8)
	ui.open("council")
	await capture("mail-council")
	press("Autumn mail")
	await capture("mail-jobs")
	var prediction: int = m.forecast(c,2)
	for town in [2,0,1]:
		press(m.NAMES[town])
		assert(m.job==town)
		case_key(KEY_H)
		assert(m.hint>=0 and ui.sheet.find_child("MailHint",true,false).has_focus())
		if town==2:
			await capture("mail-start")
			var line: int = m.hint
			m.pending = line
			dispatch(s,(line+1)%3)
			assert(m.state==m.START and m.pending<0)
			case_key(KEY_1+line)
			assert(game.driver)
			for tick in 2000:
				if game.driver: game.driver.delegate()
				game._process(.06)
				if not game.moving and not game.driver: break
			assert(m.runs==1)
		ui.close()
		for k in 30:
			if m.job<0: break
			var path: Array = m.search(m.state)
			assert(path[0]+m.runs==m.target)
			if m.runs==4:
				assert(reload_game(s).council.mail.pack()==m.pack())
				if town==0:
					ui.open("autumn_mail")
					await capture("mail-relay")
					ui.close()
			m.pending = path[1]
			dispatch(s,m.pending)
		assert(m.job<0 and m.gold[town] and m.delivered.back()==town)
		var resumed = reload_game(s)
		assert(resumed.council.mail.pack()==m.pack())
		game.service = resumed
		game.build_landmarks()
		assert(game.night_office.host==2 and game.night_office.sorted_letters[town]==2)
		game.service = s
		game.refresh()
		ui.open("autumn_mail")
	assert(m.best[0]+m.best[1]+m.best[2]==prediction)
	assert(m.fee(0,1)==0 and m.fee(2,2)==0 and m.fee(0,2)==8)
	await capture("mail-finish")
	press("Visit Silver Bend")
	assert(ui.chapter.keys==[4,5] and "postage" in ui.chapter.trains[0].text)
	game.evening = 1.
	game.lighting()
	await capture("night-post-services")
	case_key(KEY_1)
	assert(game.driver)
	for tick in 3000:
		if game.driver: game.driver.delegate()
		game._process(.06)
		if not game.moving and not game.driver: break
	assert(not game.moving and not game.driver)
	assert(reload_game(s).register.entries[0].charges["Night mail"]==8)
	ui.open("autumn_mail")
	press("Silver Bend")
	assert(m.office==-1 and m.target==m.best[2])
	for bad in [[[0,0],[9,0,0],-1,3,0],[[],[0,0,0],0,251,1],[[],[0,0,0],2,m.END,12]]:
		var check = m.get_script().new()
		check.restore(c,bad)
		assert(check.job<0)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Autumn mail tests passed")
	quit()
