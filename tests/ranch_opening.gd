extends "res://tests/music_opening.gd"

func opening_drive(a: int):
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	ui.cover.show_cover()
	await capture("ranch-start")
	if render: assert(root.get_visible_rect().encloses(ui.cover.column.get_global_rect()))
	ui.cover.ranch_button.pressed.emit()
	var cab = game.driver
	assert(cab and cab.guided and cab.band_first and cab.ranch_first)
	for tick in 1500:
		game._process(.04)
		if cab.lesson_hold: break
	assert(cab.lesson_hold and "Mr. Bell" in cab.pass_button.text)
	await capture("ranch-choice")
	if a==2: case_key(KEY_V)
	case_key(KEY_SPACE)
	for tick in 1400:
		game._process(.04)
		if cab.flags.transfer>=0: break
	assert(cab.flags.transfer==3*a)
	case_key(KEY_UP)
	for tick in 1800:
		game._process(.04)
		if cab.lesson_hold: break
	case_key(KEY_SPACE)
	for tick in 1800:
		game._process(.04)
		if not game.moving: break
	assert(ui.chapter.keys==([6,7] if a==1 else [1,7]))
	assert(not game.moving and ui.chapter.crossroads() and Flags.sponsor(s)==a)
	if a==1:
		game.free()
		await process_frame
		return
	case_key(KEY_1,true)
	await shot("ranch-fork")
	case_key(KEY_M)
	await shot("ranch-roads")
	if render:
		for diagram in ui.sheet.find_children("*","Control",true,false):
			if diagram.get_script()!=Survey: continue
			for label in diagram.get_children():
				assert(diagram.get_global_rect().encloses(label.get_global_rect()),label.text)
	case_key(KEY_6)
	case_key(KEY_ESCAPE)
	assert(Survey.pinned(ui)==7)
	case_key(KEY_1+ui.chapter.keys.find(7))
	cab = game.driver
	assert(cab.rehearsal)
	case_key(KEY_2)
	for i in 1200:
		game._process(.04)
		if cab.flags.picked: break
	assert(cab.flags.picked)
	case_key(KEY_ESCAPE)
	game._process(30.)
	assert(Survey.pinned(ui)==7)
	case_key(KEY_2)
	cab = game.driver
	assert(cab.flags.second_bay)
	await stop_at(cab,0)
	await stop_at(cab,1)
	var plans = reload_game(s).council.plans
	assert(plans.express_from==2 and plans.express_to==1)
	case_key(KEY_ESCAPE)
	game._process(30.)
	assert(s.council.found(s,2))
	game.refresh()
	ui.open("council")
	await shot("ranch-flyer")
	case_key(KEY_6)
	assert(game.driver and game.driver.selected==3)
	case_key(KEY_ESCAPE)
	for i in 1500:
		if not game.moving and not game.driver: break
		game._process(.06)
	assert(reload_game(s).register.entries[0].train=="flyer")
	DirAccess.remove_absolute(slot)
	if render:
		for frame in 12: await RenderingServer.frame_post_draw
	game.free()
	await process_frame

func run():
	if not render:
		for a in [1,2]: verify_music(a,true)
		await opening_drive(1)
	await opening_drive(2)
	print("Ranch opening tests passed")
	quit()
