extends "res://tests/midnight_wire.gd"

func counters() -> Array:
	for i in 4: await RenderingServer.frame_post_draw
	var result := []
	for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
		for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
			result.append(root.get_render_info(pass_type,metric))
	return result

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
	setup_year(s)
	game.build_shop(4)
	var c = s.council
	var m = c.midnight
	for i in 9:
		m.settle(c,[2,1,0,0,1,2,1,2,0][i],i,i%3!=1)
		game.refresh()
	var lamps = game.wire_lamps
	for i in 3: s.stars.marks[i] = s.stars.full(i)
	game.scenery.show_lamps(s.stars)
	ui.open("midnight_wire")
	await capture("replies")
	case_key(KEY_L)
	var card = game.site_work
	assert(card and card.index==8 and not ui.controls.visible)
	game.advance_light(3.)
	assert(lamps.mesh==lamps.fine)
	for detail in [lamps.coarse,lamps.fine]:
		assert(detail.get_surface_count()==1)
		for p in detail.get_faces():
			assert(p.y>1.66 and p.y<1.94)
			assert(p.z>6.152 or p.y>1.908)
		print("Lamp triangles ",detail.get_faces().size()/3)
	assert(lamps.coarse.get_faces().size()/3<600)
	assert(lamps.fine.get_faces().size()/3<4600)
	for i in 9:
		case_key(KEY_RIGHT)
		assert(card.index==i and c.NAMES[m.visits[i]] in card.title.text)
		if i in [0,1,2,6]:
			await capture("reply-%d"%i)
			if render: assert(root.get_visible_rect().encloses(card.get_global_rect()))
	case_key(KEY_1)
	case_key(KEY_LEFT)
	assert(card.index==8)
	var old: Mesh = lamps.mesh
	game.refresh()
	assert(old==lamps.mesh)
	case_key(KEY_ESCAPE)
	assert(ui.page=="midnight_wire" and not game.site_work and lamps.mesh==lamps.coarse)
	press("See the depot lamps")
	game.advance_light(3.)
	ui.hide()
	await capture("porch-lamps")
	if render and "--quick" not in OS.get_cmdline_user_args():
		for tier in 3:
			game.quality = tier
			game.configure()
			for depth in [6.85,15.,40.]:
				game.distance = depth
				game.update_view()
				assert(lamps.mesh==(lamps.fine if depth<9. else lamps.coarse))
				lamps.hide()
				var before := await counters()
				lamps.show()
				var after := await counters()
				print("Lamps ",tier," at ",depth," ",before," -> ",after)
	ui.show()
	ui.open("midnight_wire")
	press("L    Read replies")
	case_key(KEY_5)
	assert(game.site_work.index==4)
	case_key(KEY_R)
	assert(not game.site_work and game.driver and game.driver.relay_index==4)
	while game.driver.junction: game._process(.04)
	var panel = game.driver.relay_panel
	while panel.suggest()>=0: case_key(KEY_1+panel.suggest())
	case_key(KEY_ESCAPE)
	for tick in 3600:
		if not game.moving: break
		game._process(.04)
	assert(m.visits.size()==9 and m.gold&16 and lamps.medal==m.gold)
	assert(reload_game(s).council.midnight.gold==m.gold)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Watch lamps tests passed")
	quit()
