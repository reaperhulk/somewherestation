extends "res://tests/council.gd"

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
	assert(c.found(s,0))
	var iron = c.iron
	assert(not iron.unlocked(c,2))
	game.refresh()
	await ride(0,false,30)
	assert(not iron.proven)
	for i in 6:
		if i in [2,4]:
			c.built.append_array([1,2,0])
			s.fair.opened = true
			game.refresh()
		await ride(i,true,[12,30,60][i%3])
		assert(iron.fitted[i/2]==i and iron.proven==(2<<i)-1)
		if i in [2,3]:
			c.charge = 0
			dispatch(s,iron.sponsor(i))
			assert(c.charge==1)
			dispatch(s,5)
			assert(c.charge==0)
		if i==4: assert(s.register.entries[0].charges["Smooth stop"]==4)
	assert(s.register.entries[0].charges["Smooth stop"]==14)
	var receipt := {}
	s.pair_quote(2,0,receipt)
	assert(receipt["Parlor coach"]==8)
	assert(c.yield_for(2)[0]==2 and c.yield_for(1)[0]==0)
	var late := Service.new()
	late.council.home = 0
	late.council.built = [2,2,0,2,2,0,2,2,0]
	late.council.iron.fitted = [1,3,5]
	var fees := {}
	late.pair_quote(2,2,fees)
	assert(fees["Steel rack"]==4 and fees["Parlor coach"]==12)
	game.refresh()
	ui.chapter.band.pressed.emit()
	await capture("engine-works")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	press("Fit    /    Air brake")
	press("Fit Air brake")
	assert(iron.fitted==[0,3,5])
	press("See the tender")
	await capture("works-tender")
	assert(s.save_game(slot,1)==OK)
	var copy := Service.new()
	assert(copy.try_restore(slot)==1 and copy.council.iron.fitted==iron.fitted and copy.council.iron.proven==63)
	assert(copy.register.entries[0].charges["Smooth stop"]==14)
	for bad in [[0,[0,2,4]],[64,[0,2,4]],[1,[0,3,-1]],[63,[0,0,5]],[3,["1",-1,-1]]]:
		var fresh = preload("res://iron_works.gd").new()
		fresh.restore(c,bad)
		assert(not fresh.proven and fresh.fitted==[-1,-1,-1])
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Engine works tests passed")
	quit()

func ride(id: int,good: bool,fps: int):
	var iron = ui.s.council.iron
	ui.chapter.band.pressed.emit()
	assert(ui.page=="iron_works")
	press("Test    /    "+iron.PARTS[id])
	if id==4: await capture("works-card")
	press("Drive ")
	var cab = game.driver
	assert(cab and cab.trial)
	var trial = cab.trial
	if id==1: assert(is_equal_approx(cab.resistance,3.25))
	if id>1: assert(is_equal_approx(cab.thrust,2.0625))
	var shown := false
	for tick in 5000:
		if not game.driver: break
		if good and trial.active():
			var goal: float = trial.goals[trial.hit]
			var lever := 1 if absf(trial.prediction()-goal)<=trial.BAND else (0 if trial.prediction()<goal else 2)
			if cab.lever!=lever: case_key([KEY_UP,KEY_RIGHT,KEY_SPACE][lever])
			if not shown and id==5 and trial.hit==1 and cab.lever==1 and trial.posts[1]-cab.metres<4.5:
				await capture("works-trial")
				shown = true
		elif cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.2: case_key(KEY_SPACE)
		game._process(1./fps)
	for tick in 800:
		if not game.moving: break
		game._process(.08)
	assert(not game.driver and not game.moving)
	assert(bool(iron.proven&(1<<id))==good)
