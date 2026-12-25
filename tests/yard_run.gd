extends "res://tests/shared_trains.gd"

func audit():
	var tables := {}
	var total := 0
	var cheaper := 0
	var shifted := 0
	var peak := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var key := [c.built.count(0),c.built.count(1)]
			if not tables.has(key):
				c.winter.prepare(c)
				tables[key] = c.winter
			var j = preload("res://joint_service.gd").new()
			j.forecast = c.get_script().new()
			j.forecast.built = c.built.duplicate()
			j.forecast.home = home
			j.forecast.winter = tables[key]
			j.compare(c,-1)
			var base: Array = j.offers.duplicate()
			for partner in 3:
				c.plans.partner = partner
				j.compare(c,-1)
				for i in j.offers.size():
					var item: Dictionary = j.offers[i]
					c.outings.prepare(c,item.host)
					var w = c.winter
					w.plan = item.plan
					w.held = item.held
					var shunts: Array = w.switches(c)
					assert(shunts.size()==item.shunts and item.total==5-shunts.size()+item.left)
					assert(item.total<=base[i].total and item.shared+item.left==c.outings.target)
					for n in item.plan.size():
						var line: int = item.plan[n]
						if n in shunts:
							assert(line==partner and (item.held&(1<<n) or not c.outings.riders(c,c.outings.at,line)))
						elif not (item.held&(1<<n)): c.outings.arrive(c,line,[])
					assert(c.outings.history.size()==item.shared)
					c.outings.host = -1
					if item.total<base[i].total: cheaper += 1
					if item.plan!=base[i].plan: shifted += 1
					peak = maxi(peak,base[i].total-item.total)
					total += 1
	print("Joint crew ",cheaper," cheaper, ",shifted," changed routes of ",total,", largest saving ",peak)
	assert(total==5184 and cheaper and shifted)

func run():
	if not render and "--quick" not in OS.get_cmdline_user_args(): audit()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,2,1,0]
	c.plans.partner = 0
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	var o = c.outings
	var crew = c.dispatcher
	var j = ui.chapter.board.joint
	ui.open("council")
	press("Pair winter")
	await capture("yard-run-offers")
	var pick: Dictionary = j.offers[0]
	for offer in j.offers:
		if offer.shunts>pick.shunts: pick = offer
	assert(pick.shunts>0)
	j.inspect(ui,j.offers.find(pick))
	press("Show timetable")
	await capture("yard-run-plan")
	press("Use this timetable")
	var board = ui.sheet.get_node("WinterBoard")
	assert(board.yard_run.visible and pick.shunts==w.switches(c).size())
	w.credit = true
	board.refresh()
	await capture("yard-run-board")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	var day: int = s.day
	var pos: Array = board.prediction.pos
	var runs: int = w.plan.size()-pick.shunts
	case_key(KEY_J)
	assert(crew.banner and crew.total==runs and (game.driver or game.moving))
	advance()
	assert(not crew.banner and not crew.switching and w.job<0 and w.credit)
	assert(s.day==day+runs and o.at==pos and o.history.size()==pick.shared)
	var copy = reload_game(s).council
	assert(copy.winter.pack()==w.pack() and copy.outings.pack()==o.pack() and not copy.dispatcher.banner)
	while o.host>=0: dispatch(s,o.suggest(c))
	assert(o.gold[pick.host])
	ui.open("winter")
	press(c.NAMES[(pick.town+1)%3])
	board = ui.sheet.get_node("WinterBoard")
	case_key(KEY_J)
	assert(not crew.banner)
	# A complete circuit of the partner siding gives the
	# dispatcher consecutive free moves before its first departure.
	for i in w.sizes[0]: case_key(KEY_1)
	while board.at!=w.goal and w.plan.size()<18: case_key(KEY_1+w.economical(board.at))
	assert(board.yard_run.visible)
	var booked: int = w.plan.size()-w.switches(c).size()
	day = s.day
	case_key(KEY_J)
	assert(crew.banner and crew.total==booked and crew.departures==1)
	crew.banner.pressed.emit()
	advance()
	assert(s.day==day+1 and not crew.banner and not crew.switching and w.credit)
	assert(reload_game(s).council.winter.pack()==w.pack())
	ui.open("winter")
	var left: int = w.plan.size()
	case_key(KEY_C)
	advance()
	assert(w.job<0 and s.day==day+1+left)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Yard run tests passed")
	quit()
