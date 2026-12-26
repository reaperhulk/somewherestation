extends "res://tests/pioneer.gd"

func tap(view,x: float,y: float):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = game.camera.unproject_position(view.to_global(Vector3(x,y,.62)))
	event.pressed = true
	game._unhandled_input(event)
	event.pressed = false
	game._unhandled_input(event)

func run():
	var s = network(0,1)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	c.built = [1,1,0,2,2,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	o.begin(c,0,o.PIONEER)
	ui.open("excursions")
	case_key(KEY_4)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	assert(cab.spring_view.pioneer==3 and cab.spring_view.destinations==[1,0,1])
	var view = cab.spring_view
	var at: float = game.journey
	var start := Time.get_ticks_usec()
	for i in 360: game._process(.01667)
	print("360 frames ",Time.get_ticks_usec()-start," phase ",view.phase)
	assert(is_equal_approx(at,game.journey) and view.lifting==[false,false,true])
	if render:
		for tier in 3:
			game.quality = tier
			game.configure()
			game.update_view()
			for shown in [false,true]:
				view.visible = shown
				for frame in 4: await RenderingServer.frame_post_draw
				var counts := []
				for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
					for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
						counts.append(root.get_render_info(pass_type,metric))
				print("Window tier ",tier," visible ",shown," ",counts)
			await capture("coach-greeting-%d"%tier)
	tap(view,-.38,1.53)
	assert(view.chosen==-1)
	for i in 3:
		tap(view,-.57+.38*i,1.54)
		assert(view.chosen==i and cab.label.text==view.FIRST_RIDE[0][i])
		assert(view.lifting.count(true)==1 and view.lifting[i])
		if i==1: await capture("coach-story")
		tap(view,-.57+.38*i,1.3)
		assert(view.chosen==-1)
	for i in 3:
		game._process(2.35)
		assert(view.lifting.count(true)==1 and view.lifting[i])
		if i==0: await capture("coach-rest")
	game._process(.82)
	await capture("coach-turn")
	assert(view.lifting.count(true)<=1)
	assert(game.journey==at)
	case_key(KEY_P)
	assert(not cab.spring_view)
	game._process(.06)
	if render:
		for frame in 3: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Window visits tests passed")
	quit()
