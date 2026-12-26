extends "res://tests/founders_week.gd"

func maximum(m,heads: Array,last: int) -> int:
	if heads[0]+heads[1]==8: return 0
	var best := 0
	for a in 2:
		for b in [2,3]:
			if heads[a]==4 or heads[b]==4: continue
			var p: int = m.lanes[a][heads[a]]
			var f: int = m.lanes[b][heads[b]]
			var score := 3 if p==f else 1
			if f==m.bay: score += 1
			for j in range(1,m.stops.size()):
				if [p,last] in [[m.stops[j-1],m.stops[j]],[m.stops[j],m.stops[j-1]]]: score += 3
			heads[a] += 1
			heads[b] += 1
			best = maxi(best,score+maximum(m,heads,f))
			heads[a] -= 1
			heads[b] -= 1
	return best

func check_deals():
	var totals := []
	var orders := {}
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var m = c.connections
			for n in range(1,4):
				m.number = n
				m.prepare(c)
				assert(m.lanes[0][0]!=m.lanes[1][0] and m.lanes[2][0]!=m.lanes[3][0])
				var at: Array = m.initial()
				var target: int = m.solve(c,at)[0]
				if not orders.has(m.stops):
					assert(maximum(m,[0,0,0,0],-1)==target)
					orders[m.stops] = true
				for j in 8:
					at = m.step(c,at,m.solve(c,at)[1])
				assert(at[5]==target and at.slice(0,4)==[4,4,4,4])
				totals.append(target)
				if n==3 and m.stops.size()==2:
					m.history = [0,0,0,0,3,3,3,3]
					assert(m.fee(m.stops[0])==2 and m.fee(m.stops[1])==1)
	print("Mesa connections ",totals.size()," deals, ",orders.size()," lines, ",totals.min()," to ",totals.max())
	assert(orders.size()==12 and totals.min()<totals.max())

func run():
	if not render: check_deals()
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
	c.built = [0,1,2,0,0,2,0,1,2]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var m = c.connections
	var f = c.cable
	ui.open("works_ledger")
	case_key(KEY_M)
	case_key(KEY_P)
	assert(ui.page=="mesa_line")
	for i in 3:
		f.setup(c,i)
		while f.state!=f.goal: assert(f.play(f.hint()))
		f.complete()
		if i==0:
			ui.open("mesa_line")
			await shot("mesa-passengers")
			case_key(KEY_P)
		else: case_key(KEY_N)
		assert(ui.page=="mesa_connections" and m.number==i+1)
		if not i: await shot("connection-start")
		case_key(KEY_1)
		case_key(KEY_Z)
		assert(not m.plan)
		for j in 8:
			case_key(KEY_H)
			assert(root.gui_get_focus_owner().name=="NextChapter")
			case_key(KEY_1+m.hint)
			if j==2 and not i: await shot("connection-link")
		assert(reload_game(s).council.connections.pack()==m.pack())
		if not i:
			await shot("connection-plan")
			case_key(KEY_D)
			assert(game.driver)
			for tick in 3000:
				if game.driver: game.driver.delegate()
				game._process(.06)
				if not game.driver and not game.moving: break
			assert(m.history.size()==1 and ui.chapter.keys[0]==-26 and s.register.entries[0].charges.has("Mesa connections"))
			assert(reload_game(s).council.connections.pack()==m.pack())
			case_key(KEY_1)
		case_key(KEY_C)
		assert(c.dispatcher.banner)
		for tick in 24000:
			if not game.driver and not game.moving and not c.dispatcher.banner: break
			game._process(.06)
		assert(m.history.size()==8 and m.gold==i+1 and ui.page=="mesa_connections")
		assert(game.mesa_line.porches.count==i+1)
		if not i: await shot("connection-gold")
		var saved = reload_game(s)
		assert(saved.council.connections.pack()==m.pack())
		var rebuilt = game.MesaLine.new()
		rebuilt.build(game.mesa_line.stops)
		rebuilt.decorate(saved.council.connections)
		assert(rebuilt.porches.count==i+1)
		rebuilt.free()
		var receipt := {}
		saved.pair_quote(m.sponsor(),m.sponsor(),receipt)
		assert(receipt.get("Mesa passengers",0)==1)
		if i<2:
			case_key(KEY_N)
			assert(m.number==i+1)
	case_key(KEY_N)
	assert(m.number==4 and m.fee(0)==1 and m.fee(1)==1 and m.fee(2)==1)
	case_key(KEY_ESCAPE)
	assert(ui.page=="mesa_line")
	for bad in [[2,1,[4],[]],[1,0,[],[0,0,0,0,0]],[1,1,[],[]]]:
		var trial = m.get_script().new()
		trial.restore(c,bad,s.day)
		assert(trial.pack()==[1,0,[],[]])
	DirAccess.remove_absolute(slot)
	game.free()
	print("Mesa connections tests passed")
	quit()
