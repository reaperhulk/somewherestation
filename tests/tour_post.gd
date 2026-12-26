extends "res://tests/town_plans.gd"

func survey():
	var changed := 0
	var links := {}
	var savings := 0
	var count := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			c.yard.host = c.built[0]
			c.first.seals = 7&~(1<<c.built[0])
			var t = c.tour
			t.prepare(c)
			var expected := 0
			for kind in 2:
				if kind: t.restart(true)
				var hint: Array = t.mail_hint(t.cursor,t.post,{})
				if hint:
					assert(hint[0]>=t.remaining(t.cursor) and not (hint[2]&t.post))
					var pos: Array = t.cursor
					var n := 0
					var next := hint
					while next:
						n += 1
						var hit: int = t.connection(pos,next[1])&~t.post
						pos = t.advance(pos,next[1])
						if hit:
							assert(hit==hint[2] and n+t.remaining(pos)==hint[0])
							break
						next = t.mail_hint(pos,t.post,{})
						assert(next)
				while not c.finished():
					var line: int = t.recommended()
					assert(t.arrive(c,line))
					if t.aboard.size()==2 and t.aboard[0][0]!=t.aboard[1][0]:
						var pair := [t.aboard[0][0],t.aboard[1][0]]
						pair.sort()
						expected |= 1<<c.winter.PAIRS.find(pair)
					assert(expected==t.post)
				links[expected] = links.get(expected,0)+1
				if not expected: continue
				c.water.served = [home]
				c.outings.sponsor = c.built[0]
				for winter in 3:
					c.winter.supplied = [(winter+1)%3,(winter+2)%3,winter]
					var new_total: int = c.mail.forecast(c,c.built[1])
					t.post = 0
					var saved: int = c.mail.forecast(c,c.built[1])-new_total
					t.post = expected
					assert(saved>=0)
					count += 1
					if saved:
						if not changed: print("Example ",home," ",path," ",kind," ",winter," ",expected," ",c.built," ",t.runs)
						changed += 1
						savings = maxi(savings,saved)
	print("Links ",links," improved ",changed," of ",count," max ",savings)
	assert(changed>0)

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
	c.built = [1,1,0,1,1,0,1,1,0]
	c.yard.host = 1
	c.first.seals = 5
	game.build_shop(4)
	game.refresh()
	var t = c.tour
	ui.open("council")
	var board = ui.sheet.get_node("TourBoard")
	case_key(KEY_L)
	assert("Limited mail" in board.advice.text and not t.plan)
	await capture("post-hint")
	for i in 18:
		if board.at==[9,9]: break
		case_key(KEY_1 if t.recommended(board.at)==t.next(board.at,0) else KEY_2)
	case_key(KEY_L)
	assert("No new" in board.advice.text)
	board.refresh()
	assert(not t.post and "Limited" in board.status.text and "*" in board.status.text)
	await capture("tour-post")
	assert(ui.sheet.get_parent().size.x<=1280)
	ui.close()
	while not c.finished(): dispatch(s,t.plan.front())
	assert(t.post==1 and reload_game(s).council.tour.post==1)
	c.winter.supplied = [1,2,0]
	c.outings.begin(c,1)
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	var m = c.mail
	for town in 3:
		c.water.prepare(c,town)
		while c.water.job>=0:
			var w = c.water
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	assert(m.unlocked(c))
	t.post = 0
	var old: int = m.forecast(c,1)
	var prior = m.get_script().new()
	prior.prepare(c,1)
	t.post = 1
	var new_total: int = m.forecast(c,1)
	print("Tour post reduced ",old," to ",new_total)
	assert(new_total<old)
	var legacy = m.get_script().new()
	legacy.restore(c,prior.pack())
	assert(legacy.job==1 and legacy.routes==prior.routes and legacy.target==prior.target)
	game.refresh()
	ui.open("autumn_mail")
	await capture("post-choices")
	press("Cottonwood")
	await capture("post-route")
	assert(m.routes[1].has([0,3]) and not prior.routes[1].has([0,3]))
	assert(m.trace([1,3]).back()&3==0)
	case_key(KEY_P)
	case_key(KEY_2)
	case_key(KEY_1)
	assert(m.plan==[1,3])
	await capture("post-shortcut")
	t.post = 7
	var resumed = reload_game(s).council
	assert(resumed.mail.links==1 and resumed.mail.pack()==m.pack() and resumed.mail.routes==m.routes)
	ui.close()
	m.plan.clear()
	while m.job>=0:
		m.pending = m.search(m.state)[1]
		dispatch(s,m.pending)
	assert(m.gold[1])
	m.prepare(c,0)
	assert(m.links==7)
	resumed = reload_game(s).council
	assert(resumed.mail.gold[1] and resumed.mail.links==7)
	resumed.mail.prepare(resumed,1)
	assert(resumed.mail.links==1)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Tour post tests passed")
	quit()
