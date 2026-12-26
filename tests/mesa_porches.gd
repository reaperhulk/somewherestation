extends "res://tests/town_plans.gd"

func measure(porches):
	if not render: return
	var viewport := root.get_viewport_rid()
	for tier in [0,2,1]:
		game.quality = tier
		game.configure()
		for show in [false,true]:
			porches.visible = show
			for frame in 4: await RenderingServer.frame_post_draw
			var calls := RenderingServer.viewport_get_render_info(viewport,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			var triangles := RenderingServer.viewport_get_render_info(viewport,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
			var shadows := root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
			print("Porch tier ",tier," visible ",show," draws ",calls," primitives ",triangles," shadows ",shadows)
			if show: root.get_texture().get_image().save_png("build/portrait-tier-%d.png"%tier)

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
	assert(c.found(s,2))
	c.built = [0,1,2,0,1,2,0,1,2]
	game.build_shop(4)
	game.refresh()
	var m = game.mesa_line
	var shifts = c.connections
	assert(not m.porches)
	for n in range(1,4):
		shifts.number = n
		shifts.prepare(c)
		shifts.history = [0,0,0,0,3,3,3,3]
		game.refresh()
		assert(m.porches.count==n and m.porches.hosts.size()==n)
		var porch = m.porches
		game.refresh()
		assert(m.porches==porch and porch.get_child_count()==n*5)
	ui.open("works_ledger")
	case_key(KEY_M)
	await capture("mesa-visits")
	for i in 3:
		case_key(KEY_1+i)
		assert(m.passenger and m.trip==i)
		game._process(m.duration+1.4)
		assert(m.loaded and m.porches.waving==i)
		case_key(KEY_SPACE)
		var parked: float = m.clock
		game._process(10.)
		assert(m.paused and m.clock==parked)
		if i==0: await measure(m.porches)
		await capture("mesa-host-%d"%i)
		case_key(KEY_SPACE)
		assert(not m.paused)
		if i==1: game._process(m.duration+4.)
		else: case_key(KEY_ESCAPE)
		assert(m.trip==-1 and not m.passenger and m.porches.waving==-1 and ui.page=="mesa_line")
	ui.close()
	c.built = [0,0,2,0,0,2,0,0,2]
	shifts.prepare(c)
	game.build_shop(4)
	game.refresh()
	m = game.mesa_line
	assert(m.porches.count==3 and m.porches.hosts.size()==2)
	ui.open("works_ledger")
	case_key(KEY_M)
	case_key(KEY_1)
	game._process(m.duration+1.5)
	await capture("mesa-cake")
	case_key(KEY_ESCAPE)
	shifts.number = 1
	shifts.history = []
	game.refresh()
	assert(not m.porches)
	DirAccess.remove_absolute(slot)
	game.free()
	print("Mesa porch tests passed")
	quit()
