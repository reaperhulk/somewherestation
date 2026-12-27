extends "res://tests/early_services.gd"

func drive_trial(owner: int,win: bool,threshold := .23,show_pair := false):
	var s = ui.s
	var c = s.council
	c.prioritize(owner)
	game.refresh()
	ui.open("council")
	if show_pair: await capture("crews-plan")
	if win and not s.celebrated:
		await capture("apprentice-plan-%d"%owner)
		assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
	case_key(KEY_F)
	var cab = game.driver
	assert(cab and c.first.pending<0)
	for tick in 300:
		if not cab.junction: break
		game._process(.05)
	var trial = cab.pilot
	print("Training ",owner," for ",c.home," win ",win," early ",not s.celebrated," actual ",s.register.entries[0].train)
	assert(trial and trial.apprentice and trial.workshop==owner and trial.route==c.home)
	var shot := false
	for tick in 4800:
		if not game.driver: break
		if trial.active() and win:
			if not shot and trial.progress>.29 and not s.celebrated:
				shot = true
				await capture("apprentice-drive-%d"%owner)
				assert(cab.size.x<=1280)
			match owner:
				0:
					if trial.progress>.55 or (trial.progress>.19 and trial.progress<.42):
						if cab.lever!=1: case_key(KEY_RIGHT)
					elif cab.lever!=0: case_key(KEY_UP)
				1:
					if cab.speed>=5. and cab.lever==0: case_key(KEY_RIGHT)
					elif cab.speed<4.2 and cab.lever==1: case_key(KEY_UP)
				2:
					if trial.inside(): case_key(KEY_X)
		elif cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=threshold:
			if show_pair:
				assert(cab.scale_line.survey and "Both crews" in cab.label.text)
				await capture("crews-blue")
			case_key(KEY_SPACE)
		game._process(1./30.)
	finish(owner)

func attempt(owner: int,win: bool):
	var s = ui.s
	var c = s.council
	await drive_trial(owner,win)
	assert(bool(c.first.apprentices&(1<<owner))==win)
	assert(not c.first.seals and reload_game(s).council.first.apprentices==c.first.apprentices)
	if not win: return
	ui.open("council")
	case_key(KEY_F)
	assert(not game.driver)
	ui.close()
	for target in c.options():
		var copy = reload_game(s)
		var v = copy.council
		copy.celebrated = true
		v.stock = [10,10,10]
		v.prioritize(target)
		assert(v.invest(copy,target,solve(target,0)))
		assert(not v.first.apprentices)
		assert(v.first.qualified(v.home)==(target==owner))
		if target==owner:
			assert(v.first.target==v.home)
			if s.celebrated: assert(reload_game(copy).council.first.qualified(v.home))

	if not s.celebrated: return
	# A draft for the other endpoint survives the home qualification.
	var saved = reload_game(s)
	var future = saved.council
	var other: int = 3-owner-c.home
	future.partnership = [owner,other,other]
	future.stock = [10,10,10]
	assert(future.invest(saved,owner,solve(owner,0)))
	assert(future.first.qualified(c.home) and not future.first.qualified(other))
	assert(future.first.target==other and future.goal()==other)
	assert(reload_game(saved).council.first.target==other)
	assert(s.save_game(slot,1)==OK)
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	for bad in [8,-1,1<<c.home,"2",[]]:
		data.set_value("station","apprentices",bad)
		assert(data.save(slot)==OK)
		var clean := Service.new()
		assert(clean.try_restore(slot)==1 and not clean.council.first.apprentices)

func run():
	for early in [true,false]:
		if render and not early: continue
		for owner in 3:
			game = preload("res://station.tscn").instantiate()
			game.service = start() if early else opening()
			root.add_child(game)
			game.set_process(false)
			ui = game.desk
			ui.chapter.enabled = true
			var s = ui.s
			s.celebrated = not early
			s.fair.opened = not early
			assert(s.council.found(s,(owner+(1 if early else 2))%3))
			game.build_shop(2 if early else 4)
			if not render: await attempt(owner,false)
			await attempt(owner,true)
			game.free()
			await process_frame
	DirAccess.remove_absolute(slot)
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	await create_timer(.4).timeout
	print("Apprentices tests passed")
	quit()
