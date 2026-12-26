extends "res://tests/winter_visits.gd"

func survey():
	var c = preload("res://valley_council.gd").new()
	var meal = c.winter.breakfast
	var locals := 0
	for home in 3:
		c.home = home
		for pattern in 64:
			c.built = []
			for i in 6:
				c.built.append((home+1+((pattern>>i)&1))%3)
				if i%2: c.built.append(home)
			var seen := []
			for town in 3:
				var line: int = meal.line(c,town)
				assert(line not in seen and c.MASK[line]&(1<<town))
				seen.append(line)
				if c.built.count(town)<3:
					assert(line==town)
					locals += 1
				else: assert(line>=3)
	assert(locals==132)
	for bad in [null,[],[8,2],["1",0],[1,0],[0,3],[0,null]]:
		var sample = meal.get_script().new()
		sample.restore(c.winter,[3,2])
		assert(sample.gifts==0 and sample.packed==-1)
		c.winter.supplied = [1]
		sample.restore(c.winter,bad)
		assert(sample.packed==-1)
		c.winter.supplied = []
	print("576 breakfast routes, ",locals," local")

func run():
	survey()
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
	c.built = [1,2,0,2,1,0,1,2,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	var w = c.winter
	assert(w.begin(c,1))
	for tick in 16:
		if w.job<0: break
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan[0])
	assert(w.supplied==[1])
	game.build_shop(4)
	game.refresh()
	var meal = w.breakfast
	var site = game.landmarks[1]
	var original: Array = w.pack().duplicate(true)
	ui.open("winter")
	await shot("breakfast-offer")
	case_key(KEY_8)
	case_key(KEY_1)
	case_key(KEY_1)
	assert(meal.packed==-1 and not meal.gifts)
	ui.hide()
	await capture("breakfast-empty")
	ui.show()
	for town in 3:
		case_key(KEY_1+town)
		assert(meal.packed==town and reload_game(s).council.winter.breakfast.packed==town)
		if town==0: await capture("breakfast-packed")
		case_key(KEY_ENTER)
		ui.close()
		var line: int = meal.line(c,town)
		dispatch(s,town)
		assert(meal.packed==town)
		if render: dispatch(s,line)
		else:
			ui.open("winter")
			case_key(KEY_8)
			assert(not game.pantry_dock.drive.disabled)
			case_key(KEY_SPACE)
			assert(game.driver and not game.pantry_dock)
			for tick in 2100:
				if not game.driver and not game.moving: break
				if game.driver: game.driver.delegate()
				game._process(.06)
			assert(not game.driver and not game.moving and s.register.entries.front().train==c.LINES[line])
		assert(meal.packed==-1 and meal.count_gifts()==town+1)
		assert(meal.BAKING[town] in str(s.register.entries.front().notes))
		game.refresh()
		assert(site==game.landmarks[1] and site.baked==meal.gifts)
		ui.open("winter")
		case_key(KEY_8)
		case_key(KEY_1+town)
		assert(meal.packed==-1 and meal.NOTES[town] in game.pantry_dock.note.text)
		if town==1: await capture("breakfast-story")
	assert(w.pack()==original and reload_game(s).council.winter.breakfast.gifts==7)
	ui.hide()
	await capture("breakfast-full")
	if render and "--profile" in OS.get_cmdline_user_args():
		print("With tray")
		await profile(1)
		site.tray.hide()
		print("Without tray")
		await profile(1)
		site.tray.show()
	game.evening = 1.
	game.lighting()
	await capture("breakfast-night")
	ui.show()
	case_key(KEY_ENTER)
	assert(ui.page=="winter" and not game.pantry_dock and ui.controls.get_node("StationDock").visible)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("School breakfast tests passed")
	quit()
