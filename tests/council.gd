extends "res://tests/desk.gd"

const Service = preload("res://service.gd")
var slot := "user://valley-%d.cfg"%OS.get_process_id()

func opening():
	var s := Service.new()
	for key in [5,6,1,0,7,5,8,3,1]:
		assert(s.book_pair(key/3,key%3) and s.serve(2))
		assert(preload("res://tests/lamp_routes.gd").send(s)>0)
		s.improve()
	assert(s.level==4 and s.lamp_mask()==7)
	return s

func dispatch(s,line: int):
	var key: int = s.council.pair_for(s,line)
	assert(s.book_pair(key/3,key%3) and (s.done==7 or s.serve(2)))
	var expected: Array = s.council.yield_for(line)
	var before: Array = s.council.stock.duplicate()
	assert(s.dispatch(line in [0,3,4],line in [1,3],line==4,false,line==5,line==2)>0)
	assert(s.register.entries[0].train==s.council.LINES[line])
	if s.council.built.size()<9:
		for i in 3: assert(s.council.stock[i]==before[i]+expected[i])

func solve(town: int,stage: int):
	var job = preload("res://works_job.gd").new()
	job.start(town,stage)
	for i in 30:
		if job.solved(): break
		for step in job.hint(): job.play(step)
	assert(job.solved())
	return job

func simulate(home: int, policy: int, side := 0, rack := 0, planting := -1, freight_partner := -1) -> int:
	var s = opening()
	s.celebrated = true
	var c = s.council
	assert(c.found(s,home) and not c.found(s,(home+1)%3))
	c.plans.partner = freight_partner
	for turn in 95:
		if planting>=0 and c.market.available(c):
			c.market.trees.append((planting>>(2*c.market.trees.size()))&3)
			c.market.water.append(0)
		for town in 3:
			if s.fair.can_build(town,s.funds): assert(s.build_venue(town))
		if s.fair.ready(): s.fair.opened = true
		if c.options():
			c.focus = c.options().back() if (policy>>c.built.size())&1 else c.options().front()
			if not c.missing(c.goal()).max() and not c.needs_fair(s):
				var job = solve(c.goal(),c.built.count(c.goal())/2) if c.needs_job(c.goal()) else null
				assert(c.invest(s,c.goal(),job))
				continue
		if c.finished(): break
		if rack and c.built.size()>=3 and c.iron.fitted[1]<0:
			dispatch(s,rack)
			assert(c.iron.certify(s,rack+1)!="")
			continue
		var line: int = c.suggestions(s).front()
		dispatch(s,line)
		if side and c.built.size()<9 and c.orders.ready(c,line):
			assert(c.orders.settle(s,line,(line+side)%3,c.orders.sent[line].size())!="")
		if turn%7==3:
			assert(s.save_game(slot,1)==OK)
			var copy := Service.new()
			assert(copy.try_restore(slot)==1 and copy.council.pack()==c.pack() and copy.council.orders.sent==c.orders.sent and copy.council.market.pack()==c.market.pack())
			assert(copy.council.plans.partner==freight_partner)
			s = copy
			c = copy.council
	if not side and planting<0: print(c.HOMES[home]," ",policy," day ",s.day,"  ",c.built,"  ",c.stock," ",c.finale)
	assert(c.finished() and s.fair.opened and s.day>25 and c.built.count(home)==3)
	return s.day-1

func compare_partners():
	for home in 3:
		var changed := 0
		var gap := 0
		var trips := []
		for path in 64:
			# Every third opening is reserved for home.
			var policy := (path&3)|((path&12)<<1)|((path&48)<<2)
			var a := simulate(home,policy,1)
			var b := simulate(home,policy,2)
			trips.append_array([a,b])
			if a!=b: changed += 1
			gap = maxi(gap,absi(a-b))
		assert(changed>0)
		print("Home ", home, " trips ", trips.min(), "–", trips.max(), " changed ", changed, " largest gap ", gap)

