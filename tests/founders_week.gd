extends "res://tests/market_days.gd"

func routes():
	var contract := OS.get_cmdline_user_args().find("--supplier")
	var side := int(OS.get_cmdline_user_args()[contract+1]) if contract>=0 else 0
	assert(side in range(3))
	var totals := [[],[]]
	var distinct := 0
	var launches := 0
	for home in 3:
		for other in [1,2]:
			var a: int = (home+other)%3
			var b: int = 3-home-a
			for count in range(1,7):
				for source in 3:
					var schedules := []
					for kind in 2:
						if (not kind and count==1) or (kind and count==6): continue
						var c := preload("res://valley_council.gd").new()
						c.home = home
						c.built = [a,a if not kind else b,home]
						while c.built.size()<9:
							c.built.append(home if c.built.size()%3==2 else a if c.built.count(a)<count else b)
						if side: c.Contract.restore(c,[home,(home+side)%3,2])
						var m = c.markets
						m.prepare(c)
						m.best = m.targets[source].duplicate()
						m.supplier = source
						var w = m.week
						w.prepare(c,m)
						assert(w.opening.size()<=6 and (not side or m.patron==(home+side)%3))
						assert(w.guild()==(kind==0))
						var total := 0
						for day in 6:
							var n: int = w.targets[day]
							assert(n in range(4,m.LIMIT+1))
							total += n
							var at: Array = w.opening
							for i in n:
								var route: Array = m.search(day+6,source,at)
								assert(route[0]==n-i)
								var line: int = route[1]
								var next: Array = m.step(day+6,source,at,line)
								if line>=3:
									if not at[0]: assert(line==w.first[day])
									if next[0]!=7:
										var skipped := 5-line
										assert(next.slice(-2)==([skipped,skipped] if not kind else [a,b]))
								assert(next.size()<=6)
								at = next
							assert(at[0]==7)
							launches += 1
						totals[kind].append(total)
						schedules.append(w.targets)
					if schedules.size()>1 and schedules[0]!=schedules[1]: distinct += 1
	print("Founders’ Week ",launches," evenings. Guild ",totals[0].min(),"–",totals[0].max()," co-op ",totals[1].min(),"–",totals[1].max()," schedules changed ",distinct)
	assert(distinct>0)

func shot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func prepare_year(s,coop: bool):
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	setup_year(s,false,coop)
	var c = s.council
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	for i in 6:
		c.coach.begin(c,i)
		c.coach.record(c.coach.par)
	c.coach.begin(c,-1)

