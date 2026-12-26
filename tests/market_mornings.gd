extends "res://tests/market_days.gd"

func compare():
	var f = preload("res://market_forecast.gd").new()
	var shifts := 0
	var savings := []
	var days := 0
	for home in 3:
		for n in 7:
			var winners := []
			for side in [1,2]:
				var c = preload("res://valley_council.gd").new()
				c.home = home
				c.built = [home,home,home]
				for i in 6: c.built.append((home+1+int(i>=n))%3)
				c.Contract.restore(c,[home,(home+side)%3,2])
				var m = c.markets
				m.prepare(c)
				f.side = side
				var row := []
				for town in 3:
					var total := 0
					m.supplier = town
					for day in 6:
						m.begin(day)
						assert(m.state.size()==2+mini(c.built.count(m.patron)/2,2))
						var count: int = m.targets[town][day]
						assert(count>0 and count<=m.LIMIT)
						for i in count:
							var route: Array = m.search(day,town,m.forecast(m.plan))
							assert(route[0]==count-i)
							m.plan.append(route[1])
						assert(m.solved())
						total += count
						days += 1
					row.append(total)
					savings.append(f.TOTALS[home][n][town]-total)
				assert(row==f.totals(home,n))
				winners.append([0,1,2].filter(func(t):return row[t]==row.min()))
			if winners[0]!=winners[1]: shifts += 1
	print(days," markets. Trains saved ",savings.min()," to ",savings.max()," winner changes ",shifts)
	assert(shifts>0 and savings.min()>=0)

func shot(title: String):
	await capture(title)
	await process_frame
	await process_frame
	assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func run():
	if not render: compare()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	game.build_shop(4)
	game.refresh()
	var p = ui.chapter.board.planner
	ui.open("council")
	press("Red Bluff")
	press("Nine works")
	var draft: Array = p.draft.duplicate()
	case_key(KEY_M)
	assert(p.freight.side==0)
	case_key(KEY_L)
	assert(p.freight.side==1)
	await shot("morning-left")
	press("R    Silver Bend")
	assert(p.freight.side==2)
	await shot("morning-right")
	case_key(KEY_N)
	assert(p.freight.side==0)
	case_key(KEY_ESCAPE)
	assert(p.draft==draft and not s.council.contract)
	ui.close()
	setup_year(s)
	var c = s.council
	c.Contract.restore(c,[0,1,2])
	var m = c.markets
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	for i in 6:
		c.coach.begin(c,i)
		c.coach.record(c.coach.par)
	c.coach.begin(c,-1)
	game.refresh()
	ui.open("market_days")
	await shot("morning-depot")
	case_key(KEY_3)
	assert(m.opening==[0,1,1,1] and m.supplier==2)
	await shot("morning-days")
	case_key(KEY_1)
	assert(m.state==m.opening and game.market_car.slots==[1,1,1])
	await shot("morning-load")
	case_key(KEY_P)
	case_key(KEY_1)
	assert(m.plan==[0] and reload_game(s).council.markets.pack()==m.pack())
	var old = m.get_script().new()
	var legacy: Array = m.pack().slice(0,10)
	legacy[3] = [0]
	legacy[9] = 5
	old.restore(c,legacy)
	assert(old.opening==[0] and old.plan==[0] and old.brakes==5 and old.patron==-1)
	var saved = old.get_script().new()
	saved.restore(c,old.pack())
	assert(saved.targets==old.targets and saved.patron==-1)
	ui.close()
	for day in 6:
		m.begin(day)
		assert(m.state==[0,1,1,1])
		var count: int = m.targets[2][day]
		for i in count:
			m.pending = m.search(day,2,m.state)[1]
			dispatch(s,m.pending)
		assert(m.best[day]==count and m.job==-1)
	assert(reload_game(s).council.markets.pack()==m.pack())
	game.refresh()
	ui.open("sunday_book")
	await shot("morning-book")
	var book = preload("res://sunday_book.gd")
	assert(ui.sheet.find_children("*","Label",true,false).any(func(l):return l.text==book.TICKETS[1][2]))
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Market mornings tests passed")
	quit()
