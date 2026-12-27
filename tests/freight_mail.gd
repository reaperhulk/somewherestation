extends "res://tests/town_plans.gd"

func survey():
	var counts := [0,0]
	var saved := [0,0]
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var balanced: bool = c.outings.stage(c)>=0
			var hub: int = c.outings.terminal(c)
			for buyer in 3:
				if not balanced and buyer==hub: continue
				var a: int = (buyer+1)%3 if balanced else hub
				var b: int = (buyer+2)%3 if balanced else hub
				c.orders.sent = [[],[],[]]
				c.orders.sent[a].append(buyer)
				c.orders.sent[b].append(buyer)
				c.tour.linked[a] = 1
				assert(not c.orders.post_lines(c,buyer))
				c.tour.linked[a] = 0
				assert(not c.orders.post_lines(c,a))
				var lines: int = (1<<(buyer+a-1)) | (1<<(buyer+b-1))
				assert(c.orders.post_lines(c,buyer)==lines)
				c.outings.sponsor = a
				c.water.served = [buyer]
				for last in 3:
					c.winter.supplied = [(last+1)%3,(last+2)%3,last]
					var m = c.mail
					m.networks[buyer] = 0
					m.prepare(c,buyer,true)
					var before: int = m.target
					m.prepare(c,buyer)
					assert(m.links==lines and m.target>0 and m.target<=before)
					for town in [a,b]:
						var line: int = c.orders.corridor(c,town,buyer)
						assert([buyer,line] in m.routes[town] and [town,line] in m.routes[buyer])
					counts[int(balanced)] += 1
					saved[int(balanced)] += before-m.target
	print("Specialist and balanced mail ",counts," aggregate trains saved ",saved)
	assert(counts==[792,540] and saved.min()>0)

func run():
	if not render: survey()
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
	assert(c.found(s,0))
	c.built = [1,2,0,1,2,0,1,2,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	c.tour.post = 0
	c.winter.supplied = [1,2,0]
	c.outings.begin(c,1)
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	for town in 3:
		var w = c.water
		w.prepare(c,town)
		while w.job>=0:
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	var m = c.mail
	assert(m.unlocked(c))
	var trial = c.get_script().new()
	c.built.pop_back()
	c.orders.sent[1] = [0,0]
	m.copy_freight(c,trial)
	assert(trial.orders.sent==[[],[],[]])
	c.orders.sent[1] = []
	c.built.append(0)
	game.build_shop(4)
	dispatch(s,1)
	assert(c.orders.settle(s,1,0,0))
	var prior = m.get_script().new()
	prior.prepare(c,0)
	assert(not prior.links and not prior.routes[1].has([0,3]))
	game.refresh()
	c.orders.offer(ui,2)
	assert("Two-way mail" in ui.sheet.get_node("Buyer0").text)
	await capture("post-partner")
	ui.close()
	dispatch(s,2)
	assert(c.orders.settle(s,2,0,0))
	assert("Two-way mail" in str(s.register.entries[0].notes))
	var old = m.get_script().new()
	old.restore(c,prior.pack())
	assert(old.job==0 and old.target==prior.target and old.routes==prior.routes)
	assert(c.water.mail_costs(c)[0][0]==m.forecast(c,0))
	c.tour.post = 1
	assert("Limited" not in c.orders.post_offer(c,0) and "Canyon" in c.orders.post_offer(c,0))
	c.tour.post = 3
	assert(not c.orders.post_offer(c,0))
	c.tour.post = 0
	game.refresh()
	ui.open("freight_links")
	await capture("post-freight")
	case_key(KEY_1)
	assert(ui.page=="autumn_mail" and ui.sheet.get_node("Bag0").has_focus())
	assert("Two-way mail" in ui.sheet.get_node("Bag0").text)
	await capture("post-bags")
	if not render:
		c.orders.sent = [[1,2],[0,2],[0,1]]
		m.seals = [2,2,2]
		c.outings.signers = [1,4,16]
		c.outings.cards.mailed = [7,7,7]
		m.riders.requests = 7
		ui.open("autumn_mail")
		await process_frame
		await process_frame
		assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
		c.orders.sent = [[],[0],[0]]
		m.seals = [0,0,0]
		c.outings.signers = [0,0,0]
		c.outings.cards.mailed = [0,0,0]
		m.riders.requests = 0
		ui.open("autumn_mail")
	press("Red Bluff")
	assert(m.links==3 and m.routes[1].has([0,3]))
	case_key(KEY_P)
	case_key(KEY_2)
	case_key(KEY_1)
	assert(m.plan==[1,3])
	await capture("post-partners")
	var resumed = reload_game(s).council
	assert(resumed.mail.links==3 and resumed.mail.plan==m.plan)
	assert(resumed.mail.target==m.target and resumed.mail.routes==m.routes)
	ui.close()
	m.plan.clear()
	while m.job>=0:
		m.pending = m.search(m.state)[1]
		dispatch(s,m.pending)
	assert(m.gold[0] and not c.orders.post_offer(c,0))
	resumed = reload_game(s).council
	assert(resumed.mail.gold[0])
	resumed.mail.prepare(resumed,1)
	assert(not resumed.mail.links)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Freight mail tests passed")
	quit()
