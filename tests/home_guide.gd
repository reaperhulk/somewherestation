extends "res://tests/council.gd"

func fits():
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)

func project_routes():
	var guide = preload("res://home_guide.gd").new()
	var s := Service.new()
	var routes := 0
	for town in 3:
		guide.town = town
		for completed in 2:
			s.stamps[town] = completed
			for code in 27:
				s.charter.held = [code%3,code/3%3,code/9]
				var ticket: int = guide.project_ticket(s)
				assert(ticket in range(9))
				var after = s.next_day(ticket)
				assert(after.stamps[town]==completed+1 and s.stamps[town]==completed)
				for other in 3:
					var alt: int = guide.paired_ticket(s,other)
					if not s.charter.held[town]:
						assert(alt<0)
						continue
					assert(alt in range(9) and guide.pair_effect(s,other,alt)!="")
					assert(s.next_day(alt).stamps[town]==completed+1)
				routes += 1
		s.stamps[town] = 2
		assert(guide.project_ticket(s)<0)
		s.stamps[town] = 0
	assert(routes==162)
	for day in [s.day,s.day+1]:
		s.penciled = [day,4]
		assert(guide.project_ticket(s)<0)
	s.penciled.clear()
	s.celebrated = true
	assert(guide.project_ticket(s)<0)
	s.celebrated = false
	assert(s.select(0,0) and guide.project_ticket(s)<0)
	print("Project train previews ",routes)

func split_trip(town: int,other: int):
	game = preload("res://station.tscn").instantiate()
	var s := Service.new()
	var final_ticket := (2 if town==0 else 7) if other==2 else 1
	for key in [0,4,8,8,final_ticket]:
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()>0)
	assert(s.stamps==[1,1,2] and s.charter.held[town]==town+1)
	if other==2: s.council.plans.focus = 2
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	var guide = ui.chapter.board.guide
	ui.chapter.council_button.pressed.emit()
	press(s.TOWNS[town])
	case_key(KEY_H)
	var plan: Array = guide.route.duplicate()
	case_key(KEY_D)
	assert(ui.page=="project_pair" and not s.done)
	case_key(KEY_ESCAPE)
	assert(ui.page=="home_preview" and guide.route==plan and not s.done)
	press("D    ")
	assert(ui.page=="project_pair")
	if other==1-town:
		await capture("project-pair-%d"%town)
		fits()
	var key: int = guide.paired_ticket(s,other)
	if other==2:
		assert("permanent freight contract" in guide.pair_effect(s,other,key))
		if town==0: await capture("project-contract")
		fits()
	var preview = s.next_day(key)
	if town==0: case_key(KEY_1+other)
	else: press("%d    "%(other+1))
	assert(game.driver and not ui.page)
	case_key(KEY_ESCAPE)
	for step in 1200:
		if not game.moving and not game.driver: break
		game._process(.08)
	assert(not game.moving and not game.driver)
	assert(s.stamps==preview.stamps and s.charter.held==preview.charter.held)
	assert(s.stamps[town]==2 and s.council.home<0)
	var saved := Service.new()
	assert(s.save_game(slot,1)==OK and saved.try_restore(slot)==1)
	assert(saved.stamps==s.stamps and saved.charter.held==s.charter.held)
	assert(saved.council.plans.partner==(2 if other==2 else -1))
	assert(saved.charter.sister_line(saved.council)==(3 if other==1-town else -1))
	if other==1-town: assert(saved.stamps==[2,2,2])
	game.free()
	await process_frame

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	project_routes()
	for town in 2:
		for other in 3:
			if not render or other==1-town or (town==0 and other==2): await split_trip(town,other)
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	var c = s.council
	var original: Array = c.pack().duplicate(true)
	var day: int = s.day
	var cash: int = s.funds
	game.build_shop(4)
	ui.chapter.enabled = true
	game.refresh()
	var guide = ui.chapter.board.guide
	ui.open("council")
	await capture("compare-homes")
	fits()
	for home in 3:
		press(c.NAMES[home])
		assert(ui.page=="home_preview" and guide.town==home and not guide.route)
		case_key(KEY_H)
		var sample = guide.rehearsal(s)
		assert(not sample.missing(guide.target).max())
		await capture("try-home-%d"%home)
		fits()
		case_key(KEY_Z)
		assert(guide.route.size()==(1 if home==1 else 2))
		press("First project")
		case_key(KEY_H)
		sample = guide.rehearsal(s)
		assert(not sample.missing(guide.target).max() and sample.goal()==(home+2)%3)
		case_key(KEY_X)
		for i in 7: case_key(KEY_2)
		assert(guide.route.size()==6)
		await capture("long-home-%d"%home)
		fits()
		case_key(KEY_ESCAPE)
		assert(ui.page=="council" and not guide.route)
		assert(c.pack()==original and s.day==day and s.funds==cash and not c.troupe.cast)
	var stamps: int = s.stamps[1]
	s.stamps[1] = 1
	press("Cottonwood")
	guide.confirm(ui)
	assert(c.home<0 and ui.page=="home_preview")
	press("Compare homes")
	s.stamps[1] = stamps
	press("Cottonwood")
	press("First project")
	case_key(KEY_H)
	press("Confirm permanent home")
	assert(c.home==1 and c.goal()==0 and c.opening==[1,4] and c.stock==[0,0,0])
	await capture("first-services")
	case_key(KEY_1)
	assert(game.driver)
	case_key(KEY_ESCAPE)
	for tick in 800:
		game._process(.06)
		if not game.moving and not game.driver: break
	assert(c.opening==[4] and c.stock==[0,2,0])
	assert(s.save_game(slot,1)==OK)
	var resuming := Service.new()
	assert(resuming.try_restore(slot)==1 and resuming.council.opening==[4])
	for line in [4]:
		assert(resuming.council.suggestions(resuming).front()==line)
		dispatch(resuming,line)
	assert(not resuming.council.opening and resuming.council.stock==[5,2,5])
	var detour := Service.new()
	assert(detour.try_restore(slot)==1)
	dispatch(detour,2)
	assert(not detour.council.opening and detour.council.home==1)
	case_key(KEY_1)
	assert(game.driver)
	case_key(KEY_ESCAPE)
	for tick in 800:
		game._process(.06)
		if not game.moving and not game.driver: break
	assert(c.stock==[5,2,5] and ui.chapter.keys.front()==-4)
	await capture("first-project-ready")
	case_key(KEY_1)
	assert(ui.page=="works_job" and ui.chapter.board.job.town==0 and c.stock==[5,2,5])
	press("Later")
	ui.close()
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	for bad in [[-1],["1"],[0,0,0,0,0,0,0],3]:
		data.set_value("station","first_services",bad)
		assert(data.save(slot)==OK)
		var copy := Service.new()
		assert(copy.try_restore(slot)==1 and copy.council.home==1 and not copy.council.opening)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Home guide tests passed")
	quit()
