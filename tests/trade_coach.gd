extends "res://tests/tour_loans.gd"

class Rosettes extends "res://spring_windows.gd":
	func lapel(pin: Vector3,city: int):
		for side in [-1,1]:
			part(pin+Vector3(side*.009,-.025,0),Vector3(.014,.053,.005),RIBBON[city],Vector3(0,0,side*.27))
		for k in 6:
			part(pin+Vector3(.013,0,.003).rotated(Vector3.BACK,k*TAU/6),Vector3(.019,.019,.009),RIBBON[city],Vector3.ZERO,2)
		part(pin+Vector3(0,0,.009),Vector3(.017,.017,.007),BRASS,Vector3.ZERO,2)

func profile_pins(view):
	var old := Rosettes.new()
	old.relief_base = view.relief_base
	old.destinations = view.destinations
	old.exchange = view.exchange
	old.trade_rank = view.trade_rank
	old.build(view.seats)
	view.get_parent().add_child(old)
	var prior: int = game.quality
	for tier in 3:
		game.quality = tier
		game.configure()
		game.update_view()
		view.hide()
		old.hide()
		var empty := await freight_counters()
		old.show()
		var before := await freight_counters()
		old.hide()
		view.show()
		var after := await freight_counters()
		print("Ribbon tier ",tier," empty ",empty," rosettes ",before," pins ",after)
		assert(after[0]==before[0] and after[0]==empty[0]+4)
		assert(after[1]<before[1] and after.slice(2)==before.slice(2))
		await capture("ribbons-%d"%tier)
	old.free()
	game.quality = prior
	game.configure()
	game.update_view()

func survey_trade():
	var book = preload("res://town_stories.gd").new()
	var checked := 0
	var shorter := 0
	var longer := 0
	var stories := 0
	for home in 3:
		for mask in [0,7,21,42,56,63]:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((mask>>i)&1))%3)
				if i%2: c.built.append(home)
			var o = c.outings
			for town in 3:
				if town not in c.built: continue
				c.winter.supplied = [town]
				for other in 3:
					if other==town: continue
					c.orders.sent[town] = [other]
					c.tour.linked[town] = 1
					assert(o.relief_route(c)==o.RELIEF)
					c.tour.linked[town] = 0
					assert(o.relief_route(c)==o.HOMEWARD+(1<<other))
					assert(not o.relief_links(c,other))
					assert(not o.valid_relief(c,o.HOMEWARD+(1<<(3-other-town))))
					var trips: Array = book.trips(c)
					assert(trips.size()==1 and trips.front().line==c.orders.corridor(c,town,other))
					var trip: Dictionary = trips.front()
					o.prepare(c,trip.host,o.relief_route(c))
					for line in trip.path: o.arrive(c,line,[])
					var yard = c.winter
					var reward := [yard.swing_line,yard.breakfast.seed_train,yard.fiddle_line]
					assert(reward[town]==trip.line and reward.count(-1)==2)
					assert(not book.available(c))
					c.winter = yard.get_script().new()
					c.winter.supplied = [town]
					stories += 1
					for host in 3:
						o.prepare(c,host,o.RELIEF)
						var old: int = o.target
						o.prepare(c,host,o.relief_route(c))
						checked += 1
						if o.target<old: shorter += 1
						if o.target>old: longer += 1
					c.orders.sent[town] = []
	print("Spring trading partners ",stories," homecomings, ",shorter," shorter, ",longer," longer across ",checked," outings")
	assert(shorter>0 and longer==0)

func run():
	if not render: survey_trade()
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
	c.built = [1,1,0,1,1,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var book = ui.chapter.board.planner.stories
	var w = c.winter
	var o = c.outings
	assert(not book.available(c) and not c.tour.relay_stops)
	assert(w.relief_targets(c)[1][0]==8)
	dispatch(s,1)
	assert(c.orders.settle(s,1,0,0)!="")
	assert(book.available(c) and w.relief_targets(c)[1][0]==7)
	ui.open("winter")
	case_key(KEY_T)
	assert(ui.page=="town_stories" and book.choices==[1])
	await shot("trade-invite")
	case_key(KEY_1)
	assert(w.job==1)
	ui.close()
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	assert(c.orders.spring_invite(c,1) and not c.orders.spring_invite(c,0))
	c.orders.offer(ui,1)
	await shot("trade-spring")
	ui.close()
	ui.open("winter")
	case_key(KEY_T)
	assert(book.choices.size()==1 and book.choices.front().line==3)
	case_key(KEY_1)
	assert(ui.page=="spring_plan" and o.plan.steps)
	var steps: Array = o.plan.steps.duplicate()
	var frozen = reload_game(s)
	var v = frozen.council
	v.orders.sent[1].append(2)
	var later = reload_game(frozen).council
	assert(later.outings.charter==o.HOMEWARD+1 and later.outings.relief_route(later)==o.HOMEWARD+5)
	assert(later.outings.plan.steps==steps and later.outings.target==o.target)
	await shot("trade-coach")
	assert(steps==[3])
	case_key(KEY_D)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	var view = cab.spring_view
	assert(view and view.trade_rank==0 and view.trade_stop==0)
	assert("Apple crates" in cab.label.text)
	await shot("trade-apples")
	if render and "--profile" in OS.get_cmdline_user_args(): await profile_pins(view)
	var event := InputEventMouseButton.new()
	event.pressed = true
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = game.camera.unproject_position(view.to_global(view.pin_position(0)))
	view.click_window(event)
	assert(view.reading_pin and view.chosen==0 and "Apple crates → Red Bluff" in cab.report.text)
	await shot("ribbon-trade")
	case_key(KEY_RIGHT)
	assert(view.reading_pin and view.chosen==1 and "Seedlings waiting" in cab.report.text)
	case_key(KEY_R)
	assert(not view.reading_pin and cab.label.text==view.TRADE_TALK[1][0][1])
	case_key(KEY_R)
	case_key(KEY_LEFT)
	assert(view.reading_pin and view.chosen==0)
	case_key(KEY_R)
	for i in 3:
		case_key(KEY_1+i)
		assert(cab.label.text==view.TRADE_TALK[1][0][i])
		for tick in 12: game._process(1./24.)
		if i==1: await shot("trade-school")
	case_key(KEY_P)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving)
	assert(w.breakfast.seed_train==3 and not book.available(c))
	assert(reload_game(s).council.winter.breakfast.seed_train==3)
	assert(not c.tour.relay_stops)
	game.free()
	if render:
		for frame in 36: await RenderingServer.frame_post_draw
	await process_frame
	print("Trade coach tests passed")
	quit()
