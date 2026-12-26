extends "res://tests/yard_timetable.gd"

func cost(site):
	var batches := 0
	var pieces := 0
	for node in site.get_children():
		if node is MultiMeshInstance3D:
			batches += 1
			pieces += node.multimesh.instance_count
	return [batches,pieces]

func run():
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
	c.builders = [1,-1,2]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	var sizes := []
	for i in 3: sizes.append(cost(game.landmarks[i]))
	for i in 3:
		assert(w.assign(c,i,2-i))
		for tick in 16:
			if w.job<0: break
			var line: int = w.suggest(w.tracks)
			w.plan = [line]
			dispatch(s,line)
		assert(w.job==-1)
		game.refresh()
		var site = game.landmarks[i]
		assert(site.winter_crew==c.builders[2-i])
		assert(cost(site)[0]==sizes[i][0])
		print("Winter work ",i," batches and pieces ",sizes[i]," → ",cost(site))
		game.refresh()
		assert(game.landmarks[i]==site)
		ui.open("winter")
		await shot("winter-visits-%d"%i)
		case_key(KEY_7+i)
		assert(not ui.page and game.focus.distance_to(site.to_global(w.LOOK[i]))<.01)
		ui.hide()
		await capture("winter-work-%d"%i)
		if render and "--profile" in OS.get_cmdline_user_args(): await profile(i)
		ui.show()
		case_key(KEY_ENTER)
		assert(ui.page=="winter")
		ui.close()
	var saved = reload_game(s).council
	assert(saved.winter.supplied==[0,1,2] and saved.winter.roster==[2,1,0])
	for i in 3:
		c.built = []
		c.home = (i+1)%3
		for j in 3: c.built.append_array([(i+2)%3,(i+2)%3,c.home])
		c.builders = [-1,-1,-1]
		game.fit_works()
		assert(game.landmarks[i].level==0 and game.landmarks[i].winter_crew==-1 and not game.landmarks[i].signs)
		assert(game.landmarks[(i+2)%3].level==6)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.porch_music.silence()
	game.free()
	# Let the mixer release the final Silver Bend playback before quitting.
	if not render: await create_timer(.35).timeout
	if render:
		for frame in 5: await RenderingServer.frame_post_draw
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Winter visits tests passed")
	quit()

func profile(town: int):
	var quality: int = game.quality
	for tier in 3:
		game.quality = tier
		game.configure()
		for frame in 4: await RenderingServer.frame_post_draw
		var calls := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var shadows := root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var triangles := root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		print("Winter portrait ",town," preset ",tier," camera ",calls," shadow ",shadows," shadow primitives ",triangles)
	game.quality = quality
	game.configure()
