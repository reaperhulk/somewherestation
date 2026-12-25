extends "res://tests/council.gd"

func reload_game(s):
	assert(s.save_game(slot,1)==OK)
	var resumed := Service.new()
	assert(resumed.try_restore(slot)==1)
	return resumed

func check_contract(i: int,home: int):
	var s = opening()
	s.celebrated = true
	var c = s.council
	assert(c.found(s,home))
	var other := (i+1)%3
	var base: int = s.pair_quote(other,i)
	var regular: int = s.pair_quote(i,i)
	c.plans.partner = i
	assert(s.pair_quote(other,i)==base+3 and s.pair_quote(i,i)==regular)
	var pickup: int = [0,3,2][i]
	var drop: int = [1,2,4][i]
	other = [1,2,0][i]
	dispatch(s,pickup)
	assert(c.plans.loaded)
	dispatch(s,[3,1,0][i])
	assert(c.plans.loaded)
	s = reload_game(s)
	c = s.council
	assert(c.plans.loaded and c.plans.partner==i)
	var bonus: Array = c.yield_for(drop)
	c.plans.loaded = false
	var expected: Array = c.yield_for(drop)
	expected[i] += 2
	expected[other] += 2
	assert(bonus==expected)
	c.plans.loaded = true
	dispatch(s,drop)
	assert(not c.plans.loaded)
	assert(s.book_pair(other,i) and s.serve(2) and s.dispatch()>0)
	assert(reload_game(s).register.entries[0].charges["Freight partner"]==3)

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	assert(s.book_pair(0,1) and s.serve(2) and s.dispatch()>0)
	ui.chapter.enabled = true
	game.refresh()
	var button = ui.chapter.plans_button
	assert(button.visible)
	button.pressed.emit()
	await process_frame
	await process_frame
	await capture("town-plans")
	assert(ui.sheet.get_parent().size.y<=720)
	press("Silver Bend")
	assert(ui.chapter.keys.front()==8 and reload_game(s).council.plans.focus==2)
	button.pressed.emit()
	press("Cottonwood")
	assert(ui.chapter.keys.front()==4)
	for turn in 3:
		assert(s.book_pair(1,1) and s.serve(2) and s.dispatch()>0)
		game.refresh()
		if turn==1: await capture("priority-train")
	var plan = s.council.plans
	assert(plan.focus<0 and plan.partner==1 and reload_game(s).council.plans.partner==1)
	button.pressed.emit()
	await capture("partner-signed")
	press("Red Bluff")
	for town in [0,2]:
		for turn in 3: assert(s.book_pair(town,town) and s.serve(2) and s.dispatch()>0)
	assert(plan.partner==1 and plan.focus<0)
	plan.partner = -1
	ui.open("town_plans")
	press("Silver Bend")
	press("Compare towns")
	assert(plan.partner<0)
	press("Red Bluff")
	var funds: int = s.funds
	press("Sign permanently")
	assert(plan.partner==0 and s.funds==funds-plan.PRICE)
	for home in 3:
		for i in 3:
			check_contract(i,home)
			var trips := simulate(home,0,1,0,-1,i)
			print("Home ",home," partner ",i," trips ",trips)
	var local := Service.new()
	for turn in 2: assert(local.book_pair(0,0) and local.serve(2) and local.dispatch()>0)
	local.council.plans.focus = 0
	var flags = preload("res://flag_stops.gd").new()
	flags.calls = flags.offers(local,[0,1])
	assert(local.book_pair(0,1) and local.serve(2) and local.dispatch()>0 and flags.collect(local))
	assert(reload_game(local).council.plans.partner==0)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Town plans tests passed")
	quit()
