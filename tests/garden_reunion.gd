extends "res://tests/first_evening.gd"

func trip(town: int,count: int):
	case_key(KEY_D)
	var cab = game.driver
	assert(cab)
	for tick in 500:
		if not cab.junction: break
		game._process(.03)
	assert(cab.spring_seats.size()==count)
	assert(cab.spring_seats[0][2]==town)
	assert(ui.s.register.entries[0].charges["First workshop"]==(6 if count==3 else 3))
	case_key(KEY_P)
	assert(cab.spring_view.garden)
	for i in count:
		case_key(KEY_1+i)
		var person: int = cab.spring_seats[i][0]
		assert(cab.label.text==cab.spring_view.Tickets.REPLIES[town][person])
	if count==3: await capture("reunion-local")
	case_key(KEY_P)
	case_key(KEY_ESCAPE)
	for tick in 3000:
		if not game.moving: break
		game._process(.06)
	assert(not game.moving)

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
	setup_year(s)
	var c = s.council
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	game.build_shop(4)
	var w = c.coach
	w.begin(c,22)
	var par: int = w.par
	w.begin(c,-1)
	w.works.record(22,par+2,par)
	game.refresh()
	var box = game.headgate.cabinet
	assert(box.selected==6 and box.fare==3)
	ui.open("last_coach")
	press("Keepsake cabinet")
	case_key(KEY_ENTER)
	assert(ui.page=="keepsakes")
	await shot("reunion-invitation")
	await trip(1,1)
	dispatch(s,0)
	assert(not w.aboard)
	for i in 6:
		w.begin(c,i)
		w.record(w.par)
		w.begin(c,-1)
	w.works.record(22,par,par)
	var copy = reload_game(s)
	assert(copy.council.coach.works.local_fee(1)==6)
	game.refresh()
	box = game.headgate.cabinet
	assert(box.fare==6 and box.best==par)
	assert(game.headgate.batches.size()==5)
	game.refresh()
	assert(game.headgate.cabinet==box)
	box.visit(ui)
	await capture("reunion-cabinet")
	var point: Vector2 = game.camera.unproject_position(game.headgate.to_global(box.slot(6)))
	assert(box.pick(game,point)==6)
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = point
		click.pressed = down
		game._unhandled_input(click)
	assert(ui.page=="keepsakes" and box.selected==6)
	case_key(KEY_RIGHT)
	assert(box.selected==0)
	case_key(KEY_LEFT)
	assert(box.selected==6)
	case_key(KEY_ESCAPE)
	case_key(KEY_7)
	await shot("reunion-letter")
	await trip(1,3)
	w.begin(c,0)
	dispatch(s,1)
	assert(not w.aboard)
	w.begin(c,-1)
	# Compare the other two founders in the same completed garden.
	for town in [0,2]:
		c.home = (town+1)%3
		c.built = [town,town,c.home,town,town,c.home,(town+2)%3,town,c.home]
		w.works.best.fill(0)
		w.works.gold.fill(false)
		w.begin(c,21+town)
		par = w.par
		w.begin(c,-1)
		for extra in [1,0]:
			w.works.record(21+town,par+extra,par)
			game.refresh()
			box = game.headgate.cabinet
			assert(box.founder==town and box.fare==(3 if extra else 6))
			box.visit(ui)
			if not extra: await capture("reunion-cabinet-%d"%town)
			case_key(KEY_7)
			await shot("reunion-%d-%d"%[town,extra])
			ui.close()
			dispatch(s,town)
			assert(w.aboard.size()==(1 if extra else 3))
			for ticket in w.aboard:
				assert(ticket[2]==town and ticket[3]==box.Tickets.REUNION)
				assert(box.Tickets.line(ticket)==box.Tickets.REPLIES[town][ticket[0]])
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Garden reunion tests passed")
	quit()
