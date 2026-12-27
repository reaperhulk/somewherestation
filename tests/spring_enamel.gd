extends "res://tests/window_visits.gd"

func measure(view):
	var standard = preload("res://spring_windows.gd").new()
	standard.exchange = view.exchange
	standard.build(view.seats)
	view.get_parent().add_child(standard)
	var speed := Engine.time_scale
	Engine.time_scale = 0.
	for tier in 3:
		game.quality = tier
		game.configure()
		game.update_view()
		var stats := []
		for art in [false,true]:
			standard.visible = not art
			view.visible = art
			for frame in 4: await RenderingServer.frame_post_draw
			var counts := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					counts.append(root.get_render_info(pass_type,metric))
			stats.append(counts)
		print("Enamel ",tier," standard / painted ",stats)
		assert(stats[0][0]==stats[1][0] and stats[0].slice(2)==stats[1].slice(2))
		assert(stats[1][1]-stats[0][1]==60)
		await capture("special-ride-%d"%tier)
	standard.free()
	Engine.time_scale = speed

# Find an actual three-group departure for each artwork review.
func full_car(city: int) -> Array:
	var c := preload("res://valley_council.gd").new()
	c.home = 1 if city==2 else 2
	c.built = [
		[0,0,2,1,0,2,1,0,2],
		[0,1,2,1,1,2,0,1,2],
		[0,2,1,2,2,1,2,0,1],
		[0,1,2,1,0,2,1,0,2]
	][city]
	var o = c.outings
	for host in 3:
		o.prepare(c,host,o.Special.ID)
		while o.host>=0:
			o.arrive(c,o.suggest(c),[])
			if o.special_ride==city: return o.roster
	return []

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
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	o.begin(c,1,o.Special.ID)
	ui.open("excursions")
	case_key(KEY_6)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	var view = cab.spring_view
	assert(view and view.special==1 and view.voices==[0,1,2])
	assert(view.batches[0].mesh!=view.trim_mesh)
	assert(view.trim_mesh.surface_get_material(0).get_shader_parameter("signs")==preload("res://art/signs.png"))
	if render and "--sequences" not in OS.get_cmdline_user_args(): await measure(view)
	var at: float = game.journey
	for i in 3:
		case_key(KEY_1+i)
		for tick in 35: game._process(.02)
		assert(cab.label.text==view.STORIES[1][i] and view.speaker==i)
		if i==1: await capture("orchard-reply")
	case_key(KEY_F)
	assert(view.painting and view.chosen==2)
	for i in 3:
		case_key(KEY_RIGHT)
		assert(view.chosen==i and view.painting)
		await capture("orchard-art-%d"%i)
	case_key(KEY_ESCAPE)
	assert(not view.painting and view.chosen==2)
	tap(view,-.57,1.29)
	assert(view.painting and view.chosen==0)
	case_key(KEY_F)
	assert(not view.painting and is_equal_approx(game.journey,at))
	case_key(KEY_P)
	assert(not cab.spring_view)
	# Review each other plate sequence on the same stationary carriage.
	for city in [0,2,3]:
		o.special_ride = city
		cab.spring_seats = full_car(city)
		assert(cab.spring_seats.size()==3)
		case_key(KEY_P)
		view = cab.spring_view
		assert(view.special==city and view.voices.size()==3)
		case_key(KEY_1)
		for tick in 25: game._process(.02)
		assert(cab.label.text==view.STORIES[city][0])
		await capture("special-sequence-%d"%city)
		case_key(KEY_P)
	o.clear_coach()
	assert(o.special_ride<0)
	DirAccess.remove_absolute(slot)
	game.free()
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	await process_frame
	print("Spring enamel tests passed")
	quit()