func early_home():
	var s := Service.new()
	assert(not s.council.found(s,1))
	for i in 2:
		assert(s.book_pair(1,1) and s.serve(2) and s.dispatch()>0)
		if not i: assert(not s.council.eligible(s,1))
	assert(s.council.found(s,1))
	dispatch(s,1)
	assert(s.council.charge==1 and s.council.stock==[0,2,0])
	assert(not s.council.invest(s,0))
	assert(s.save_game(slot,1)==OK)
	var loaded := Service.new()
	assert(loaded.try_restore(slot)==1 and loaded.council.pack()==s.council.pack())
	assert(not loaded.council.found(loaded,1))
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	for bad in [[1,[0,0,0],[0,2,1],0,0,"",0],[1,[0,-1,4],[],0,0,"",1],["bad"]]:
		data.set_value("station","council",bad)
		assert(data.save(slot)==OK)
		assert(loaded.try_restore(slot)==1 and loaded.council.home==-1 and loaded.stamps==s.stamps)

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	if "--compare-markets" in OS.get_cmdline_user_args():
		for path in 64:
			var policy := (path&3)|((path&12)<<1)|((path&48)<<2)
			var times := []
			for planting in [0,21,42,63]:
				times.append(simulate(1,policy,0,0,planting))
			print("MARKET ",path," ",times)
		DirAccess.remove_absolute(slot)
		quit()
		return
	if "--compare-racks" in OS.get_cmdline_user_args():
		for path in 64:
			var policy := (path&3)|((path&12)<<1)|((path&48)<<2)
			print("STEEL ",path," ",simulate(0,policy)," ",simulate(0,policy,0,1)," ",simulate(0,policy,0,2))
		DirAccess.remove_absolute(slot)
		quit()
		return
	if "--compare-partners" in OS.get_cmdline_user_args():
		compare_partners()
		DirAccess.remove_absolute(slot)
		quit()
		return
	early_home()
	for home in 3:
		for policy in [0,85,511]: simulate(home,policy)
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	game.build_shop(4)
	game.refresh()
	ui.chapter.enabled = true
	ui.open("finale")
	press("Keep running")
	assert(ui.chapter.visible)
	var c = s.council
	case_key(KEY_1)
	assert(ui.page=="council")
	await capture("choose-home")
	press("Cottonwood")
	press("Confirm permanent home")
	assert(c.home==1 and ui.page=="")
	ui.chapter.council_button.pressed.emit()
	await capture("home-board")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	press("Plan    •    Red Bluff")
	assert(c.goal()==0)
	ui.close()
	for line in [1,4,2,5,0,3]:
		ui.chapter.board.choose(ui,line)
		assert(game.driver)
		case_key(KEY_ESCAPE)
		for tick in 800:
			game._process(.06)
			if not game.moving and not game.driver: break
		assert(s.register.entries[0].train==c.LINES[line])
		assert(not game.moving and ui.chapter.visible)
		if line==1:
			assert(c.charge==1)
			await capture("fruit-return")
		if line==4: assert(c.charge==0 and c.stock==[5,2,5])
	ui.chapter.council_button.pressed.emit()
	await capture("home-invest")
	press("Sort the work train")
	var job = ui.chapter.board.job
	await capture("forge-shunt")
	assert(ui.page=="works_job" and not c.built)
	while not job.solved():
		for step in job.hint(): case_key(KEY_1+step)
	job.accept.pressed.emit()
	assert(game.focus.distance_to(game.landmarks[0].position)<2.1)
	await capture("forge-opening")
	ui.chapter.council_button.pressed.emit()
	assert(c.built==[0])
	press("Works ledger")
	await capture("first-work")
	ui.close()
	for town in [2,1]:
		assert(c.goal()==town)
		for guard in 25:
			if not c.missing(town).max(): break
			dispatch(s,c.suggestions(s).front())
		game.refresh()
		ui.chapter.council_button.pressed.emit()
		await capture("works-second" if town==2 else "works-third")
		assert(ui.sheet.get_parent().size.y<=720)
		press(job.TITLES[town])
		assert(ui.page=="works_job" and not job.solved())
		case_key(KEY_1)
		case_key(KEY_Z)
		case_key(KEY_H)
		await capture("set-playbill" if town==2 else "nursery")
		for turn in 15:
			if job.solved(): break
			for step in job.hint(): case_key(KEY_1+step)
		assert(job.solved())
		job.accept.pressed.emit()
		assert(ui.page=="" and c.built.back()==town)
		assert(game.focus.distance_to(game.landmarks[town].position)<2.1)
		await capture("hall-opening" if town==2 else "packing-opening")
	game.street_view()
	await capture("valley-crests")
	assert(c.needs_fair(s) and not c.invest(s,c.goal()))
	for town in 3:
		if s.fair.can_build(town,s.funds): ui.build_venue(town)
	for guard in 70:
		if s.fair.ready(): s.fair.opened = true
		if c.finished(): break
		if c.options() and not c.missing(c.goal()).max() and not c.needs_fair(s):
			var town: int = c.goal()
			assert(c.invest(s,town,solve(town,c.built.count(town)/2) if c.needs_job(town) else null))
		else:
			dispatch(s,c.suggestions(s).front())
			for town in 3:
				if s.fair.can_build(town,s.funds): ui.build_venue(town)
	assert(c.finished())
	game.build_shop(4)
	game.refresh()
	ui.chapter.council_button.pressed.emit()
	await capture("harvest-supper")
	press("Works ledger")
	await capture("works-complete")
	assert(ui.sheet.get_parent().size.y<=720)
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Council tests passed")
	quit()
