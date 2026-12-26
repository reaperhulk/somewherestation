extends "res://tests/town_plans.gd"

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
	var orders := {}
	for home in 3:
		for path in 64:
			var sites := []
			for i in 6:
				sites.append((home+1+((path>>i)&1))%3)
				if i%2: sites.append(home)
			var order: Array = game.MesaLine.itinerary(sites)
			for i in 3: assert(order.count(i)==int(sites.count(i)>=2))
			orders[order] = true
	print("Mesa routes ",orders.size())
	for n in range(3,7):
		c.built = [0,1,2,0,1,2].slice(0,n)
		c.peddler.clear()
		game.build_shop(4)
		game.refresh()
		if n==3:
			assert(not game.mesa_line)
			continue
		var m = game.mesa_line
		assert(m.stops==[0,1,2].slice(0,n-3))
		game.build_landmarks()
		assert(game.mesa_line==m)
		if n==4:
			ui.open("council")
			ui.chapter.board.planner.begin(ui)
			await capture("mesa-forecast")
			case_key(KEY_ESCAPE)
		ui.open("peddler")
		if n==6: await capture("mesa-offer")
		case_key(KEY_M)
		assert(ui.page=="mesa_line")
		if n==6: await capture("mesa-board")
		var before: Array = c.stock.duplicate()
		case_key(KEY_1+n-4)
		assert(m.trip==n-4 and not ui.visible)
		game._process(m.duration*.48)
		assert(m.cart.position.x>1. and not m.loaded)
		if n==4: await capture("mesa-crossing")
		game._process(m.duration*.52+.87)
		assert(game.shadow_range==game.ShadowRange.PLATFORM)
		assert(m.loaded and is_equal_approx(m.cart.position.x,m.STEP*(n-3)))
		await capture("mesa-stop-%d"%(n-4))
		if n==5: case_key(KEY_ESCAPE)
		else: game._process(m.duration+1.)
		assert(ui.visible and m.trip==-1 and ui.page=="mesa_line" and c.peddler.collected)
		before[n-4] += n-3
		assert(before==c.stock)
		var restored = reload_game(s)
		assert(restored.council.peddler.collected and restored.council.stock==before)
		case_key(KEY_1)
		case_key(KEY_ESCAPE)
		assert(c.stock==before)
		case_key(KEY_ESCAPE)
		assert(ui.page=="peddler")
	c.built.append_array([1,1,2])
	c.peddler.clear()
	game.build_shop(4)
	game.refresh()
	ui.open("works_ledger")
	await capture("mesa-ledger")
	case_key(KEY_M)
	case_key(KEY_2)
	assert(game.mesa_line.trip==1)
	case_key(KEY_ESCAPE)
	assert(not c.peddler.collected)
	case_key(KEY_ESCAPE)
	assert(ui.page=="works_ledger")
	ui.close()
	game.reset_view()
	game.focus = game.mesa_line.START+Vector3(7.,-.32,-.24)
	game.yaw = -.3
	game.pitch = .72
	game.distance = 19.
	game.update_view()
	ui.hide()
	await capture("mesa-overview")
	DirAccess.remove_absolute(slot)
	game.free()
	print("Mesa line tests passed")
	quit()
