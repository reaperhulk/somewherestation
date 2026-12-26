extends "res://tests/workshop_car.gd"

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
	assert(c.found(s,0))
	c.built = [1,1]
	var f = c.shift
	var visit = game.wagon_visit
	game.build_shop(4)
	game.refresh()
	ui.open("founders_shift")
	case_key(KEY_W)
	assert(visit.car and not game.transfer_car and visit.car.wagon_number==1)
	assert(visit.car.manifest==[3,0,0] and f.ticket==-1)
	await capture("founders-iron")
	case_key(KEY_1)
	assert(visit.car.wagon_number==2 and f.ticket==-1)
	visit.wave(game,3.)
	await capture("founders-hands")
	case_key(KEY_W)
	assert(visit.close and visit.car.wagon_number==2)
	await capture("founders-plate")
	case_key(KEY_ESCAPE)
	assert(ui.page=="founders_shift" and f.ticket==-1 and not visit.car)
	press("W    Compare wagons")
	ui.chapter.trains[0].pressed.emit()
	ui.chapter.trains[1].pressed.emit()
	assert(f.ticket==1 and not visit.car and ui.page=="founders_shift")
	ui.close()
	dispatch(s,f.next(c))
	assert(f.step==1)
	game.refresh()
	ui.open("founders_shift")
	case_key(KEY_W)
	assert(visit.car.manifest==f.payload(c))
	case_key(KEY_1)
	assert(visit.car.manifest==[0,0,2] and not f.shop.diverted)
	await capture("founders-divert")
	case_key(KEY_ENTER)
	assert(f.shop.diverted and not visit.car and reload_game(s).council.shift.shop.diverted)
	f.deck.setup(c)
	for move in f.deck.solve(1).slice(0,5): assert(f.deck.place(move))
	case_key(KEY_W)
	assert(visit.car.star_supply==1 and visit.car.manifest==f.payload(c))
	await capture("founders-packed")
	case_key(KEY_ESCAPE)
	ui.close()
	var cab = launch(f.next(c))
	assert(game.transfer_car.wagon_number==2 and game.transfer_car.manifest==[0,2,2])
	case_key(KEY_W)
	await capture("founders-running")
	case_key(KEY_ESCAPE)
	home()
	f.clear()
	c.built = [1,2,0]
	c.yard.host = 1
	c.yard.origin = 0
	game.refresh()
	assert(game.transfer_car and game.transfer_car.visible)
	ui.open("founders_shift")
	case_key(KEY_W)
	assert(not game.transfer_car.visible and visit.car.source=="Co-op")
	await capture("founders-coop")
	ui.open("council")
	assert(not visit.car and game.transfer_car.visible)
	ui.chapter.enabled = false
	ui.open("founders_shift")
	case_key(KEY_W)
	assert(visit.car and ui.chapter.visible)
	game.focus += Vector3.RIGHT
	game.update_view()
	assert(not visit.car and game.transfer_car.visible)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Wagon visit tests passed")
	quit()
