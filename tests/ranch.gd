extends "res://tests/desk.gd"

func let_go():
	var event := InputEventKey.new()
	event.keycode = KEY_1
	game._unhandled_input(event)

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for n in 2:
		game = preload("res://station.tscn").instantiate()
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		var s = ui.s
		ui.cover.show_cover()
		ui.cover.drive_button.pressed.emit()
		var cab = game.driver
		for stop in 2:
			for frame in 1000:
				game._process(.05)
				if cab.lesson_hold: break
			if stop==0:
				case_key(KEY_V)
				case_key(KEY_SPACE)
				for frame in 800:
					game._process(.05)
					if cab.flags.transfer>=0: break
				case_key(KEY_UP)
			else: case_key(KEY_SPACE)
		for frame in 1000:
			game._process(.05)
			if not game.moving: break
		assert(s.stamps==[0,1,0] and not game.moving)
		case_key(KEY_V,true)
		if n: case_key(KEY_RIGHT)
		case_key(KEY_ENTER)
		assert(ui.meet_ben())
		if not n: await capture("ben-gate")
		case_key(KEY_V,true)
		case_key(KEY_1)
		game.site_work._process(.5)
		case_key(KEY_ESCAPE)
		assert(s.seats.choices[3]<0 and ui.site_button.visible)
		ui.site_button.pressed.emit()
		var visit = game.site_work
		visit.set_process(false)
		if n: visit.options[n].button_down.emit()
		else: case_key(KEY_1)
		visit._process(1.)
		visit._process(2.)
		assert(visit.wary and not visit.done)
		if not n: await capture("ben-wait")
		if n: visit.options[n].button_up.emit()
		else: let_go()
		visit._process(.8)
		assert(visit.settled)
		if n: visit.options[n].button_down.emit()
		else: case_key(KEY_1)
		visit._process(1.5)
		assert(visit.done and s.seats.choices[3]==n and ui.HomeNote.ready(s,3))
		var file := "user://ben-%d.cfg"%OS.get_process_id()
		assert(s.save_game(file,1)==OK)
		var restored = preload("res://service.gd").new()
		assert(restored.try_restore(file)==1)
		assert(restored.seats.choices[3]==n and restored.tags.choices[3]==n)
		assert(ui.HomeNote.message(restored,3)==ui.HomeNote.message(s,3))
		await capture("ben-whisper" if n else "ben-oats")
		case_key(KEY_ENTER)
		assert(ui.page=="home_note" and ui.tag_index==3)
		case_key(KEY_ESCAPE)
		assert(ui.page=="" and not ui.site_button.visible and not ui.actions[3].disabled)
		game.free()
		await process_frame
	print("Ranch tests passed")
	quit()
