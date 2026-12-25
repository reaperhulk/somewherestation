extends "res://tests/council.gd"

func best(c) -> int:
	var clocks = c.clocks
	var last: int = clocks.last_train(c,clocks.active)
	var spare: Array = clocks.step(c,clocks.left,last)
	if spare.max()==0: return last
	var d: int = clocks.distance_to_noon(c,spare)
	for line in clocks.options(c):
		if clocks.distance_to_noon(c,clocks.step(c,spare,line))==d-1: return line
	return -1

func audit():
	for home in 3:
		for count in 7:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+int(i>=count))%3)
				if i%2: c.built.append(home)
			var k = c.clocks
			for round_no in 7:
				k.awards = 7 if round_no else 0
				k.repeat = maxi(0,round_no-1)
				for town in 3:
					var at: Array = k.start_at(c,town)
					assert(k.distance_to_noon(c,k.step(c,at,k.last_train(c,town)))<99)
					assert(k.distance_to_noon(c,at) in range(3,12) and at.max()<12)
					for tick in 18:
						if at.max()==0: break
						k.left = at
						k.active = town
						var line: int = k.options(c).back()
						at = k.step(c,at,line)
					assert(at.max()==0)

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	audit()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	ui.chapter.enabled = true
	var c = s.council
	assert(c.found(s,0))
	var k = c.clocks
	assert(not k.commission(s,0))
	c.built = [1,2,0,1,1,0,1,2,0]
	c.plans.partner = 0
	c.plans.host = 1
	c.plans.visits = [0,2,0]
	c.tour.prepare(c)
	while not c.finished(): assert(c.tour.arrive(c,c.tour.recommended()))
	s.funds = 0
	assert(not k.commission(s,1))
	s.funds = 720
	game.build_shop(4)
	game.refresh()
	var post = game.exchange_clock
	assert(post.shown==-1)
	for deficit in 12:
		post.set_time(deficit)
		var hand: Transform3D = post.hand_pose(0,deficit)
		if render: assert(post.batches[5].get_instance_transform(0).is_equal_approx(hand))
		assert(hand.basis.y.normalized().is_equal_approx(Vector3.UP.rotated(Vector3.BACK,TAU*deficit/12.)))
	post.wind(k)
	ui.chapter.build_now.pressed.emit()
	assert(ui.page=="town_clocks")
	await capture("noon-bells")
	for i in [1,0,2,0]:
		var before: int = s.funds
		var cost: int = k.price(c,i)
		press(c.NAMES[i])
		assert(k.active==i and ui.page=="" and s.funds==before-cost and not k.commission(s,i))
		assert(game.exchange_clock==post and post.shown==k.left[1])
		if not k.awards:
			await capture("market-clock")
			assert(ui.chapter.keys==k.departures(c))
			var off: Array = k.left.duplicate()
			k.arrive(c,-1,[])
			assert(k.left==off and k.routes.is_empty())
			ui.chapter.build_now.pressed.emit()
			await capture("wind-clocks")
			var line := best(c)
			press("Drive "+c.NAMES[line])
			assert(game.driver)
			case_key(KEY_ESCAPE)
			for tick in 800:
				game._process(.06)
				if not game.moving and not game.driver: break
			assert(k.routes==[line] and post.shown==k.left[1])
			assert(s.save_game(slot,1)==OK)
			var copy := Service.new()
			assert(copy.try_restore(slot)==1 and copy.council.clocks.left==k.left and copy.council.clocks.active==i)
			var restored := preload("res://exchange_clock.gd").new()
			restored.build(copy.council.plans.host,copy.council.plans.partner)
			restored.wind(copy.council.clocks)
			assert(restored.location==1 and restored.shown==post.shown)
			restored.free()
		for j in 18:
			if k.active<0: break
			var line := best(c)
			if k.distance_to_noon(c,k.left)==1:
				game.refresh()
				assert(ui.chapter.keys.has(line))
				case_key(KEY_1+ui.chapter.keys.find(line))
				assert(game.driver)
				case_key(KEY_ESCAPE)
				for tick in 800:
					game._process(.06)
					if not game.moving and not game.driver: break
				assert(game.street_mode and game.noon_arrival==-1)
			else: dispatch(s,line)
		assert(k.active==-1 and k.awards&(1<<i))
		assert(game.street.clock_hands.size()==3 and post.shown==0)
		game.refresh()
		if not k.repeat: await capture(["anvil-clock","apple-clock","lyre-clock"][i])
		ui.chapter.build_now.pressed.emit()
	assert(k.repeat==1 and k.awards==7 and k.jewels==7)
	assert(s.save_game(slot,1)==OK)
	var bad = preload("res://town_clocks.gd").new()
	bad.restore(c,[1,0,2,[9],7])
	assert(bad.active==-1 and bad.awards==1 and bad.jewels==1)
	var loaded := Service.new()
	assert(loaded.try_restore(slot)==1 and loaded.council.clocks.repeat==1 and loaded.council.clocks.jewels==7)
	DirAccess.remove_absolute(slot)
	ui.close()
	game.street_view()
	await capture("three-clocks")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Noon bells tests passed")
	quit()
