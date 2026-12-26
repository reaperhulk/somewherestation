extends "res://tests/water_trains.gd"

func verify_drills():
	var seen := {}
	var totals := []
	var states := 0
	var distinct := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var w = c.water
			for meter in 3:
				var key := [c.built.count(0),c.built.count(1),c.built[0],c.built[1],meter]
				if seen.has(key): continue
				seen[key] = true
				w.served = [meter,(meter+1)%3,(meter+2)%3]
				var layouts := {}
				for host in 3:
					c.winter.supplied = [host,(host+1)%3,(host+2)%3]
					var paths: Dictionary = w.prepare(c,3)
					var reverse := {}
					for at in paths: reverse[at] = []
					for at in paths:
						for move in w.moves():
							var after: Array = w.step(at,move)
							if not after: continue
							assert(move>=16 or host in [move/4,move%4])
							reverse[after].append(at)
					states += paths.size()
					var total := 0
					var goals := []
					for site in 3:
						w.assign_drill(site+3,paths)
						assert(w.goal not in goals)
						goals.append(w.goal)
						var back := {w.goal:0}
						var queue := [w.goal]
						for at in queue:
							for prev in reverse[at]:
								if not back.has(prev):
									back[prev] = back[at]+1
									queue.append(prev)
						assert(back.size()==paths.size() and back[w.START]==w.target)
						total += w.target
					layouts[goals] = true
					totals.append(total)
				if layouts.size()==3: distinct += 1
	print("Brigade layouts ",totals.size()," reachable positions ",states," total trains ",totals.min()," to ",totals.max()," three distinct sets ",distinct," of ",seen.size())
	assert(totals.min()>=16)

func photo(title: String):
	await capture(title)
	await process_frame
	await process_frame
	assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func run():
	check_equipment()
	if not render:
		verify_drills()
		if "--audit" in OS.get_cmdline_user_args():
			quit()
			return
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	var w = c.water
	assert(not w.available(c))
	c.winter.supplied = [2,0,1]
	c.outings.begin(c,1)
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	assert(w.available(c))
	game.build_shop(4)
	game.refresh()
	for town in [1,2,0]:
		w.prepare(c,town)
		while w.job>=0:
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	assert(w.pack().size()==6)
	var base: Array = w.records.duplicate()
	ui.open("water_trains")
	await photo("brigade-unlock")
	case_key(KEY_F)
	assert(ui.page=="fire_drills")
	await photo("brigade-orders")
	case_key(KEY_ESCAPE)
	assert(ui.page=="water_trains")
	for town in 3:
		case_key(KEY_F)
		case_key(KEY_1+town)
		assert(w.job==town+3 and w.brigade==2)
		assert(not w.step(w.START,12) and w.step(w.START,29) and w.step(w.START,61))
		assert(w.step([0,1,0,12],23)==w.START and w.step([0,2,0,11],55)==w.START)
		if town==0:
			case_key(KEY_4)
			await photo("brigade-links")
			case_key(KEY_Z)
			case_key(KEY_H)
			await photo("brigade-hint")
		ui.close()
		var target: int = w.target
		var day: int = s.day
		while w.job>=0:
			var restored = reload_game(s).council.water
			assert(w.pack()==restored.pack() and restored.goal==w.goal and restored.brigade==2)
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
		assert(w.drills[town]==target and s.day==day+target)
		assert(w.medals[town] and w.records==base and w.served==[1,2,0])
		assert(reload_game(s).council.water.medals==w.medals)
		var receipt := {}
		s.pair_quote(town,town,receipt)
		assert(receipt["Volunteer brigade"]==3)
		game.refresh()
		ui.open("water_trains")
	case_key(KEY_F)
	await photo("brigade-finish")
	# Replay with a deliberate detour. Drive the one-barrel shortcut
	# and bring that last barrel back over the same restricted link.
	case_key(KEY_1)
	case_key(KEY_4)
	case_key(KEY_M)
	assert(game.driver)
	await take_water(1,true)
	assert(w.tanks==[0,1,0,12] and w.runs==1)
	w.pending = 23
	dispatch(s,1)
	assert(w.tanks==w.START)
	while w.job>=0:
		w.pending = w.search(w.tanks,w.goal)[w.goal][1]
		dispatch(s,w.line(c,w.pending))
	assert(w.drills[0]==6 and w.medals[0])
	game.refresh()
	ui.open("water_trains")
	case_key(KEY_F)
	case_key(KEY_ESCAPE)
	press("Cottonwood    /    Replay")
	assert(w.job==1 and w.brigade<0 and w.step(w.START,12))
	var bad: Array = w.pack().duplicate(true)
	bad[6] = [1,-5,"invalid"]
	var restored = w.get_script().new()
	restored.restore(c,bad)
	assert(restored.records==base and restored.drills==[0,0,0])
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Fire drills tests passed")
	quit()

func check_equipment():
	var samples := 0
	for i in 3:
		for n in range(1,14):
			var variants := [[]]
			if n==1: variants.append([i,(i+1)%3])
			if n==2: variants.append([i,i])
			for owners in variants:
				var base = preload("res://water_wagon.gd").new()
				var car = preload("res://water_wagon.gd").new()
				var measured: bool = n<=2
				base.build(n,3,measured,owners)
				car.equip(i,[0,9,8],[false,false,true])
				car.build(n,3,measured,owners)
				assert(car.honors==[0,1,2] and car.reel==(n<=4 and not owners))
				assert(car.get_child_count()==base.get_child_count())
				assert(car.simple==base.simple+(Vector2i(4,2) if car.reel else Vector2i.ZERO))
				assert(car.centers==base.centers and car.motion==base.motion)
				if car.reel:
					for p in car.centers:
						assert(p.x-.174>-1.054+.391+.06 and p.x+.174<.702-.245)
				car.select_detail(32.,1000.)
				for shape in 2:
					assert(car.batches[shape].visible_instance_count==car.simple[shape])
					assert(car.batches[shape].instance_count>base.batches[shape].instance_count)
				car.select_detail(4.,1000.)
				assert(not car.reduced)
				base.free()
				car.free()
				samples += 1
	print("Brigade wagon combinations ",samples)

func capture(title: String):
	await super.capture(title)
	if title!="water-rolling-1": return
	var car = game.water_wagon
	assert(car.brigade==2 and car.honors==[2,2,2] and car.reel)
	if not render: return
	var plain = car.get_script().new()
	plain.build(1,car.destination,true)
	var pump = car.get_script().new()
	pump.equip(0,[6,8,0],[true,false,false])
	pump.build(2,1,true,[1,1])
	var full = car.get_script().new()
	full.equip(1,[0,0,0],[false,false,false])
	full.build(10,1,false)
	for part in [full,pump,plain]:
		part.transform = car.transform
		game.add_child(part)
		part.hide()
	for depth in [4.,32.]:
		for part in [plain,car]:
			plain.visible = part==plain
			car.visible = part==car
			part.select_detail(depth,1000.)
			for frame in 3: await RenderingServer.frame_post_draw
			print("Brigade ",depth," base ",part.brigade," visible draws ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," primitives ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	# Stand-in loads use the same camera. Hide the original run’s cab.
	game.driver.hide()
	for part in [pump,full]:
		car.hide()
		part.show()
		await super.capture("brigade-pump" if part==pump else "brigade-full")
		part.hide()
	for part in [full,pump,plain]: part.free()
	game.driver.show()
	car.show()
	car.select_detail(4.,1000.)
