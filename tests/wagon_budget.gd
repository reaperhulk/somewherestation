extends "res://tests/water_trains.gd"

# Keep the train, lighting and camera unchanged while comparing cascades.
func measure() -> Array:
	for frame in 2: await RenderingServer.frame_post_draw
	var result := []
	for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
		for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
			result.append(root.get_render_info(pass_type,metric))
	return result

func compare(label: String,tier: int):
	game.quality = tier
	game.configure()
	game.update_view()
	assert(not game.water_wagon.reduced)
	game.sun.directional_shadow_mode = tier
	game.sun.directional_shadow_max_distance = 75.
	game.sun.directional_shadow_split_1 = .1
	var before := await measure()
	if "--pictures" in OS.get_cmdline_user_args(): assert(root.get_texture().get_image().save_png("build/"+label+"-wide.png")==OK)
	game.shadow_range = -1
	game.frame_shadows()
	var after := await measure()
	if "--pictures" in OS.get_cmdline_user_args(): assert(root.get_texture().get_image().save_png("build/"+label+"-near.png")==OK)
	print(label," ",before," -> ",after)
	assert(before[0]>0 and before.slice(0,2)==after.slice(0,2))

func run():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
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
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	Engine.time_scale = 0.
	paused = true
	for town in [1,0,2]:
		var w = c.water
		w.prepare(c,town)
		w.drive(ui,12+town)
		for i in 300:
			if not game.driver.junction: break
			game._process(.05)
		var cab = game.driver
		assert(game.water_wagon and cab.line)
		cab.toggle_wagon()
		var line = cab.line
		var shots := [0.,.28,.54,.81,1.]
		for k in shots.size():
			game.journey = shots[k]*line.arrival/line.duration
			game.update_view()
			for tier in [1,0,2]:
				if tier!=1 and "--balanced-only" in OS.get_cmdline_user_args(): continue
				await compare("wagon-%d-%d-%d"%[town,k,tier],tier)
		cab.toggle_wagon()
		assert(game.shadow_range==game.ShadowRange.VALLEY)
		cab.delegate()
		game.journey = .99999
		game._process(.05)
		assert(not game.moving and not game.water_wagon)
	paused = false
	Engine.time_scale = 1.
	game.free()
	print("Wagon budget tests passed")
	quit()
