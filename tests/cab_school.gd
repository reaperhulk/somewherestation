extends "res://tests/express_stage.gd"

func service_run(home: int,other: int,mode: int):
	var s = network(0,1) if home==0 else opening()
	s.celebrated = true
	var c = s.council
	if home: assert(c.found(s,home))
	assert(s.CabSchool.principal(s)==home)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	s.fair.opened = true
	if mode!=1: c.built = [other,other,home]
	game.build_shop(4)
	game.refresh()
	ui.chapter.orders.pressed.emit()
	assert(ui.page=="work_orders")
	if home==0 and mode==0: await shot("cab-orders")
	case_key(KEY_L)
	assert(ui.page=="cab_school")
	if mode==1: await shot("cab-early")
	if mode==0: await shot("cab-program-"+str(home))
	case_key(KEY_1+home)
	assert(ui.page=="cab_school")
	case_key(KEY_1+other)
	var cab = game.driver
	assert(cab and cab.school and cab.selected==2)
	var second := false
	var used := false
	for tick in 3500:
		game._process(.035)
		if not game.driver: break
		if cab.junction or cab.waiting>0.: continue
		if cab.second_leg and not second:
			second = true
			used = false
			if mode==2:
				case_key(KEY_ESCAPE)
				break
		var t = cab.school
		if t.town==1 and cab.speed>2. and cab.lever==0 and t.coast<3.: case_key(KEY_RIGHT)
		if t.town==1 and cab.lever==1 and t.coast>=3.: case_key(KEY_UP)
		if t.town==2 and not t.called and game.whistle_ready() and cab.speed>0.: case_key(KEY_X)
		var gap: float = cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)
		if not used and gap<=(.55 if mode==3 and not second else .14):
			if mode==0 and home==0 and second:
				game.update_view()
				assert(game.camera.position.y-game.focus.y>6.)
				assert(is_equal_approx(game.pitch,.27))
			if mode==0 and home==0: await capture("cab-platform-"+str(int(second)))
			used = true
			case_key(KEY_SPACE)
	print("School ",home," to ",other," mode ",mode," grades ",s.cab_grades)
	if mode==3:
		assert(second and not game.driver and s.cab_teacher()==-1 and reload_game(s).cab_grades==0)
		game.free()
		await process_frame
		return
	assert(second and not game.driver and s.cab_teacher()==home)
	assert(s.cab_grades==((1<<home)|(1<<other) if mode==0 else 1<<home))
	var saved = reload_game(s)
	assert(saved.cab_grades==s.cab_grades and saved.cab_teacher()==home)
	if mode==1:
		saved.CabSchool.restore(saved,7)
		assert(saved.cab_grades==1)
	if mode==0:
		saved.manifest = [other,other]
		assert(saved.CabSchool.active(saved)==other)
		saved.manifest = [other,home]
		assert(saved.CabSchool.active(saved)==home)
		saved.manifest = [other,3-home-other]
		assert(saved.CabSchool.active(saved)<0)
		saved.council.built.append_array([other,other,home])
		assert(saved.CabSchool.active(saved)==other)
		ui.open("cab_school")
		if home==0: await shot("cab-trained")
		case_key(KEY_ESCAPE)
		assert(ui.page=="work_orders")
	game.free()
	await process_frame

func run():
	await service_run(0,1,0)
	if not render:
		await service_run(0,2,2)
		await service_run(0,1,3)
	await service_run(1,2,0)
	await service_run(2,0,0)
	await service_run(0,2,1)
	DirAccess.remove_absolute(slot)
	print("Cab school tests passed")
	quit()
