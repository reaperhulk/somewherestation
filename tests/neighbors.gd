extends "res://tests/desk.gd"

func run():
	if not "--integration" in OS.get_cmdline_user_args():
		quit(1)
		return
	for town in 2:
		await neighbors(town,false)
		await neighbors(town,true)
	print("Neighbors tests passed")
	quit()

func neighbors(town: int, miss: bool):
	var slot := "user://neighbors-%d.cfg"%OS.get_process_id()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	var flags = preload("res://flag_stops.gd").new()
	flags.calls = flags.offers(s,[0,1]).slice(town)
	assert(s.book_pair(0,1) and s.serve(2) and s.dispatch()>0 and flags.collect(s))
	game.refresh()
	assert(ui.neighbors_button.is_visible_in_tree() and "6" in ui.instruction.text)
	if not miss: await capture("neighbors-choice-"+str(town))
	if town: ui.neighbors_button.pressed.emit()
	else: case_key(KEY_6)
	var cab = game.driver
	var index := 3*town+1
	assert(cab and cab.rehearsal and cab.flags.calls.size()==1 and cab.flags.calls[0].index==index)
	assert(not ui.neighbors_button.visible and s.stamps==[1,1,0])
	if miss: case_key(KEY_ESCAPE)
	elif town: case_key(KEY_2)
	for i in 1500:
		game._process(.04)
		if not game.moving: break
		if not game.driver: continue
		if "Space now" in cab.label.text and not cab.assist:
			await capture("neighbors-brake")
			case_key(KEY_SPACE)
		if cab.flags.picked: case_key(KEY_UP)
		if "Brake now" in cab.label.text: case_key(KEY_SPACE)
	assert(not game.moving and s.day==3 and s.stamps[town]==(1 if miss else 2))
	var next: int = [ui.BandTrain.FAMILY,ui.BandTrain.DESKS][town] if miss else ui.BandTrain.OPEN_SQUARE
	assert(ui.BandTrain.offer(s)==next)
	assert(ui.WireVisit.latest(s)==(-1 if miss else index))
	if not miss:
		assert(ui.site_button.visible)
		await capture("neighbors-home-"+str(town))
		case_key(KEY_V,true)
		assert(game.site_work and game.site_work.index==index)
		case_key(KEY_2)
		case_key(KEY_ENTER)
		await capture("neighbors-visit-"+str(town))
		case_key(KEY_ENTER)
		case_key(KEY_ENTER)
		assert(not game.site_work and s.seats.choices[index]==1 and s.tags.choices[index]==0)
	assert(s.save_game(slot,1)==OK)
	var loaded = preload("res://service.gd").new()
	assert(loaded.try_restore(slot)==1 and loaded.stamps==s.stamps)
	assert(ui.WireVisit.latest(loaded)==(-1 if miss else index))
	assert(ui.BandTrain.offer(loaded)==next)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	game = preload("res://station.tscn").instantiate()
	game.service = loaded
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	s = loaded
	game.refresh()
	assert(not ui.neighbors_button.visible and not ui.actions[3].disabled)
	if not miss:
		ui.site_button.pressed.emit()
		assert(game.site_work and game.site_work.question==-1)
		case_key(KEY_ESCAPE)
	case_key(KEY_4)
	assert(game.driver and s.stamps[town]==2)
	if miss:
		assert(game.driver.rehearsal and game.driver.flags.calls[0].index==6)
		if town:
			case_key(KEY_2)
			for i in 1400:
				game._process(.04)
				if game.driver.flags.transfer==6: break
			assert(s.stamps[2]==1)
		else:
			case_key(KEY_ESCAPE)
			game._process(15.)
			assert(ui.BandTrain.offer(s)==ui.BandTrain.RETURN)
			case_key(KEY_4)
	else: assert(s.register.entries[0].pair==[2,2])
	case_key(KEY_ESCAPE)
	game._process(15.)
	assert(not game.moving and ui.BandTrain.offer(s)==ui.BandTrain.CONDUCT)
	if town==0 and not miss:
		assert(game.homestead and game.homestead.home.tile==1 and not game.bluff)
		game.act(4)
		game.act(4)
		assert(not game.homestead and game.bluff.home.tile==1)
	game.free()
	await process_frame
