extends "res://tests/founders_week.gd"

func enumerate_fares(c,m,heads: Array,last: int) -> int:
	if heads[0]+heads[1]==8: return 0
	var best := 0
	for a in 2:
		for b in [2,3]:
			if heads[a]==4 or heads[b]==4: continue
			var p: int = m.lanes[a][heads[a]]
			var f: int = m.lanes[b][heads[b]]
			var stops := (1<<p)|(1<<f)
			var score := 3 if p==f else 2 if p!=c.winter.supplied[2] and f!=c.winter.supplied[2] else 1
			for i in 3:
				if last!=stops and last&stops&(1<<i) and c.built.count(i)>=3: score += 2
			heads[a] += 1
			heads[b] += 1
			best = maxi(best,score+enumerate_fares(c,m,heads,stops))
			heads[a] -= 1
			heads[b] -= 1
	return best

func survey_shifts():
	var totals := []
	var changes := 0
	var deals := {}
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var m = c.markets.mixed
			var values := []
			for first in 3:
				m.number = 1
				c.winter.supplied = [first,(first+1)%3,(first+2)%3]
				m.prepare(c)
				var at: Array = m.initial()
				var target: int = m.solve(c,at)[0]
				if path%16==0 and first==0: assert(target==enumerate_fares(c,m,[0,0,0,0],0))
				for i in 8:
					at = m.step(c,at,m.solve(c,at)[1])
				assert(at.slice(0,4)==[4,4,4,4] and at[5]==target)
				totals.append(target)
				values.append(target)
			if values.min()!=values.max(): changes += 1
			if path==0:
				for n in range(1,101):
					m.number = n
					m.prepare(c)
					deals[m.lanes.duplicate(true)] = true
	print("Mixed shift ",totals.size()," railways, ",totals.min()," to ",totals.max()," express changed ",changes," first hundred deals ",deals.size())
	assert(changes>0 and deals.size()>=100)

func run():
	if not render: survey_shifts()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	prepare_year(s,true)
	var c = s.council
	var market = c.markets
	market.prepare(c)
	market.supplier = 2
	market.best = market.targets[2].duplicate()
	market.week.prepare(c,market)
	market.week.best = market.week.targets.duplicate()
	market.hospital.prepare(c,market)
	market.hospital.best = market.hospital.targets.duplicate()
	game.build_shop(4)
	game.refresh()
	var m = market.mixed
	ui.open("night_register")
	await shot("mixed-intro")
	case_key(KEY_M)
	assert(ui.page=="mixed_shift")
	await shot("mixed-start")
	case_key(KEY_1)
	case_key(KEY_Z)
	assert(not m.plan)
	case_key(KEY_2)
	case_key(KEY_X)
	assert(not m.plan)
	for i in 8:
		case_key(KEY_H)
		var b = root.gui_get_focus_owner()
		assert(b.name=="NextChapter")
		b.pressed.emit()
		assert(m.plan.size()==i+1)
		if i==3: await shot("mixed-links")
	await shot("mixed-plan")
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	var before: Array = m.plan.duplicate()
	var route: int = m.line(c,m.pair(m.initial(),m.plan[0]))
	m.pending = m.plan[0]
	dispatch(s,(route+1)%6)
	assert(m.plan==before and not m.history and not s.register.entries[0].charges.has("Mixed shift"))
	var ticket: int = m.pair(m.initial(),m.plan[0])
	assert(s.book_pair(ticket/3,ticket%3))
	var restored = reload_game(s)
	assert(not m.blocked(restored,ticket) and m.blocked(restored,(ticket+1)%9))
	var fares := 0
	for i in 8:
		case_key(KEY_D)
		assert(game.driver)
		for tick in 3000:
			if game.driver: game.driver.delegate()
			game._process(.06)
			if not game.driver and not game.moving: break
		assert(m.history.size()==i+1,str(i," ",s.register.entries[0]))
		assert(ui.chapter.keys[0]==-25)
		fares += s.register.entries[0].charges["Mixed shift"]
		if i==2:
			assert(reload_game(s).council.markets.mixed.pack()==m.pack())
			await capture("mixed-return")
		case_key(KEY_1)
		assert(ui.page=="mixed_shift")
	assert(m.gold==1 and fares==m.solve(c,m.initial())[0])
	await shot("mixed-gold")
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	var first: Array = m.lanes.duplicate(true)
	case_key(KEY_N)
	assert(m.gold==1 and m.number==2 and not m.history and first!=m.lanes)
	await shot("mixed-next")
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	case_key(KEY_1)
	case_key(KEY_C)
	assert(not c.dispatcher.banner)
	case_key(KEY_X)
	for i in 8:
		case_key(KEY_H)
		case_key(KEY_1+m.hint)
	case_key(KEY_C)
	assert(c.dispatcher.banner)
	for tick in 24000:
		if not game.driver and not game.moving and not c.dispatcher.banner: break
		game._process(.06)
		if tick==30: await capture("mixed-crew-run")
	assert(m.history.size()==8 and m.gold==2 and ui.page=="mixed_shift")
	for bad in [[1,1,[],[]],[1,0,[0,0,0,0,0],[]],[2,0,[],[4]],[1,0,[],["0"]],[99,0,[],[]]]:
		var trial = m.get_script().new()
		trial.restore(c,bad,s.day)
		assert(trial.pack()==[1,0,[],[]])
	DirAccess.remove_absolute(slot)
	game.free()
	print("Mixed shift tests passed")
	quit()
