extends "res://tests/town_plans.gd"

func shot(title: String):
	await capture(title)
	if render:
		var panel = ui.sheet.get_parent()
		assert(root.get_visible_rect().encloses(panel.get_global_rect()),str(title," ",panel.get_global_rect()))

func check(s,g):
	var totals := []
	var cases := 0
	var different := 0
	for partner in range(-1,3):
		s.council.plans.partner = partner
		s.council.plans.links = 7
		for home in 3:
			for delta in [1,2]:
				g.open(ui,home)
				g.target = (home+delta)%3
				case_key(KEY_P)
				var lengths := []
				for row in g.pair.offers:
					var v = g.trial(s)
					for line in g.pair.approach: v.arrive(s,v.LINES[line],[])
					v.partnership = row.choice.duplicate()
					assert(v.invest(s,g.target,solve(g.target,0)))
					assert(v.goal()==row.choice[1] and v.first.target==row.choice[2] and not v.partnership)
					assert(v.opening==row.path)
					for line in row.path:
						assert(v.suggestions(s)[0]==line)
						v.arrive(s,v.LINES[line],[])
					assert(not v.opening and not v.missing(v.goal()).max())
					var cost: Array = v.price(v.goal())
					for i in 3: assert(v.stock[i]-cost[i]==row.left[i])
					lengths.append(row.path.size())
					totals.append(row.path.size())
					cases += 1
				if lengths.max()!=lengths.min(): different += 1
				case_key(KEY_ESCAPE)
	s.council.plans.partner = -1
	s.council.plans.links = 0
	print("Two works ",cases," plans, ",totals.min()," to ",totals.max()," trains, ",different," comparisons with different lengths")
	assert(cases==96 and different>0)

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
	if not render: check(s,g)
	ui.open("council")
	press("Red Bluff")
	case_key(KEY_P)
	assert(ui.page=="opening_pair" and not g.route)
	await shot("two-works-preview")
	case_key(KEY_ESCAPE)
	assert(not pair.draft and not g.route and c.home<0)
	press("P    Two works")
	case_key(KEY_3)
	assert(pair.draft==[1,2,0] and g.route and not c.partnership)
	var planner = ui.chapter.board.planner
	planner.begin(ui)
	assert(planner.draft.slice(0,2)==[1,2])
	planner.close(ui,false)
	await shot("two-works-accept")
	press("Confirm permanent home")
	assert(c.partnership==[1,2,0] and c.opening==pair.approach)
	var saved_pair: Array = c.partnership
	c.partnership = [1,1,0]
	planner.prepare(ui)
	assert(planner.draft.slice(0,2)==[1,1])
	c.partnership = saved_pair
	var restored = reload_game(s)
	assert(restored.council.partnership==c.partnership)
	restored.council.prioritize(2)
	assert(not restored.council.partnership)
	for bad in [[1,0,2],[1,2,1],[2,1,0],[1,2,false],[],4]:
		assert(not c.Pair.valid(c,bad))
	dispatch(s,2)
	assert(not c.opening and c.partnership)
	for line in pair.approach: dispatch(s,line)
	assert(c.invest(s,1,solve(1,0)))
	assert(c.goal()==2 and c.first.target==0 and c.opening)
	game.build_shop(4)
	game.refresh()
	restored = reload_game(s)
	assert(restored.council.opening==c.opening and restored.council.first.target==0)
	ui.open("council")
	await shot("two-works-council")
	case_key(KEY_P)
	assert(ui.page=="opening_pair")
	await shot("two-works-live")
	press("2    Serve")
	assert(not ui.page and c.first.target==2 and c.goal()==1 and c.opening==pair.offers[1].path)
	assert(c.report.begins_with("Ice house next"))
	await capture("two-works-ticket")
	var routes: Array = c.opening.duplicate()
	for line in routes:
		assert(ui.chapter.keys[0]==line,str(ui.chapter.keys," ",line))
		case_key(KEY_1)
		assert(game.driver)
		case_key(KEY_ESCAPE)
		for tick in 1800:
			game._process(.06)
			if not game.driver and not game.moving: break
		assert(s.register.entries[0].train==c.LINES[line])
		assert(reload_game(s).council.opening==c.opening)
	assert(not c.missing(1).max() and not c.opening)
	assert(c.invest(s,1))
	game.build_shop(4)
	game.refresh()
	assert(game.mesa_line.stops==[1])
	DirAccess.remove_absolute(slot)
	game.free()
	print("Opening pair tests passed")
	quit()
