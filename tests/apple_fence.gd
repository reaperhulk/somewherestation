extends "res://tests/tour_loans.gd"

func routes():
	for source in [3,5]:
		var c = preload("res://valley_council.gd").new()
		c.home = 0
		c.built = [1,1,0,1,2,0,1,2,0]
		c.tour.relay_stops = 1<<(source-3)
		var w = c.winter
		w.supplied = [0,1]
		w.breakfast.restore_tree(c,[source,0,true])
		assert(w.breakfast.seed_train<0)
		w.supplied = [1]
		for bed in 2:
			for town in 3:
				var m = w.breakfast.get_script().new()
				m.restore_tree(c,[source,bed,false])
				var line: int = source if bed else 1
				assert(m.garden_train()==line)
				m.arrive(c,2,[])
				assert(not m.watered)
				m.arrive(c,line,[])
				assert(m.watered)
				m.packed = town
				m.arrive(c,line,[])
				assert(m.packed==-1 and m.gifts==1<<town)
				assert(m.lines(c,m.BASE+m.gifts)[m.line(c,town)]==town)

func run():
	routes()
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
	c.first.seals = 5
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	var meal = w.breakfast
	var o = c.outings
	assert(w.begin(c,1))
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	meal.restore_tree(c,[5,1,true])
	assert(meal.seed_train<0)
	o.begin(c,0,o.relief_route(c))
	dispatch(s,3)
	assert(meal.seed_train==3 and "Apple seeds" in str(s.register.entries[0].notes))
	assert(reload_game(s).council.winter.breakfast.seed_train==3)
	game.refresh()
	ui.open("winter")
	await shot("apple-seeds")
	case_key(KEY_G)
	assert(game.apple_dock and game.apple.stage==0 and game.cottonwood)
	await shot("apple-beds")
	case_key(KEY_SPACE)
	assert(meal.plot==-1)
	case_key(KEY_1)
	assert(game.apple_dock.selected==0)
	var tap := InputEventMouseButton.new()
	tap.position = game.camera.unproject_position(game.apple.PLOTS[1]+Vector3.UP*.09)
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	game._unhandled_input(tap)
	assert(game.apple_dock.selected==1)
	case_key(KEY_SPACE)
	case_key(KEY_1)
	case_key(KEY_SPACE)
	assert(game.apple.stage==2 and meal.plot==1 and reload_game(s).council.winter.breakfast.plot==1)
	await shot("apple-sprout")
	case_key(KEY_ENTER)
	assert(not game.apple_dock and ui.page=="winter")
	ui.close()
	dispatch(s,1)
	assert(not meal.watered)
	dispatch(s,3)
	assert(meal.watered and "in bloom" in str(s.register.entries[0].notes))
	assert(reload_game(s).council.winter.breakfast.watered)
	game.refresh()
	ui.open("winter")
	case_key(KEY_G)
	assert(game.apple.stage==4)
	await shot("apple-bloom")
	case_key(KEY_8)
	assert(not game.apple_dock and game.pantry_dock)
	case_key(KEY_3)
	assert("Valley Limited" in game.pantry_dock.note.text and meal.packed==2)
	await shot("apple-route")
	assert(game.pantry_dock.garden.visible and not game.pantry_dock.garden.disabled)
	case_key(KEY_G)
	assert(game.driver and not game.pantry_dock)
	for tick in 2200:
		if not game.driver and not game.moving: break
		if game.driver: game.driver.delegate()
		game._process(.06)
	assert(not game.moving and not game.driver and s.register.entries.front().train==c.LINES[3])
	assert(meal.gifts==4 and meal.packed==-1)
	for line in [1,3]:
		meal.plot = int(line==3)
		for i in 3:
			for j in 3:
				var receipt := {}
				s.pair_quote(i,j,receipt)
				assert(receipt.get("Apple blossoms",0)==(2 if c.orders.corridor(c,i,j)==line else 0))
		meal.packed = 0
		meal.arrive(c,line,[])
		assert(meal.packed==-1)
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Apple fence tests passed")
	quit()
