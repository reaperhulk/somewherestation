extends "res://tests/desk.gd"

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	assert(full_rack())
	for n in 5:
		await trip(n)
	print("Mail crane tests passed")
	quit()

func trip(n: int):
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	for key in [5,6,1]:
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()>0)
		s.improve()
	game.build_shop(2)
	game.refresh()
	ui.reserve(0,2)
	ui.reserve(1,0)
	if n==4: s.mailbag.selected = 0
	case_key(KEY_4)
	var cab = game.driver
	assert(cab.junction and cab.second_town=="Silver Bend")
	if not n: await capture("crane-switch")
	case_key(KEY_3)
	game._process(.75)
	if n==4:
		assert(not cab.crane and s.mailbag.total()==1)
		case_key(KEY_ESCAPE)
		game.free()
		await process_frame
		return
	var rig = cab.crane
	assert(rig and rig.slots==[0,2] and not s.mailbag.total())
	if n==3:
		case_key(KEY_ESCAPE)
		assert(not game.driver and rig.post.is_queued_for_deletion() and not s.mailbag.total())
		game.free()
		await process_frame
		return
	var dt: float = [.033,.06,.016][n]
	for frame in 500:
		game._process(dt)
		if cab.metres>=9.2: break
	assert(rig.open_after<rig.AT-.48)
	if n==0:
		await capture("crane-approach")
		case_key(KEY_C)
	if n==1: rig.control.button_down.emit()
	if n<2:
		for frame in 200:
			game._process(dt)
			if rig.hook.position.y>=rig.heights[n]-.018: break
		assert(rig.aligned()==n)
		if n==0:
			var release := InputEventKey.new()
			release.keycode = KEY_C
			game._unhandled_input(release)
		else: rig.control.button_up.emit()
		assert(rig.locked)
	for frame in 600:
		game._process(dt)
		if cab.metres<rig.open_after:
			assert(is_equal_approx(rig.hook.rotation.y,PI*.5))
			var tip: Vector3 = rig.hook.global_transform*Vector3(-.167,.086,.524)
			var lamp: Vector3 = game.bluff.stand.transform*game.bluff.stand.BASE
			assert(Vector2(tip.x,tip.z).distance_to(Vector2(lamp.x,lamp.z))>.18)
		if cab.metres>rig.AT-.77: break
	if n==0: await capture("crane-low")
	if n==1: await capture("crane-high")
	for frame in 200:
		game._process(dt)
		if cab.metres>rig.AT+.62: break
	assert(rig.crossed and rig.caught==[0,2,-1][n])
	if n<2:
		assert(rig.bags[n].get_parent()==rig.hook)
		assert(not s.mailbag.catch_letter(s,2-2*n))
		assert(s.mailbag.total()==1 and s.mailbag.dates[n*2]==[s.day-1])
		if n==0: await capture("crane-caught")
		var file := "user://crane-%d.cfg"%OS.get_process_id()
		assert(s.save_game(file,1)==OK)
		var saved = preload("res://service.gd").new()
		assert(saved.try_restore(file)==1 and saved.mailbag.dates==s.mailbag.dates and saved.mailbag.recent(saved)==2*n)
		DirAccess.remove_absolute(file)
	else: assert(s.mailbag.total()==0)
	for frame in 2600:
		if not game.driver: break
		if cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.18: case_key(KEY_SPACE)
		game._process(.04)
	assert(not game.driver and s.register.entries[0].charges["Smooth stop"]==8)
	game._process(48.)
	if n<2:
		assert(ui.site_button.visible and "Read mail" in ui.site_button.text)
		case_key(KEY_V,true)
		assert(ui.page=="canyon_letter" and ui.canyon_slot==n*2)
		if n==0: await capture("crane-letter")
	game.free()
	await process_frame

func full_rack() -> bool:
	var s = preload("res://service.gd").new()
	for k in [5,6,1,5,6,1]:
		assert(s.book_pair(k/3,k%3) and s.serve(2) and s.dispatch()>0)
		s.improve()
	assert(s.level==3)
	var path := "user://mail-hook-%d.cfg"%OS.get_process_id()
	var widest := 0
	for i in [1,0,2]:
		for step in 4:
			var key: int = s.mailbag.key(i)
			assert(s.book_pair(key/3,key%3) and s.serve(2))
			var offer: Array = s.mailbag.pouches(s)
			widest = maxi(widest,offer.size())
			assert(i in offer)
			var fare: int = s.quote()
			assert(s.dispatch(true,false,true)==fare)
			assert(not s.mailbag.catch_letter(s,-1))
			assert(s.mailbag.catch_letter(s,i))
			assert(not s.mailbag.catch_letter(s,i))
			assert(s.save_game(path,1)==OK)
			s = preload("res://service.gd").new()
			assert(s.try_restore(path)==1 and s.mailbag.dates[i].size()==step+1)
		assert(s.mailbag.score().stream_count==s.mailbag.total()/4)
	DirAccess.remove_absolute(path)
	return s.mailbag.total()==12 and widest==3
