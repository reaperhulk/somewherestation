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
		game.free()
		await process_frame
	print("First drive tests passed")
	quit()
