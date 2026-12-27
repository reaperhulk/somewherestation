extends "res://tests/town_plans.gd"

const Local = preload("res://mesa_local.gd")

func audit(c):
	var runs := 0
	var doubled := 0
	for home in 3:
		for path in 64:
			c.built.clear()
			for i in 9:
				c.built.append(home if i%3==2 else (home+1+((path>>(i-i/3))&1))%3)
				var stops := preload("res://mesa_line.gd").itinerary(c.built)
				if stops.size()<2 or c.built.size()==9: continue
				for flags in 1<<(stops.size()-1):
					var gain := [0,0,0]
					gain[stops.back()] = stops.size()
					var lots := stops.size()
					for j in range(stops.size()-2,-1,-1):
						if flags&(1<<j):
							var before := gain.duplicate()
							gain = Local.exchange(c,stops,j,gain)
							assert(before[stops.back()]==gain[stops.back()]+1)
							var amount := 1+int(c.built.count(stops[j])>=3)
							assert(gain[stops[j]]==amount)
							lots += amount-1
							doubled += amount-1
					assert(gain.min()>=0 and gain[stops.back()]>=1 and gain[0]+gain[1]+gain[2]==lots)
					runs += 1
	print("Return routes ",runs," doubled lots ",doubled)
	assert(runs==1980 and doubled==846)
	c.built.clear()

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	var c = s.council
	s.celebrated = true
	s.fair.opened = true
	assert(c.found(s,2))
	audit(c)
	for n in range(4,8):
		c.built = [0,1,2,0,1,2,1].slice(0,n)
		c.peddler.clear()
		c.stock = [9,5,8]
		var before: Array = c.stock.duplicate()
		game.build_shop(4)
		game.refresh()
		var m = game.mesa_line
		ui.open("works_ledger")
		case_key(KEY_M)
		if n==4:
			case_key(KEY_R)
			assert(not m.local_run and m.trip<0)
			ui.close()
			continue
		if n==7:
			await capture("mesa-local")
			press("R    Return local")
		else: case_key(KEY_R)
		var r = m.local_run
		assert(r and not ui.visible)
		if n==6:
			game._process(m.duration)
			game._process(1.2)
			game._process(2.)
		else: case_key(KEY_SPACE)
		assert(r.phase==Local.Phase.OFFER and r.stop==m.stops.size()-2)
		assert(is_equal_approx(m.cart.position.x,m.STEP*(r.stop+1)))
		game._process(5.)
		assert(r.phase==Local.Phase.OFFER and c.stock==before)
		await process_frame
		await process_frame
		assert(root.get_visible_rect().encloses(r.choices.get_global_rect()))
		assert(r.porters[r.stop].raised)
		if n==7: await capture("mesa-apples")
		if n==5:
			r.keep.pressed.emit()
			case_key(KEY_SPACE)
			before[1] += 2
		elif n==6:
			case_key(KEY_2)
			case_key(KEY_2)
			assert(r.gain==[0,1,2])
			case_key(KEY_ESCAPE)
			before[1] += 1
			before[2] += 2
		else:
			case_key(KEY_2)
			game._process(.8)
			assert(r.phase==Local.Phase.SWAP and r.gain==[0,2,2])
			await capture("mesa-loading")
			case_key(KEY_SPACE)
			assert(r.phase==Local.Phase.OFFER and r.stop==0)
			assert("Supplies ready" in r.trade.text)
			await capture("mesa-iron")
			r.trade.pressed.emit()
			game._process(1.2)
			game._process(2.)
			before = [10,7,9]
		assert(m.trip<0 and not m.local_run and ui.page=="mesa_line" and ui.visible)
		assert(c.stock==before and c.peddler.collected)
		if n==7: await capture("mesa-delivery")
		var copy = reload_game(s)
		assert(copy.council.stock==before and copy.council.peddler.collected)
		case_key(KEY_R)
		assert(m.trip<0)
		case_key(KEY_1)
		case_key(KEY_ESCAPE)
		assert(c.stock==before)
		ui.close()
	c.built.append_array([0,2])
	c.peddler.clear()
	ui.open("mesa_line")
	case_key(KEY_R)
	assert(game.mesa_line.trip<0)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Mesa local tests passed")
	quit()
