extends "res://tests/council.gd"

func audit(road):
	# Enumerate all 24 orders times six ways to divide the crates.
	var states := {}
	for a in "ABCD":
		for b in "ABCD".replace(a,""):
			for d in "ABCD".replace(a,"").replace(b,""):
				var crates: String = a+b+d+"ABCD".replace(a,"").replace(b,"").replace(d,"")
				for l in 3:
					for r in 3:
						if l+r<2: continue
						var start := [crates.left(l),crates.substr(l,4-l-r),crates.right(r)]
						states[start] = true
	assert(states.size()==144)
	for a in states:
		for host in 3:
			for player in [0,2,4]:
				if host==player/2: continue
				var goal: Array = road.target(player,host)
				var at: Array = a
				for key in road.solve(a,goal):
					assert(key in road.routes(at))
					at = road.shift(at,key)
				assert(at==goal)
	print("Checked 144 shed arrangements for each of six road destinations")

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	game.build_shop(4)
	ui.chapter.enabled = true
	s.celebrated = true
	var c = s.council
	assert(c.found(s,2))
	c.built = [0,0,2,0,1,2]
	s.fair.opened = true
	var t = c.troupe
	t.shows = [[4,1,3],[0,4,3],[1,4,3]]
	var road = t.road
	if not render: audit(road)
	game.refresh()
	ui.chapter.band.pressed.emit()
	press("Road show")
	await capture("road-host")
	press("Book Cottonwood")
	assert(road.sheds==["AD","","BC"])
	press("Hint")
	assert(road.advice!="")
	await capture("road-sheds")
	var count := 0
	for act in 3:
		if act:
			ui.chapter.band.pressed.emit()
			press("Road show")
			press("Book Red Bluff")
		var path: Array = road.solve(road.sheds,road.target(road.lead,road.host))
		assert(path.size()>=2)
		for key in path: press(road.describe(c,road.preview(),key))
		assert(road.preview()==road.target(road.lead,road.host))
		press("Undo")
		press(road.describe(c,road.preview(),path.back()))
		assert(road.plan==path and c.suggestions(s).front()==road.line_for(c,path.front()))
		if not act:
			await capture("road-plan")
			press("Drive ")
			assert(game.driver)
			case_key(KEY_ESCAPE)
			for tick in 800:
				game._process(.06)
				if not game.moving and not game.driver: break
			assert(road.moves==1)
		else: ui.close()
		dispatch(s,1)
		assert(road.plan.size()==path.size()-int(not act))
		assert(s.save_game(slot,1)==OK)
		var copy := Service.new()
		assert(copy.try_restore(slot)==1 and copy.council.troupe.road.pack()==road.pack())
		while road.plan: dispatch(s,road.line_for(c,road.plan.front()))
		assert(road.bills.size()==act+1 and road.lead<0)
		count += path.size()
		game.refresh()
	ui.chapter.band.pressed.emit()
	press("Press notices")
	await capture("road-reviews")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	game.build_shop(4)
	press("See Red Bluff")
	await capture("road-prizes")
	var receipt := {}
	s.pair_quote(0,2,receipt)
	assert(receipt["Road show"]==6 and road.fare(1)==3)
	assert(c.visit_mask(3)==2 and c.visit_mask(4)==1 and c.visit_mask(5)==0)
	c.charge = 5
	dispatch(s,3)
	assert(c.charge==0)
	assert(s.save_game(slot,1)==OK)
	var restored := Service.new()
	assert(restored.try_restore(slot)==1 and restored.council.troupe.road.bills==road.bills)
	for bad in [[[],1,1,["AD","BC",""],[7],0],[[],1,1,["AD","BB",""],[],0],[[[0,0]],-1,-1,[],[],0]]:
		var fresh = preload("res://road_show.gd").new()
		fresh.restore(c,bad)
		assert(not fresh.bills and fresh.lead<0)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Road show tests passed on ",count," trains")
	quit()
