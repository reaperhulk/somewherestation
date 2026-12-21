extends "res://tests/desk.gd"

func run():
	if not "--integration" in OS.get_cmdline_user_args():
		quit(1)
		return
	var slot := "user://first-drive-%d.cfg"%OS.get_process_id()
	for path in 5:
		game = preload("res://station.tscn").instantiate()
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		var s = ui.s
		ui.cover.show_cover()
		assert(not game.persist and root.gui_get_focus_owner()==ui.cover.drive_button)
		if path==4:
			ui.cover.start_button.pressed.emit()
			for pair in [[1,0],[0,1]]:
				ui.reserve(0,pair[0])
				ui.reserve(1,pair[1])
				ui.choose(2)
				ui.choose(3)
				game._process(14.1)
				assert(game.survey and game.survey_staffed==(pair[0]==0))
			game.free()
			await process_frame
			continue
		if path==0: await capture("first-drive-title")
		ui.cover.drive_button.pressed.emit()
		var cab = game.driver
		assert(game.moving and cab.guided and s.day==2)
		var step: float = [.016,.05,.2,.04][path]
		case_key(KEY_SPACE)
		case_key(KEY_2)
		for i in 1600:
			game._process(step)
			if cab.lesson_hold: break
		assert(cab.lesson_hold and cab.flags.calls.size()==2)
		var pos: float = cab.metres
		game._process(6.)
		assert(cab.metres==pos)
		if path==0: await capture("first-drive-choice")
		if path==3:
			case_key(KEY_ESCAPE)
			assert(not game.driver)
		else:
			if path>0:
				case_key(KEY_2)
				for i in 500:
					game._process(step)
					if cab.lesson_hold: break
				assert(cab.lesson_hold and cab.flags.calls.size()==1)
			if path==2: cab.pass_button.pressed.emit()
			else:
				if path==0: case_key(KEY_SPACE)
				else: cab.buttons.get_child(2).pressed.emit()
				for i in 500:
					game._process(step)
					if cab.flags.transfer>=0: break
				assert(cab.flags.transfer==path*3 and s.stamps[path]==1 and not cab.pass_button.disabled)
				case_key(KEY_UP)
			for i in 2400:
				game._process(step)
				if cab.lesson_hold: break
			assert(cab.lesson_hold and not cab.flags.calls)
			case_key(KEY_SPACE)
		for i in 2000:
			game._process(step)
			if not game.moving: break
		assert(not game.moving and not game.driver and s.ready_to_build())
		assert(s.register.entries[0].charges.get("Smooth stop",0)==(0 if path==3 else 4))
		assert(s.charter.waiting()==(1 if path<2 else 2))
		if path==0: await capture("first-drive-road")
		if path==1: await capture("first-drive-corral")
		assert(s.save_game(slot,1)==OK)
		var saved = preload("res://service.gd").new()
		assert(saved.try_restore(slot)==1 and saved.stamps==s.stamps and saved.funds==s.funds)
		if path<2: await rehearsal(path,slot,saved)
		game.free()
		await process_frame
	print("First drive tests passed")
	quit()

func rehearsal(path: int, slot: String, saved):
	var s = ui.s
	var key := 5 if path==0 else 6
	assert(ui.BandTrain.offer(saved)==key and not ui.actions[3].disabled)
	saved.select(1,0)
	assert(ui.BandTrain.offer(saved)<0)
	if path==1:
		game.act(4)
		assert(s.level==1 and not ui.actions[3].disabled)
		ui.actions[3].pressed.emit()
	else: case_key(KEY_4)
	var cab = game.driver
	assert(cab and cab.rehearsal and cab.flags.calls.size()==1 and s.stamps==[1,1,0])
	assert(cab.flags.calls[0].town==2)
	var retry = preload("res://service.gd").new()
	assert(s.save_game(slot,1)==OK and retry.try_restore(slot)==1)
	assert(ui.BandTrain.offer(retry)==8)
	assert(retry.book_pair(2,2) and retry.serve(2) and retry.dispatch()>0)
	assert(ui.BandTrain.offer(retry)==9)
	if path==1:
		case_key(KEY_2)
		assert(cab.assist)
		cab.pass_button.pressed.emit()
		assert(not cab.assist)
		cab.pass_button.pressed.emit()
	for i in 1200:
		game._process(.032)
		if path==0 and "Space now" in cab.label.text:
			await capture("band-train")
			case_key(KEY_SPACE)
		if cab.flags.transfer>=0: break
	assert(cab.flags.transfer==6 and s.stamps==[1,1,1])
	case_key(KEY_UP)
	for i in 1400:
		game._process(.032)
		if not game.moving: break
		if game.driver and "Brake now" in cab.label.text: case_key(KEY_SPACE)
	assert(not game.moving and game.bend_stop.stage==1)
	assert(s.save_game(slot,1)==OK and retry.try_restore(slot)==1 and ui.BandTrain.offer(retry)==9)
	if path==0:
		await capture("band-invitation")
		game.muted = true
		ui.update()
		assert("Visit" in ui.actions[3].text)
		case_key(KEY_4)
		assert(ui.page=="bend" and not game.conductor)
		ui.close()
		game.muted = false
		ui.update()
	case_key(KEY_4)
	assert(game.conductor)
	for bar in 8:
		case_key(KEY_1+bar%3)
		game.conductor.cue(3.*bar+1.6)
		if bar==3 and path==0: await capture("band-reply")
	game.conductor.finish()
	assert(s.concert==[0,1,2,0,1,2,0,1] and ui.BandTrain.offer(s)==ui.BandTrain.TOUR)
	if path==0:
		await capture("band-tour")
		case_key(KEY_2)
	else:
		case_key(KEY_ESCAPE)
		assert(ui.page=="bend")
		ui.close()
		case_key(KEY_4)
		assert(ui.page=="guest_music")
		for row in ui.sheet.get_children():
			if row is HBoxContainer and row.get_child_count()==2 and "Drive to invite" in row.get_child(1).text:
				row.get_child(1).pressed.emit()
				break
	for leg in 2:
		assert(game.driver and game.bend_stop.active)
		assert(s.exchange.dates[path*2+leg]==s.day-1)
		for frame in 1200:
			game._process(.04)
			if not game.moving: break
			if game.driver and "Brake now" in game.driver.label.text: case_key(KEY_SPACE)
		assert(not game.moving)
		assert(s.save_game(slot,1)==OK and retry.try_restore(slot)==1)
		assert(retry.exchange.dates==s.exchange.dates)
		if leg==0:
			assert(ui.BandTrain.offer(retry)==ui.BandTrain.HARMONICA+path)
			case_key(KEY_4)
	assert(game.bend_stop.guests==1<<path and ui.BandTrain.offer(s)==ui.BandTrain.GUEST)
	case_key(KEY_4)
	assert(game.conductor.guests[path])
	# Let the dummy mixer consume the last synchronized start and stop.
	await create_timer(.15).timeout
	if path==1: await capture("band-guest")
	case_key(KEY_ESCAPE)
	assert(ui.page=="bend")
	await create_timer(.15).timeout
