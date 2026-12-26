extends "res://tests/clock_reload.gd"

func audit():
	var checked := 0
	for home in 3:
		for mask in 8:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			c.plans.links = mask
			var study = c.plans.choices
			study.calculate(c)
			assert(c.plans.partner<0 and c.plans.host<0 and not c.built and not c.tour.queues[0])
			for row in study.rows:
				var p = c.plans.get_script().new()
				p.partner = row[0]
				p.links = mask
				assert(row[2].size()==(3 if p.linked(row[0],row[1]) else 4))
				var v = preload("res://works_plan.gd").new().projected(c)
				v.plans = p
				for i in row[2].size():
					assert(p.route_to(row[1])==row[2].slice(i))
					p.arrive(v,row[2][i],[])
				assert(p.host==row[1])
				v.tour = v.tour.get_script().new()
				v.tour.prepare(v)
				assert(v.tour.remaining([0,0])==row[3][0])
				v.tour.select_schedule(true)
				assert(v.tour.remaining([0,0])==row[3][1])
				checked += 1
	print("Verified ",checked," freight forecasts")

func start_game(s):
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.open("town_plans")

func run():
	audit()
	var s = opening_trip(0)
	joint(s,0,1)
	start_game(s)
	var p = s.council.plans
	await capture("freight-before")
	case_key(KEY_F)
	assert(ui.page=="freight_choices")
	case_key(KEY_H)
	assert(p.choices.home==1 and s.council.home<0)
	case_key(KEY_4)
	await capture("freight-compare")
	assert(p.focus<0 and p.partner<0 and p.choices.selected==3)
	case_key(KEY_ESCAPE)
	assert(ui.page=="town_plans")
	press("F    Compare")
	case_key(KEY_1)
	case_key(KEY_P)
	assert(ui.page=="" and p.target==1 and p.focus==0 and p.partner<0)
	assert(reload_game(s).council.plans.target==1)
	ui.open("town_plans")
	await capture("freight-pinned")
	ui.close()
	joint(s,0,2)
	assert(p.partner==0 and p.target==1 and reload_game(s).council.plans.target==1)
	game.free()
	await process_frame
	s = opening()
	s.celebrated = true
	s.funds = 220
	var c = s.council
	assert(c.found(s,2))
	start_game(s)
	p = c.plans
	case_key(KEY_F)
	case_key(KEY_6)
	case_key(KEY_P)
	assert(ui.page=="freight_contract" and p.partner<0 and p.target<0)
	press("Sign permanently")
	assert(s.funds==130 and p.partner==2 and p.target==1)
	dispatch(s,2)
	dispatch(s,4)
	assert(p.visits[0]==1 and p.target==1)
	game.refresh()
	ui.open("exchange")
	await capture("freight-redirect")
	case_key(KEY_P)
	assert(p.target<0 and p.visits[0]==1)
	case_key(KEY_P)
	assert(p.target==0 and p.route_to(p.target)==[2,4])
	case_key(KEY_P)
	assert(p.target==1)
	var copy = reload_game(s)
	assert(copy.council.plans.target==1)
	for line in [2,5,2,5]:
		assert(copy.council.suggestions(copy).front()==line)
		dispatch(copy,line)
	assert(copy.council.plans.host==1 and copy.council.plans.target<0)
	game.free()
	DirAccess.remove_absolute(slot)
	print("Freight choices tests passed")
	quit()
