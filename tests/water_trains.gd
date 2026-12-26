extends "res://tests/town_plans.gd"

func sweep():
	var tables := {}
	var totals := []
	var improved := [0,0]
	var count := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			for first in 3:
				for direction in [1,2]:
					var w = c.water
					w.served = []
					var total := 0
					for i in 3:
						var town: int = (first+i*direction)%3
						var key := [c.built.count(0),c.built.count(1),first if i else -1,c.built[0],c.built[1]]
						if not tables.has(key):
							var paths: Dictionary = w.prepare(c,town)
							var plain = w.get_script().new()
							plain.set_limits(c)
							plain.prior = w.prior
							tables[key] = [paths,plain.search(w.START)]
						else:
							w.prior = w.served.duplicate()
							w.assign(c,town,tables[key][0],tables[key][1])
						var base: Dictionary = tables[key][1]
						if not base.has(w.goal) or base[w.goal][0]>w.target:
							assert(i>0)
							improved[int(c.built[0]!=c.built[1])] += 1
						assert(tables[key][0][w.goal][0]==w.target and w.goal[town]>=w.limits[town]/2)
						total += w.target
						w.served.append(town)
					totals.append(total)
					count += 1
	print("Summer water ",count," schedules, ",totals.min()," to ",totals.max()," trains")
	print("Pump improves par (guild, co-op) ",improved)
	assert(improved.min()>1100)
	assert(count==1152 and totals.min()>=16)

func check_wagons():
	for n in range(1,14):
		var car = preload("res://water_wagon.gd").new()
		car.build(n,0,n==1)
		assert(car.get_child_count()==2 and car.centers.size()==n)
		car.select_detail(25.,1000.)
		assert(car.reduced and car.batches[0].instance_count-car.simple.x==64)
		assert(car.batches[1].instance_count-car.simple.y==16+n)
		assert(car.drawbar<car.simple.x and car.batches[1].visible_instance_count==car.simple.y)
		for spoke in car.spokes: assert(spoke[0]<car.simple.x)
		car.select_detail(22.,1000.)
		assert(car.reduced)
		car.select_detail(19.,1000.)
		car.select_detail(22.,1000.)
		assert(not car.reduced and car.batches[0].visible_instance_count==-1)
		for a in car.centers:
			assert(abs(a.x+.215)+.174<1.29 and abs(a.z)+.174<.44)
			for b in car.centers:
				if a!=b: assert(a.distance_to(b)>.347)
		car.free()

func pump_checks():
	for owners in [[1,1],[0,1],[2,0],[1,2]]:
		var car = preload("res://water_wagon.gd").new()
		car.build(2 if owners[0]==owners[1] else 1,owners[0],true,owners)
		assert(car.enamel and car.motion.size()==4)
		for i in 73:
			var angle := i*TAU/72.
			var pin: Vector3 = car.crank_pin(angle)
			var slide: Vector3 = car.crosshead(pin)
			assert(is_equal_approx(pin.distance_to(slide),car.LINK))
			assert(is_equal_approx(slide.y,car.PIN.y) and slide.x>.74)
			if render:
				car.stroke(angle)
				var rod: Transform3D = car.batches[0].get_instance_transform(car.motion[1])
				assert((rod.origin-rod.basis.x*.5).is_equal_approx(slide))
				assert((rod.origin+rod.basis.x*.5).is_equal_approx(pin))
		car.select_detail(30.,1000.)
		assert(not car.enamel.visible and car.motion.front()>=car.batches[0].visible_instance_count)
		car.turn = PI/2
		car.select_detail(5.,1000.)
		assert(car.enamel.visible)
		if render: assert(is_equal_approx(car.batches[0].get_instance_transform(car.motion[3]).origin.x,car.PIN.x-car.THROW))
		car.free()