func run():
	if "--routes" in OS.get_cmdline_user_args():
		routes()
		quit()
		return
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	prepare_year(s,false)
	var c = s.council
	var m = c.markets
	game.build_shop(4)
	m.prepare(c)
	m.supplier = 2
	assert(not m.week.unlocked(m))
	m.best = m.targets[2].duplicate()
	var old: Array = m.pack().duplicate(true)
	assert(old.size()==12)
	game.refresh()
	ui.open("sunday_book")
	await shot("week-invite")
	case_key(KEY_F)
	assert(ui.page=="founders_week")
	await shot("week-guild")
	var week = m.week
	for day in 6:
		case_key(KEY_1+day)
		assert(m.job==day+6)
		case_key(KEY_P)
		var target: int = week.targets[day]
		for i in target:
			case_key(KEY_H)
			assert(m.hint in range(6))
			case_key(KEY_1+m.hint)
			if not day and i==1: await shot("week-orders")
		assert(m.solved())
		if not day:
			await shot("week-plan")
			assert(reload_game(s).council.markets.pack()==m.pack())
			case_key(KEY_C)
			for tick in 20000:
				if not c.dispatcher.banner and not game.driver and not game.moving: break
				game._process(.06)
			assert(m.job<0)
		else:
			ui.close()
			while m.job>=0:
				m.pending = m.plan.front()
				dispatch(s,m.pending)
				if day==1 and m.gift:
					game.park_market()
					assert(game.market_car.double_band and game.market_car.waybill().count("★")==2)
					ui.open("market_days")
					case_key(KEY_W)
					await capture("week-crates")
					game.reset_view()
				assert(reload_game(s).council.markets.pack()==m.pack())
		assert(week.best[day]==target and week.fee(1)==2*(day+1))
		assert(m.best==old[1] and not m.books)
		ui.open("market_days")
		case_key(KEY_F)
		assert(ui.page=="founders_week")
	game.refresh()
	ui.open("founders_week")
	await shot("week-finish")
	case_key(KEY_T)
	var gate = game.headgate
	var village = gate.toys.village
	assert(game.at_toys() and village.here(game) and village.scores==week.best)
	await capture("village-all")
	var counts := []
	for close in [true,false,true]:
		gate.toys.detail(gate,close)
		var count := 0
		for batch in gate.batches.values():
			var n: int = batch.visible_instance_count
			count += (batch.instance_count if n<0 else n)*batch.mesh.get_faces().size()/3
		counts.append(count)
	print("Garden with street ",gate.batches.size()," batches, triangles ",counts)
	assert(counts[0]==counts[2] and counts[0]>counts[1] and gate.batches.size()==5)
	for i in 6:
		tap_toy(village.lot(i))
		assert(village.selected==i and village.here(game))
		await capture("village-"+str(i))
		tap_toy(village.lot(i))
		assert(ui.page=="market_story")
		if i==3: await shot("village-story")
		case_key(KEY_RIGHT)
		assert(village.selected==(i+1)%6 and ui.page=="market_story")
		case_key(KEY_ESCAPE)
		case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	assert(ui.page=="founders_week")
	var receipt := {}
	s.pair_quote(0,1,receipt)
	assert(receipt["Founders’ Week"]==12)
	case_key(KEY_ESCAPE)
	assert(ui.page=="sunday_book")
	var legacy = m.get_script().new()
	legacy.restore(c,old)
	assert(not legacy.week.best.max() and legacy.pack()==old)
	ui.close()
	s = opening()
	game.service = s
	ui.s = s
	prepare_year(s,true)
	c = s.council
	legacy = c.markets
	legacy.restore(c,old)
	game.refresh()
	ui.open("founders_week")
	await shot("week-coop")
	assert(not legacy.week.guild())
	assert(legacy.week.opening==[0,2,0] and legacy.week.targets!=week.targets)
	case_key(KEY_2)
	ui.close()
	while legacy.job>=0:
		legacy.pending = legacy.search(legacy.job,legacy.supplier,legacy.state)[1]
		dispatch(s,legacy.pending)
		if legacy.gift: assert(legacy.state.slice(-2)==[1,2])
		assert(reload_game(s).council.markets.pack()==legacy.pack())
	assert(legacy.week.fee(2)==2 and not legacy.week.fee(1))
	game.refresh()
	assert(game.headgate.toys.village.scores.count(0)==5)
	ui.open("founders_week")
	case_key(KEY_T)
	case_key(KEY_1)
	assert(game.headgate.toys.village.selected==1)
	case_key(KEY_ENTER)
	case_key(KEY_RIGHT)
	assert(ui.page=="market_story" and game.headgate.toys.village.selected==1)
	ui.close()
	legacy.week.best = legacy.week.targets.duplicate()
	legacy.week.best[2] += 1
	game.refresh()
	ui.open("founders_week")
	press("T    Model village")
	assert(game.headgate.toys.village.here(game))
	await capture("village-coop")
	case_key(KEY_3)
	await capture("village-silver")
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	case_key(KEY_1)
	assert(legacy.job==6)
	game.headgate.toys.village.visit(ui)
	case_key(KEY_ESCAPE)
	assert(ui.page=="council")
	DirAccess.remove_absolute(slot)
	game.free()
	print("Founders week tests passed")
	quit()
