extends "res://tests/town_plans.gd"

func profile(site):
	var quality: int = game.quality
	var pair: Array = site.arrivals
	for tier in 3:
		game.quality = tier
		game.configure()
		site.show_pickup(0)
		var before := await freight_counters()
		site.show_pickup(0,pair)
		var after := await freight_counters()
		print("Freight plates ",tier," ",before," → ",after)
		assert(before[0]>0 and before[0]==after[0] and before.slice(2)==after.slice(2))
		assert(after[1]-before[1] in range(1,721))
		site.show_pickup(0,pair,12,true)
		var carved := await freight_counters()
		print("Evening carving ",tier," ",after," → ",carved)
		assert(carved[0]==after[0] and carved.slice(2)==after.slice(2))
		assert(carved[1]-after[1] in range(1,385))
	site.show_pickup(0,pair)
	game.quality = quality
	game.configure()

func click_sign(site,town: int):
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = game.camera.unproject_position(site.to_global(site.pair_sign.get_center()))
	assert(site.hit_route(game.camera,click.position))
	click.pressed = true
	game._unhandled_input(click)
	click.position += Vector2(200,0)
	click.pressed = false
	game._unhandled_input(click)
	assert(ui.page=="" and game.sign_press==Vector2.INF)
	click.position -= Vector2(200,0)
	for down in [true,false]:
		click.pressed = down
		game._unhandled_input(click)
	assert(ui.page=="freight_links" and ui.sheet.get_node("Link%d"%town).has_focus())
	ui.close()

func check_carvings(site,town: int):
	var c = ui.s.council
	var works = c.coach.works
	var pair: Array = site.arrivals
	var job := 12+town*3
	var target := 15 if town==2 else 14
	works.record(job,17,target)
	game.fit_signs()
	assert(site.evening==job and not site.gilt)
	works.record(job,target,target)
	game.fit_signs()
	assert(site.gilt and not site.crest.intersects(site.pair_sign))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = game.camera.unproject_position(site.to_global(site.crest.get_center()))
	assert(site.hit_carving(game.camera,click.position))
	for down in [true,false]:
		click.pressed = down
		game._unhandled_input(click)
	assert(ui.page=="evening_carving")
	case_key(KEY_ESCAPE)
	case_key(KEY_E,true)
	assert(ui.page=="evening_carving")
	case_key(KEY_ESCAPE)
	ui.hide()
	if render:
		for i in 3:
			site.show_pickup(0,pair,job+i,true)
			await capture("carving-%d"%(job+i))
	ui.show()
	works.best.fill(0)
	works.gold.fill(false)
	game.fit_signs()
	assert(not site.hit_carving(game.camera,click.position))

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
	assert(c.found(s,0))
	c.built = [1,2,0,1,2,0,1,2,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	for town in 3:
		var site = game.landmarks[town]
		var a := (town+1)%3
		var b := (town+2)%3
		c.orders.sent = [[],[],[]]
		c.orders.sent[a] = [town]
		game.refresh()
		assert(not site.arrivals)
		c.orders.sent[b] = [town]
		game.refresh()
		assert(site==game.landmarks[town] and site.arrivals==[[a,0],[b,0]])
		assert(not site.pair_sign.intersects(site.placard))
		ui.chapter.board.visit(ui,town)
		assert(game.at_route_sign() and game.order_at_site())
		click_sign(site,town)
		case_key(KEY_ENTER)
		assert(ui.page=="order_offer")
		ui.close()
		ui.hide()
		if render and town==0 and "--profile" in OS.get_cmdline_user_args(): await profile(site)
		await capture("route-plates-%d"%town)
		ui.show()
		await check_carvings(site,town)
		c.orders.sent[town] = [a,a,a]
		game.refresh()
		assert(site.pickup<0 and site.arrivals and not game.order_at_site())
		case_key(KEY_ENTER,true)
		assert(ui.page=="freight_links" and ui.sheet.get_node("Link%d"%town).has_focus())
		ui.close()
		if town==1:
			ui.hide()
			await capture("route-plates-only")
			ui.show()
		var restored = reload_game(s).council
		assert(restored.orders.shared_depot(restored,town))
	c.orders.sent = [[],[0,2,0],[]]
	c.built = [1,1,0,1,1,0,1,1,0]
	game.fit_works()
	var forge = game.landmarks[0]
	assert(forge.arrivals==[[1,0],[1,2]])
	ui.chapter.board.visit(ui,0)
	click_sign(forge,0)
	ui.hide()
	await capture("route-plates-return")
	ui.show()
	c.orders.sent[1].append(2)
	game.fit_signs()
	var supplier = game.landmarks[1]
	assert(supplier.route_buyer==2 and supplier.arrivals==[[1,1],[1,3]])
	assert(forge.route_buyer==0 and forge.arrivals==[[1,0],[1,2]])
	ui.chapter.board.visit(ui,1)
	click_sign(supplier,2)
	ui.hide()
	await capture("route-plates-supplier")
	game.free()
	if render:
		for frame in 36: await RenderingServer.frame_post_draw
	await process_frame
	print("Route plates tests passed")
	quit()
