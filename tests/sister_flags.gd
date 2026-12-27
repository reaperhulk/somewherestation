extends "res://tests/music_opening.gd"

func audit():
	var count := 0
	for opening in 3:
		for a in [[0,1],[0,2],[1,2]][opening]:
			for line in range(3,6):
				var s = choice(a) if not opening else alternate(a,opening==2)
				var plan = s.council.plans.sisters
				var path: Array = plan.flag_route(s,line)
				if not s.council.MASK[line]&(1<<a):
					assert(not path)
					continue
				assert(path.size()==2 and plan.route(s,line).size()>2)
				plan.pinned = line
				plan.flags = true
				for i in 2:
					var k: int = path[i]
					var flags := Flags.new()
					flags.calls = Flags.offers(s,[k/3,k%3])
					flags.second_bay = Flags.double_call(s,flags.calls)
					assert(flags.calls.size()==i+1 and flags.second_bay==bool(i))
					assert(s.book_pair(k/3,k%3) and s.serve(2) and s.dispatch()>0)
					assert(flags.collect(s))
					if i: assert(flags.collect(s))
					s = reload_game(s)
					plan = s.council.plans.sisters
					if not i: assert(plan.flags and plan.itinerary(s)==[path.back()])
				assert(plan.pinned<0 and s.charter.sister_line(s.council)==line and s.council.plans.roadside_crew(line))
				count += 1
	assert(count==12)
	print("Flag schedules ",count)

func rescue():
	var s = alternate(2,true)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	case_key(KEY_1,true)
	case_key(KEY_S)
	case_key(KEY_3)
	var plan = s.council.plans.sisters
	s.council.plans.road_pin = 0
	case_key(KEY_F)
	assert(not game.driver and plan.pinned<0)
	s.council.plans.road_pin = -1
	ui.open("sister_plan")
	case_key(KEY_F)
	for leg in 2:
		assert(game.driver)
		if leg: await stop_at(game.driver,0)
		case_key(KEY_ESCAPE)
		game._process(35.)
		assert(ui.chapter.relief_button.visible)
		case_key(KEY_R,true)
		var board = ui.sheet.get_node("Relief")
		for i in 40:
			if board.connected: break
			case_key(KEY_H)
			case_key(KEY_SPACE)
		assert(board.connected)
		case_key(KEY_ENTER)
		if not leg:
			assert(plan.flags and plan.pinned==5 and s.stamps==[1,1,1])
			case_key(KEY_1)
	assert(s.charter.sister_line(s.council)==5 and reload_game(s).council.plans.linked(1,2))
	game.free()
	await process_frame

func run():
	if not render:
		audit()
		await rescue()
	var s = choice(0)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	case_key(KEY_1,true)
	await shot("flag-fork")
	case_key(KEY_S)
	var plan = s.council.plans.sisters
	assert(ui.page=="sister_plan" and plan.selected==3)
	await shot("flag-sisters")
	case_key(KEY_ESCAPE)
	assert(ui.page=="spare_bay")
	case_key(KEY_S)
	case_key(KEY_3)
	case_key(KEY_F)
	assert(not game.driver and plan.pinned==-1)
	case_key(KEY_2)
	case_key(KEY_F)
	assert(game.driver and plan.flags and plan.pinned==4)
	case_key(KEY_2)
	for tick in 1300:
		game._process(.05)
		if game.driver.flags.picked: break
	assert(s.stamps==[1,1,1])
	case_key(KEY_ESCAPE)
	game._process(35.)
	assert(not game.moving and ui.chapter.keys.front()==2 and "both flags" in ui.chapter.trains[0].text)
	await capture("flag-tomorrow")
	case_key(KEY_1)
	var cab = game.driver
	assert(cab and cab.flags.second_bay)
	await stop_at(cab,0)
	await stop_at(cab,1)
	case_key(KEY_ESCAPE)
	game._process(35.)
	assert(s.charter.sister_line(s.council)==4 and s.council.plans.linked(0,2))
	await capture("flag-open")
	DirAccess.remove_absolute(slot)
	game.free()
	print("Sister flags tests passed")
	quit()
