extends "res://tests/engine_route.gd"

const Loans = preload("res://tour_loans.gd")
const Routes = preload("res://tour_routes.gd")

func survey():
	var longer := 0
	var varied := 0
	var count := 0
	var elapsed := 0
	for path in 64:
		var c = preload("res://valley_council.gd").new()
		c.home = 0
		for i in 6:
			c.built.append(1+((path>>i)&1))
			if i%2: c.built.append(0)
		c.first.seals = 7^(1<<c.built[0])
		var t = c.tour
		t.prepare(c)
		if path%16==1:
			c.plans.partner = 1
			c.plans.host = 0
		var book = Loans.new()
		var before := Time.get_ticks_msec()
		book.compare(c,Routes.new())
		elapsed = maxi(elapsed,Time.get_ticks_msec()-before)
		assert(book.offers.front().path.size()==t.remaining(t.cursor))
		for offer in book.offers:
			var pos := [0,0]
			var mail := 0
			var links := 0
			var stops: int = 1<<c.winter.engine_home(c.built)
			for line in offer.path:
				mail |= t.connection(pos,line)
				var town: int = t.relay_stop(pos,line)
				if town>=0: links |= 1<<town
				if town>=0: stops |= (1<<town)|(1<<c.built[0])
				pos = t.advance(pos,line)
			assert(links==offer.links)
			assert(pos==[9,9] and mail==offer.mail and stops==offer.stops)
			if path%16==1:
				var w = c.winter
				w.prepare(c)
				w.reach = offer.stops
				for dest in 3:
					w.job = dest
					w.tracks = w.initial(c,dest)
					assert(book.forecast[offer.stops][dest]==minimum(c))
			count += 1
		for town in 3:
			book.focus = town
			var quickest := 999
			var best := 999
			var times := []
			for offer in book.offers:
				if offer.path.size()==book.start: quickest = mini(quickest,book.total(offer))
				best = mini(best,book.total(offer))
				times.append(book.forecast[offer.stops][town])
			if times.max()>times.min(): varied += 1
			if quickest>best:
				longer += 1
	print("Tour loans ",count," offers, ",varied," varied, ",longer," better detours. Slowest ",elapsed," ms")

	assert(longer>0 and varied>0)

func shot(label: String):
	await process_frame
	await process_frame
	assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
	await capture(label)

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
	c.built = [1,1,0,2,2,0,1,2,0]
	c.first.seals = 5
	var t = c.tour
	t.prepare(c)
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	case_key(KEY_F)
	var p = ui.chapter.board.dispatch_map
	assert(ui.page=="tour_routes")
	await shot("loan-mail")
	case_key(KEY_W)
	assert(p.loans and p.loans.offers.size()==2)
	assert(p.loans.total(p.loans.offers[0])==15 and p.loans.total(p.loans.offers[1])==16)
	await shot("loan-fences")
	case_key(KEY_S)
	assert(p.loans.total(p.loans.offers[0])==16 and p.loans.total(p.loans.offers[1])==15)
	await shot("loan-pantry")
	case_key(KEY_ESCAPE)
	assert(not p.loans and not t.plan and not t.relay_stops)
	case_key(KEY_1)
	assert(p.wanted==1)
	case_key(KEY_W)
	assert(p.loans.offers.size()==1 and p.loans.offers[0].mail&1)
	case_key(KEY_W)
	assert(p.wanted==1)
	case_key(KEY_ESCAPE)
	case_key(KEY_1)
	var first: int = t.plan[0]
	case_key(KEY_F)
	case_key(KEY_W)
	case_key(KEY_S)
	var book = p.loans
	var detour: Dictionary = book.offers[1]
	case_key(KEY_2)
	assert(ui.page=="council" and not t.relay_stops and t.plan==[first]+detour.path)
	assert(reload_game(s).council.tour.plan==t.plan)
	ui.close()
	while not c.finished(): dispatch(s,t.plan.front())
	assert(t.runs.size()==12 and t.bonus()==6 and t.post==detour.mail)
	var w = c.winter
	assert(w.begin(c,1) and w.engine_stops(c.built)==detour.stops)
	assert(minimum(c)==book.forecast[detour.stops][1])
	w.engine_used = true
	w.plan = [w.suggest(w.tracks)]
	var previous: Array = w.pack().duplicate(true)
	t.restart(true)
	ui.open("council")
	case_key(KEY_F)
	case_key(KEY_W)
	assert(p.loans.destinations==[1])
	for offer in p.loans.offers:
		assert(p.loans.forecast[offer.stops][1]==minimum(c))
	await shot("loan-charter")
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	assert(w.pack()==previous)
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Tour loans tests passed")
	quit()
