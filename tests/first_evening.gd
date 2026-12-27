extends "res://tests/works_evenings.gd"

func check_services():
	for town in 3:
		var c = preload("res://valley_council.gd").new()
		var w = c.coach
		var other := (town+1)%3
		var base := (town+2)%3
		c.home = base
		c.built = [town,other,base,town,other,base,town,other,base]
		var job: int = w.works.FOUNDERS+town
		for i in 3: assert(w.works.unlocked(c,w.works.FOUNDERS+i)==(i==town))
		w.begin(c,job)
		var minimum_trips := minimum(c,w)
		print(w.TITLES[job]," in ",w.par," trains")
		assert(w.par==minimum_trips and w.par<=w.plan.LIMIT)
		var shared := 0
		for n in w.par:
			var answer: Array = w.solve(c,w.state)
			assert(answer[0]==w.par-n)
			w.aboard.clear()
			w.pending = answer[1]
			w.arrive(c,w.line(c,w.state[0],w.pending%4),[])
			if w.aboard.size()>1: shared += 1
			for seat in w.aboard: assert(preload("res://garden_tickets.gd").line(seat))
		assert(shared and w.job==-1 and w.works.local_fee(town)==6 and not w.works.local_fee(other))
		var old = w.get_script().new()
		old.works.restore(c,old,w.works.best.slice(0,9))
		assert(not old.works.best.max())
		var bronze = w.get_script().new()
		var best: Array = w.works.best.duplicate()
		best[9+town] += 1
		best[9+other] = 99
		bronze.works.restore(c,bronze,best)
		assert(bronze.works.local_fee(town)==3 and not bronze.works.local_fee(other))

func run():
	check_services()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	setup_year(s)
	var c = s.council
	var w = c.coach
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	game.build_shop(4)
	game.refresh()
	ui.open("last_coach")
	case_key(KEY_T)
	await shot("first-evening")
	case_key(KEY_4)
	assert(w.job==22)
	await shot("peach-stones")
	case_key(KEY_P)
	var at: Array = w.state
	while not w.home(at):
		var move: int = w.solve(c,at)[1]
		var options: Dictionary = w.choices(c,at)
		case_key(KEY_1+options.keys().find(move))
		at = options[move]
	assert(w.plan.complete(c))
	await shot("peach-plan")
	ui.close()
	var ridden := false
	while w.job>=0:
		var move: int = w.plan.steps.front()
		var after: Array = w.choices(c,w.state)[move]
		var riders: String = w.riders(after)
		if not ridden and "," in riders:
			ui.open("last_coach")
			case_key(KEY_D)
			var cab = game.driver
			assert(cab)
			for tick in 500:
				if not cab.junction: break
				game._process(.03)
			assert(cab.spring_seats.size()>1)
			case_key(KEY_P)
			case_key(KEY_2)
			await capture("peach-riders")
			case_key(KEY_P)
			case_key(KEY_ESCAPE)
			for tick in 3000:
				if not game.moving: break
				game._process(.06)
			ridden = true
		else:
			w.pending = move
			dispatch(s,w.line(c,w.state[0],move%4))
		if w.history.size()==2 or w.job<0:
			var copy = reload_game(s).council.coach
			assert(copy.pack()==w.pack() and copy.state==w.state and copy.plan.steps==w.plan.steps)
	assert(ridden and w.works.local_fee(1)==6)
	for key in [0,4,8,1,5]:
		var bill := {}
		s.pair_quote(key/3,key%3,bill)
		assert(bill.get("First workshop",0)==(6 if key==4 else 0))
	ui.open("works_evenings")
	await shot("peach-home")
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("First evening tests passed")
	quit()
