extends "res://tests/noon_bells.gd"

const Winder = preload("res://keeper.gd")

func survey():
	var checked := 0
	var saves := 0
	var forks := 0
	for home in 3:
		for count in 7:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+int(i>=count))%3)
				if i%2: c.built.append(home)
			var k = c.clocks
			for source in 3:
				for host in 3:
					if source==host: continue
					c.plans.partner = source
					c.plans.host = host
					for town in 3:
						k.active = town
						k.left = k.start_at(c,town)
						var best_cost: int = k.distance_to_noon(c,k.left)
						var choices := 0
						var shorter := false
						for line in Winder.lines(c):
							if Winder.reason(c,k,town,k.left,line): continue
							choices += 1
							var result: Array = k.step(c,k.left,line)
							assert(result.max()>0 and k.distance_to_noon(c,k.step(c,result,k.last_train(c,town)))<99)
							var start: Array = k.left
							k.left = result
							for n in 18:
								if not k.left.max(): break
								var next := best(c)
								assert(next in k.departures(c))
								k.left = k.step(c,k.left,next)
							assert(not k.left.max())
							k.left = start
							if k.distance_to_noon(c,result)<best_cost: shorter = true
						if shorter: saves += 1
						checked += 1
						if choices==2: forks += 1
	print("Keeper openings ",checked,", two choices ",forks,", openings with a shorter route ",saves)
	assert(checked==378 and saves>0 and forks>0)

func run():
	survey()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,2,0,1,2,0,1,2,0]
	c.tour.prepare(c)
	while not c.finished(): assert(c.tour.arrive(c,c.tour.recommended()))
	s.funds = 930
	for town in 3:
		var p = c.plans
		p.host = town
		p.partner = (town+1)%3
		p.visits = [0,0,0]
		p.visits[town] = 2
		var k = c.clocks
		assert(k.commission(s,town))
		game.build_shop(4)
		game.refresh()
		ui.open("town_clocks")
		if town==0: await capture("keeper-board")
		case_key(KEY_K)
		assert(ui.page=="keeper")
		if town==0: await capture("keeper-choice")
		var line: int = town
		var other: int = Winder.lines(c)[1]
		if town and not Winder.reason(c,k,town,k.left,other): line = other
		var expected: Array = k.step(c,k.left,line)
		var day: int = s.day
		var funds: int = s.funds
		Winder.turn(ui,line)
		assert(k.left==expected and s.day==day and s.funds==funds and game.post_portrait())
		var post = game.exchange_clock
		assert(post.turning>0. and post.shown==expected[town])
		post.advance(.48)
		if town==2: await capture("keeper-controls")
		ui.hide()
		game.update_view()
		await capture("keeper-%d"%town)
		ui.show()
		game.update_view()
		post.advance(2.)
		assert(post.turning==0.)
		if render: assert(post.batches[5].get_instance_transform(0).is_equal_approx(post.hand_pose(0,post.shown)))
		var point = game.camera.unproject_position(post.to_global(post.KEY))
		for down in [true,false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = point
			click.pressed = down
			game._unhandled_input(click)
		assert(ui.page=="keeper")
		Winder.turn(ui,line)
		assert(k.routes==[Winder.HAND+line] and k.left==expected)
		case_key(KEY_ESCAPE)
		assert(ui.page=="town_clocks")
		ui.close()
		assert(s.save_game(slot,1)==OK)
		var copy = Service.new()
		assert(copy.try_restore(slot)==1 and copy.council.clocks.left==expected and Winder.used(copy.council.clocks.routes))
		var bad = k.get_script().new()
		bad.restore(c,[k.awards,0,town,k.routes+k.routes,k.jewels])
		assert(bad.active<0)
		for i in 18:
			if k.active<0: break
			k.arrive(c,best(c),[])
		assert(k.active<0 and k.jewels&(1<<town))
		post.free()
		game.exchange_clock = null
	game.free()
	DirAccess.remove_absolute(slot)
	print("Keeper tests passed")
	quit()