func compare_pump():
	var car = game.water_wagon
	var plain = preload("res://water_wagon.gd").new()
	plain.build(car.count,car.destination,true)
	plain.transform = car.transform
	game.add_child(plain)
	for depth in [4.,32.]:
		for part in [plain,car]:
			part.select_detail(depth,1000.)
			car.visible = part==car
			plain.visible = part==plain
			for frame in 2: await RenderingServer.frame_post_draw
			print("Pump ",depth," ",part.pump_title," draws ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," triangles ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	plain.free()
	car.select_detail(4.,1000.)

func clear_curves():
	var closest := INF
	# Mail and Flyer use the western and eastern curves respectively.
	var limited: Curve3D = game.Through.alignment(game.path,game.bluff.section,game.east.route)
	for curve: Curve3D in [game.bluff.route,game.east.route,game.bend_stop.route,limited]:
		var length := curve.get_baked_length()
		for tick in ceili(length*10):
			var van := curve.sample_baked_with_rotation(tick*.1,true).rotated_local(Vector3.UP,-PI/2)
			var car := curve.sample_baked_with_rotation(fposmod(tick*.1-game.WaterWagon.GAP,length),true).rotated_local(Vector3.UP,-PI/2)
			var axis := (car.origin-van.origin).normalized()
			var gap := (car.origin-van.origin).length()
			for body in [car,van]:
				gap -= 1.7*absf(axis.dot(body.basis.x))+.65*absf(axis.dot(body.basis.z))
			closest = minf(closest,gap)
	print("Closest wagon deck clearance ",closest)
	assert(closest>.02)

func take_water(amount: int,metered: bool):
	var cab = game.driver
	for i in 300:
		if not cab.junction: break
		game._process(.05)
	var car = game.water_wagon
	assert(car and car.count==amount and car.metered==metered)
	assert(is_equal_approx(cab.thrust,1.65/(1.06+.017*amount)))
	case_key(KEY_W)
	assert(cab.watching_wagon and not cab.dairy and not cab.seed_button.visible)
	var original: int = cab.direct
	cab.direct = 1
	cab.instruments()
	assert("Both Cider stall loads" in cab.label.text and "$%d water"%amount in cab.label.text)
	cab.direct = original
	cab.instruments()
	await capture("water-coupled-%d"%amount)
	for tick in 2500:
		if cab.metres>19.: break
		game._process(.04)
	await capture("water-rolling-%d"%amount)
	if amount==2:
		assert(car.pump_title=="Guild")
		if render: await compare_pump()
	else: assert(not car.enamel)
	for tick in 2500:
		if not game.driver: break
		if cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23:
			case_key(KEY_SPACE)
		game._process(1./30.)
	assert(not game.driver and ui.s.register.entries[0].charges.has("Smooth stop"))
	assert(ui.s.register.entries[0].charges["Water wagon"]==amount)
	for tick in 1600:
		game._process(.06)
		if not game.moving: break
	assert(not game.water_wagon and game.coach_shot==-1)
	assert(reload_game(ui.s).register.entries[0].charges["Water wagon"]==amount)
	if metered: assert(is_equal_approx(car.turn,TAU))

func preview_transfer(metered: bool):
	var w = ui.s.council.water
	var snapshot: Array = w.pack().duplicate(true)
	var gauges
	for child in ui.sheet.get_children():
		if child.get_script()==preload("res://tank_gauges.gd"): gauges = child
	var buttons = ui.sheet.find_children("*","Button",true,false)
	assert(buttons[3].has_focus() and not gauges.preview)
	var destination: Button = buttons[1]
	destination.grab_focus()
	assert(gauges.preview==[0,10,0,3])
	var hover: Button = buttons[4 if metered else 0]
	hover.mouse_entered.emit()
	assert(gauges.preview==([0,1,0,12] if metered else [7,0,0,6]))
	hover.mouse_exited.emit()
	assert(gauges.preview==[0,10,0,3])
	hover.grab_focus()
	assert(gauges.preview==([0,1,0,12] if metered else [7,0,0,6]))
	await capture("summer-meter-preview" if metered else "summer-preview")
	hover.release_focus()
	assert(not gauges.preview and snapshot==w.pack() and w.pending==-1)

func run():
	check_wagons()
	pump_checks()
	if not render: sweep()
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
	clear_curves()
	ui.open("council")
	await capture("summer-council")
	press("Summer water")
	await capture("summer-jobs")
	var metered := false
	for town in [1,2,0]:
		press(w.JOBS[town])
		assert(w.job==town)
		var goal: Array = w.goal.duplicate()
		var target: int = w.target
		if town==1:
			case_key(KEY_4)
			await capture("summer-source")
			await preview_transfer(false)
			case_key(KEY_Z)
			w.pending = 12
			dispatch(s,2)
			assert(w.tanks==w.START and w.pending<0)
			case_key(KEY_H)
			assert(ui.sheet.find_child("TransferFocus",true,false).has_focus())
			await capture("summer-hint")
			var line: int = w.line(c,w.hint)
			case_key(KEY_1+w.hint%4)
			assert(game.driver)
			await take_water(10,false)
			assert(w.runs==1 and s.register.entries[0].train==c.LINES[line])
			assert(ui.chapter.keys.front()==-7)
			case_key(KEY_1)
			assert(ui.page=="water_trains")
		if town==2:
			case_key(KEY_4)
			await capture("summer-valve")
			await preview_transfer(true)
			case_key(KEY_M)
			assert(game.driver)
			await take_water(1,true)
			assert(w.tanks==[0,1,0,12])
			metered = true
			ui.open("water_trains")
			case_key(KEY_4)
			assert(w.pump==[1,3] and w.measure==2)
			await capture("guild-pump")
			assert(ui.sheet.get_parent().size.y<=720)
			case_key(KEY_B)
			assert(game.driver)
			await take_water(2,true)
			assert(w.tanks==[0,3,0,10] and "Guild pump" in str(s.register.entries[0].notes))
		ui.close()
		for k in 20:
			if w.job<0: break
			var restored = reload_game(s).council.water
			assert(restored.pack()==w.pack() and restored.goal==goal)
			var path: Array = w.search(w.tanks,goal)[goal]
			if town!=2: assert(path[0]+w.runs==target)
			w.pending = path[1]
			dispatch(s,w.line(c,w.pending))
		assert(w.job<0 and w.served.back()==town)
		assert(reload_game(s).council.water.pack()==w.pack())
		var receipt := {}
		s.pair_quote(town,town,receipt)
		assert(receipt["Water trains"]==(5 if town==1 else 2)+(2 if w.gold[town] else 0))
		game.refresh()
		ui.open("water_trains")
	assert(metered)
	await capture("summer-finish")
	assert(ui.sheet.get_parent().size.y<=720)
	var first_best: int = w.records[1]
	press("Cottonwood    /    Replay")
	assert(w.job==1 and not w.prior and w.gold[1])
	ui.close()
	w.pending = 13
	dispatch(s,1)
	game.refresh()
	ui.open("water_trains")
	w.drive(ui,4)
	assert(game.driver and game.driver.junction)
	# The Red Bluff switch should leave a town-to-town shipment behind.
	game.driver.choose(1)
	case_key(KEY_ESCAPE)
	for tick in 1600:
		game._process(.06)
		assert(not game.water_wagon)
		if not game.moving and not game.driver: break
	assert(w.runs==1 and w.pending==-1)
	ui.open("water_trains")
	w.drive(ui,4)
	var cab = game.driver
	for tick in 3200:
		if not game.driver: break
		if cab.booking.paused:
			assert(not s.register.entries[0].charges.has("Water wagon"))
			case_key(KEY_ESCAPE)
		elif not cab.junction and cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23:
			case_key(KEY_SPACE)
		game._process(1./30.)
	assert(s.register.entries[0].charges["Water wagon"]==7)
	assert(s.register.entries[0].charges["Smooth stop"]==8)
	for tick in 1600:
		game._process(.06)
		if not game.moving: break
	assert(w.tanks==[7,3,0,3] and not game.water_wagon)
	for move in [1,7]:
		w.pending = move
		dispatch(s,w.line(c,move))
	assert(w.tanks==w.START and reload_game(s).council.water.runs==4)
	while w.job>=0:
		w.pending = w.search(w.tanks,w.goal)[w.goal][1]
		dispatch(s,w.line(c,w.pending))
	assert(w.records[1]==first_best and w.fee(1)==7 and w.served==[1,2,0])
	for bad in [[[1,1],0,w.START,0,[0,7,0]],[[0],1,[4,4,4,4],2,[7,0,0]],[[0],2,[0,0,1,12],-1,[7,0,0]],[[0],1,w.START,0,[1,0,0]]]:
		var check = w.get_script().new()
		check.restore(c,bad)
		assert(check.job<0)
	# A previous version's summer keeps its exact equipment and targets.
	var old = w.get_script().new()
	old.original_jobs = 3
	old.prepare(c,1)
	old.served = [1]
	old.records[1] = old.target
	old.prepare(c,0)
	old.tanks = old.step(old.START,29)
	old.runs = 1
	var copy = old.get_script().new()
	copy.restore(c,old.pack().slice(0,5))
	assert(copy.original_jobs==3 and not copy.pump and copy.goal==old.goal and copy.pack()==old.pack())
	copy.served.append(0)
	copy.prepare(c,2)
	assert(copy.pump==[1,3])
	c.built = [1,2,0,1,1,0,2,1,0]
	w.served = [1]
	w.prepare(c,0)
	assert(w.pump==[1,2] and not w.step(w.START,61))
	w.tanks = w.step(w.START,13)
	w.runs = 1
	ui.open("water_trains")
	case_key(KEY_2)
	await capture("coop-pump")
	assert(ui.sheet.get_parent().size.y<=720)
	case_key(KEY_B)
	assert(game.driver and game.driver.junction)
	for tick in 600:
		if not game.driver.junction: break
		game._process(.04)
	assert(game.water_wagon and game.water_wagon.count==1 and game.water_wagon.metered)
	case_key(KEY_W)
	assert(game.water_wagon.pump_title=="Co-op")
	await capture("coop-machine")
	case_key(KEY_W)
	assert(w.tanks==[0,8,1,4] and "Co-op pump" in str(s.register.entries[0].notes))
	case_key(KEY_ESCAPE)
	for tick in 1600:
		if not game.moving: break
		game._process(.05)
	assert(not game.moving and not game.driver and not game.water_wagon)
	if render: await process_frame
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Water trains tests passed")
	quit()
