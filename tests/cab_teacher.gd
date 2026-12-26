extends "res://tests/music_opening.gd"

func start_lesson(town: int,crew: bool):
	var s = alternate(2,true) if town==2 else choice(town)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	case_key(KEY_1,true)
	assert(ui.chapter.crossroads())
	if not crew: await shot("teacher-offer-%d"%town)
	var key: int = Flags.opening_keys(s)[0]
	case_key(KEY_1+ui.chapter.keys.find(key))
	var cab = game.driver
	assert(cab.teacher.town==town and cab.rehearsal)
	if town==2: assert("canyon road" in cab.label.text)
	if crew: case_key(KEY_2)
	var shown := false
	for tick in 1400:
		game._process(.035)
		if cab.flags.picked: break
		if crew: continue
		if town==1 and cab.metres>=4. and cab.lever==cab.Lever.POWER: case_key(KEY_RIGHT)
		if town==2 and cab.metres>=3. and not cab.teacher.first and game.whistle_ready():
			case_key(KEY_X)
			case_key(KEY_X)
			assert(cab.teacher.first and not cab.teacher.called)
			await capture("teacher-whistle")
		if town==2 and cab.teacher.first and not cab.teacher.called and game.whistle_ready(): case_key(KEY_X)
		var gap: float = cab.aim_distance()-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)
		if not shown and gap<=.14:
			shown = true
			await capture("teacher-approach-%d"%town)
			case_key(KEY_SPACE)
	assert(cab.flags.picked and cab.teacher.earned!=crew)
	assert(s.cab_teacher()==(-1 if crew else town))
	assert(reload_game(s).cab_teacher()==s.cab_teacher())
	return cab

func lesson_run(town: int,crew: bool):
	var cab = await start_lesson(town,crew)
	var s = ui.s
	if not crew and not render:
		var data := ConfigFile.new()
		assert(data.load(slot)==OK)
		for bad in [town*3,9,"bad"]:
			data.set_value("station","cab_ticket",bad)
			assert(data.save(slot)==OK)
			var loaded := Service.new()
			assert(loaded.try_restore(slot)==1 and loaded.cab_teacher()==-1)
		assert(reload_game(s).cab_teacher()==town)
	if not crew:
		assert("lesson" in str(s.register.entries.front().notes))
		await capture("teacher-earned-%d"%town)
	case_key(KEY_ESCAPE)
	game._process(30.)
	case_key(KEY_1,true)
	assert(ui.page=="spare_bay")
	case_key(KEY_1)
	cab = game.driver
	assert(cab.flags.second_bay)
	if crew:
		assert(cab.teacher and cab.teacher.town==town)
		await stop_at(cab,0)
		assert(not cab.teacher.earned)
	else:
		assert(not cab.teacher and cab.fitting==town)
		if town==0: assert(is_equal_approx(cab.resistance,1.15*[1.85,2.2,2.5][s.register.entries.front().pair[1]]/game.spare_car.weight()))
		if town==1: assert(is_equal_approx(cab.thrust,1.15*1.65/game.spare_car.weight()))
		if town==2: assert(cab.tip==7)
		await capture("teacher-reward-%d"%town)
	case_key(KEY_ESCAPE)
	game._process(30.)
	game.free()
	await process_frame

func intro():
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.cover.show_cover()
	ui.cover.drive_button.pressed.emit()
	for tick in 1000:
		game._process(.04)
		if game.driver.lesson_hold: break
	assert("15%" in game.driver.pass_button.text)
	await capture("teacher-first")
	game.free()
	await process_frame

func run():
	await intro()
	for town in 3:
		if not render: await lesson_run(town,true)
		await lesson_run(town,false)
	DirAccess.remove_absolute(slot)
	print("Cab teacher tests passed")
	quit()
