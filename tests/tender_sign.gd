extends "res://tests/enamel_budget.gd"

func compare(c,tank):
	for home in 3:
		c.home = home
		for path in 64:
			c.built = []
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				tank.sign_service(c)
				var options := preload("res://spring_sites.gd").possible(home,c.built)
				assert(tank.service_mark.x==(options[0] if options.size()==1 else -1))
				if i%2: c.built.append(home)
			tank.sign_service(c)
			assert(tank.service_mark.x==c.outings.Special.kind(c))

func tap(tank,drag := false):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = game.camera.unproject_position(tank.to_global(Vector3(0,.665,.52)))
	assert(tank.on_sign(game.camera,event.position))
	event.pressed = true
	game._unhandled_input(event)
	if drag:
		var motion := InputEventMouseMotion.new()
		motion.position = event.position+Vector2(10,0)
		game._unhandled_input(motion)
	event.pressed = false
	game._unhandled_input(event)

func picture(label: String):
	for i in 3: await RenderingServer.frame_post_draw
	print(label," ",counts())
	assert(root.get_texture().get_image().save_png("build/"+label+".png")==OK)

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
	var tank = game.cars[1].bunker
	var trial := preload("res://valley_council.gd").new()
	compare(trial,tank)
	tank.sign_service(c)
	assert(tank.service_mark.x==-1)
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	assert(tank.service_mark==Vector2i(1,0))
	game.refresh()
	ui.close()
	game.tender_view(true)
	tap(tank,true)
	assert(ui.page=="")
	tap(tank)
	assert(ui.page=="town_special")
	case_key(KEY_W,true)
	assert(ui.page=="" and game.underframe_view and game.tender_mode)
	tap(tank)
	case_key(KEY_1)
	assert(c.outings.host==0 and c.outings.special==1)
	ui.close()
	tap(tank)
	assert(ui.page=="excursions" and c.outings.host==0)
	ui.close()
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	game.refresh()
	assert(tank.service_mark==Vector2i(1,1))
	tank.sign_service(reload_game(s).council)
	assert(tank.service_mark==Vector2i(1,1))
	if render:
		paused = true
		Engine.time_scale = 0.
		ui.hide()
		for tier in 3:
			game.quality = tier
			game.configure()
			game.tender_view(true)
			tank.sign_service(preload("res://valley_council.gd").new())
			await picture("sill-plain-%d"%tier)
			var base := counts()
			c.outings.panels = 5
			tank.sign_service(c)
			await picture("sill-earned-%d"%tier)
			assert(counts()==base)
		for city in [0,2,3]:
			trial.built = [city,city,city,city] if city<3 else [0,1,2,0,1,2,0,1,2]
			trial.outings.panels = 7 if city==3 else 1<<city
			tank.sign_service(trial)
			await picture("sill-city-%d"%city)
		paused = false
		Engine.time_scale = 1.
	game.free()
	await process_frame
	print("Tender sign tests passed")
	quit()
