extends "res://tests/town_plans.gd"

func combinations():
	var s := Service.new()
	var plan = s.council.plans.sisters
	var counts := [0,0,0,0,0]
	for line in range(3,6):
		var ticket: int = s.council.KEYS[line]
		var a := ticket/3
		var b := ticket%3
		for x in 6:
			for y in 6:
				s.stamps = [0,0,0]
				s.charter.held = [0,0,0]
				s.stamps[a] = x/3
				s.stamps[b] = y/3
				s.charter.held[a] = x%3
				s.charter.held[b] = y%3
				var route: Array = plan.route(s,line)
				counts[route.size()] += 1
				if x==y and x in [4,5]:
					assert(not route)
					continue
				# No departure can carry two coaches or two freight cars.
				var held := [x%3,y%3]
				var needed := 4-x/3-y/3
				# Opposite halves save a trip only at the same project level.
				if x/3==y/3 and 1 in held and 2 in held: needed -= 1
				assert(route.size()==needed)
				var after = s
				for key in route: after = after.next_day(key)
				assert(after.charter.sister_line(after.council)==line)
				assert(not after.stamps[3-a-b])
	print("Sister plans from blocked through four trips ",counts)
	assert(counts[0]==6)

func detour():
	var s := Service.new()
	var plan = s.council.plans.sisters
	plan.restore(s,4)
	for ticket in [0,4,2]:
		assert(s.book_pair(ticket/3,ticket%3) and s.serve(2) and s.dispatch()>0)
	assert(plan.pinned==4 and plan.route(s,4)==[8,2,6])
	assert(s.book_pair(0,0) and s.serve(2) and s.dispatch()>0)
	assert(plan.pinned<0 and reload_game(s).council.plans.sisters.pinned<0)
	for bad in [1,6,"3",null]:
		plan.restore(s,bad)
		assert(plan.pinned<0)

func flag_link():
	var s := Service.new()
	for ticket in [0,4,2]:
		assert(s.book_pair(ticket/3,ticket%3) and s.serve(2) and s.dispatch()>0)
	var flags := preload("res://flag_stops.gd").new()
	flags.calls = flags.offers(s,[1,0])
	assert(flags.calls.size()==1)
	s.council.plans.sisters.pinned = 3
	assert(s.book_pair(1,0) and s.serve(2) and s.dispatch()>0)
	assert(s.council.plans.sisters.pinned<0 and s.charter.sister_line(s.council)<0)
	assert(flags.collect(s) and s.charter.sister_line(s.council)==3)
	assert(reload_game(s).charter.sister_line(s.council)==3)
	assert(s.register.entries[0].notes.any(func(note): return note.begins_with("Sister towns")))

func fits():
	await process_frame
	await process_frame
	assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)

func run():
	if not render:
		combinations()
		flag_link()
		detour()
	var s := Service.new()
	assert(s.book_pair(0,0) and s.serve(2) and s.dispatch()>0)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	var plan = s.council.plans.sisters
	ui.chapter.plans_button.pressed.emit()
	await fits()
	press("S    Sister towns")
	case_key(KEY_3)
	assert(ui.page=="sister_plan" and plan.selected==5 and not s.done)
	await fits()
	await capture("sister-compare")
	case_key(KEY_P)
	assert(reload_game(s).council.plans.sisters.pinned==5)
	case_key(KEY_P)
	assert(reload_game(s).council.plans.sisters.pinned<0)
	s.penciled = [s.day+1,8]
	case_key(KEY_D)
	assert(not game.driver and s.penciled and not s.done)
	s.penciled.clear()
	case_key(KEY_1)
	case_key(KEY_ESCAPE)
	assert(ui.page=="town_plans" and s.day==2)
	case_key(KEY_S)
	assert(plan.selected==3)
	for left in [3,2,1]:
		var path: Array = plan.route(s,3)
		assert(path.size()==left)
		if left==1: await capture("sister-opening")
		var predicted = s.next_day(path.front())
		if left==3: press("D    Drive")
		elif left==2:
			ui.close()
			ui.chapter.trains[0].pressed.emit()
		else: case_key(KEY_D)
		assert(game.driver and not ui.page)
		case_key(KEY_ESCAPE)
		for tick in 1600:
			if not game.driver and not game.moving: break
			game._process(.08)
		assert(not game.driver and not game.moving)
		assert(s.stamps==predicted.stamps and s.charter.held==predicted.charter.held)
		var restored = reload_game(s)
		assert(restored.council.plans.sisters.pinned==(3 if left>1 else -1))
		if left>1:
			assert(ui.chapter.keys.front()==path[1] and "♥" in ui.chapter.trains[0].text)
			if left==2: await capture("sister-next")
		ui.chapter.plans_button.pressed.emit()
		if left>1:
			if left==2: await capture("sister-continue")
			case_key(KEY_S)
			assert(plan.selected==3)
	assert(s.charter.sister_line(s.council)==3 and s.council.home<0)
	assert(game.sister_board and game.sister_board.line==3)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Sister plan tests passed")
	quit()
