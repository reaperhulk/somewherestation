extends "res://tests/desk.gd"

func run():
	if not "--integration" in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	for key in [5,6,1,5,6,1,5,6,1]:
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()>0)
		s.improve()
	assert(s.stamps==[3,3,3])
	game.build_shop(3)
	game.refresh()
	var slot := "user://cream-%d.cfg"%OS.get_process_id()
	for trip in 4:
		var town: int = [2,1,2,0][trip]
		ui.reserve(0,town)
		ui.reserve(1,town)
		var cash: int = s.funds+s.quote()
		case_key(KEY_4)
		var cab = game.driver
		if cab.junction:
			case_key(KEY_2)
			game._process(.55)
		assert(cab.dairy and cab.dairy.town==town)
		if trip==1:
			case_key(KEY_Q)
			assert(not cab.dairy.visible)
			case_key(KEY_ESCAPE)
			assert(cab.dairy.visible)
		await drive_leg(cab,trip)
		game._process(50.)
		print("Cart ",s.churn," ",s.funds-cash)
		assert(s.churn==[[0,0,0],[2,0,0],[6,0,0],[0,1,0]][trip])
		assert(s.funds==cash+4+(18 if trip==3 else 0))
		assert(s.save_game(slot,1)==OK)
		var copy = preload("res://service.gd").new()
		assert(copy.try_restore(slot)==1 and copy.churn==s.churn and copy.register.total(0)==s.register.total(0))
		if trip in [1,3]:
			game.cart_view()
			game.cream_cart.greet(1.1)
			await capture("cream-cart-%d"%trip)
			game.reset_view()
	# Both legs of a through train can restock the open cart independently.
	ui.reserve(0,1)
	ui.reserve(1,0)
	case_key(KEY_4)
	case_key(KEY_3)
	game._process(.55)
	var through = game.driver
	assert(through.dairy.town==0)
	await drive_leg(through,3)
	assert(s.churn==[1,1,0] and through.waiting>0.)
	game._process(3.1)
	assert(through.second_leg and through.dairy.town==1)
	await drive_leg(through,2)
	assert(s.churn==[3,1,0])
	game._process(45.)
	assert(s.save_game(slot,1)==OK)
	var config := ConfigFile.new()
	assert(config.load(slot)==OK)
	config.set_value("station","churn",[7,400,5])
	assert(config.save(slot)==OK)
	var invalid = preload("res://service.gd").new()
	assert(invalid.try_restore(slot)==1 and invalid.churn==[0,0,0])
	DirAccess.remove_absolute(slot)
	if render:
		await process_frame
		game.queue_free()
		await process_frame
	print("Cream tests passed")
	quit()

func drive_leg(cab, trip: int):
	var step: float = 1./[30.,12.,30.,60.][trip]
	var cooldown := 0.
	var braking := false
	var captured := false
	var count := 0
	for i in 3000:
		if not game.driver or cab.waiting>0.: break
		var d = cab.dairy
		var gap: float = cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)
		cooldown -= step
		if not braking and gap<.25:
			case_key(KEY_SPACE)
			braking = true
			print("Run ",trip," score ",d.hits," / ",d.SAMPLES," changes ",count)
		elif trip>0 and not braking and cooldown<=0.:
			var idx: int = clampi(int((cab.metres-d.start)/d.length*d.SAMPLES),0,d.SAMPLES-1)
			var speed: float = d.profile[idx]
			var lever: int = cab.Lever.COAST if cab.speed>=speed-.67 else cab.Lever.POWER
			if cab.speed>speed+.95: lever = cab.Lever.BRAKE
			if d.hits>=d.NEED or d.fraction>=1.: lever = cab.Lever.POWER
			if lever!=cab.lever:
				case_key([KEY_UP,KEY_RIGHT,KEY_SPACE][lever])
				count += 1
				cooldown = .8
		if trip==1 and not captured and d.fraction>=.39:
			await capture("cream-coast")
			captured = true
		game._process(step)
	assert(braking)
