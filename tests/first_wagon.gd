extends "res://tests/opening_pair.gd"

func compare(s,g):
	var pair = g.pair
	var cases := 0
	var changed := 0
	var routes := 0
	for partner in range(-1,3):
		s.council.plans.partner = partner
		for home in 3:
			for delta in [1,2]:
				g.open(ui,home)
				g.target = (home+delta)%3
				case_key(KEY_P)
				for offer in pair.offers:
					var results := []
					for ticket in 2:
						for store in [false,true]:
							var forecast = pair.wagon_run(offer,ticket,store)
							var v = g.trial(s)
							v.partnership = offer.choice+[ticket]
							for line in pair.approach: v.arrive(s,v.LINES[line],[])
							assert(v.invest(s,g.target,solve(g.target,0)))
							assert(v.shift.future==ticket and v.shift.ticket==-1)
							for line in offer.path: v.arrive(s,v.LINES[line],[])
							var second: int = offer.choice[1]
							assert(v.invest(s,second,solve(second,0) if second!=g.target else null))
							assert(v.shift.ticket==ticket and v.shift.future==-1)
							for line in forecast.path:
								if v.shift.step==1: v.shift.shop.diverted = store
								assert(v.shift.next(v)==line)
								v.arrive(s,v.LINES[line],[])
							assert(v.stock==forecast.stock and v.missing(home)==forecast.need)
							assert(v.shift.step==2 and (v.shift.shop.owner>=0)==store)
							results.append(forecast.need)
							cases += 1
					if results[0]!=results[2]: changed += 1
					if results[0]!=results[1] or results[2]!=results[3]: routes += 1
				case_key(KEY_ESCAPE)
	s.council.plans.partner = -1
	assert(cases==384 and changed and routes)
	print("Wagon forecasts ",cases,", changing ticket affects ",changed," of 96, store changes ",routes)

func run():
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
	game.build_shop(4)
	game.refresh()
	var g = ui.chapter.board.guide
	var pair = g.pair
	if not render: compare(s,g)
	ui.open("council")
	press("Red Bluff")
	case_key(KEY_P)
	await shot("wagon-entry")
	case_key(KEY_F)
	assert(pair.wagons)
	await shot("wagon-normal")
	case_key(KEY_R)
	assert(pair.store)
	await shot("wagon-store")
	case_key(KEY_ESCAPE)
	assert(not pair.wagons and not c.partnership)
	press("F    Compare wagons")
	case_key(KEY_7)
	assert(pair.draft==[1,2,0,1] and ui.page=="home_preview")
	await shot("wagon-draft")
	press("Confirm permanent home")
	assert(reload_game(s).council.partnership==pair.draft)
	for line in pair.approach: dispatch(s,line)
	assert(c.invest(s,1,solve(1,0)))
	assert(c.shift.future==1)
	var saved = reload_game(s).council
	assert(saved.shift.future==1)
	saved.prioritize(1)
	assert(saved.shift.future==-1)
	game.refresh()
	ui.open("council")
	case_key(KEY_P)
	case_key(KEY_F)
	await shot("wagon-live")
	var report: Dictionary = pair.wagon_run(pair.offers[1],0,false)
	case_key(KEY_2)
	assert(c.goal()==1 and c.shift.future==0 and c.first.target==2)
	for line in c.opening.duplicate(): dispatch(s,line)
	assert(c.invest(s,1))
	assert(c.shift.future==-1 and c.shift.ticket==0 and c.shift.step==0)
	assert(reload_game(s).council.shift.ticket==0)
	game.refresh()
	ui.open("founders_shift")
	await shot("wagon-reserved")
	ui.close()
	for line in report.path:
		assert(c.suggestions(s).front()==line)
		dispatch(s,line)
	assert(c.stock==report.stock and c.missing(0)==report.need and c.shift.shop.owner<0)
	DirAccess.remove_absolute(slot)
	game.free()
	print("First wagon tests passed")
	quit()
