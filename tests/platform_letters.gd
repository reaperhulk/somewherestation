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
	game.build_shop(4)
	ui.chapter.enabled = true
	var s = ui.s
	var c = s.council
	assert(c.found(s,0))
	ui.acknowledge()
	ui.chapter.platform_button.pressed.emit()
	assert(ui.page=="platform_letters")
	await capture("platform-letters")
	ui.close()
	for route in 3:
		await run_line(route,route%2,false)
		await run_line(route,-1,false)
		await run_line(route,route%2,true)
		assert(c.letters.request(c,route)<0)
		assert(c.letters.choices[route]==[route%2])
		assert(c.letters.bonus(route)[c.letters.goods(route,route%2)]==1)
	assert(s.save_game(slot,1)==OK)
	var loaded := Service.new()
	assert(loaded.try_restore(slot)==1 and loaded.council.letters.choices==c.letters.choices)
	for round_no in [1,2]:
		for build in 3:
			for i in 20:
				if c.missing(c.goal()).max()==0: break
				dispatch(s,c.suggestions(s).front())
			var town: int = c.goal()
			assert(c.invest(s,town,solve(town,c.built.count(town)/2) if c.needs_job(town) else null))
		for i in 20:
			for town in 3:
				if s.fair.can_build(town,s.funds): ui.build_venue(town)
			if s.fair.ready():
				s.fair.opened = true
				break
			dispatch(s,c.suggestions(s).front())
		game.refresh()
		ui.chapter.platform_button.pressed.emit()
		await capture("platform-round-%d"%round_no)
		assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
		ui.close()
		for route in 3:
			assert(c.letters.request(c,route)==route*3+round_no)
			await run_line(route,(route+round_no)%2,true)
		ui.chapter.platform_button.pressed.emit()
		await capture("platform-replies" if round_no==1 else "platform-end")
		assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
		ui.close()
	assert(s.save_game(slot,1)==OK)
	assert(loaded.try_restore(slot)==1 and loaded.council.letters.choices==[[0,1,0],[1,0,1],[0,1,0]])
	ui.chapter.platform_button.pressed.emit()
	press("Read past letters")
	await capture("past-letters")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Platform letters tests passed")
	quit()

func run_line(route: int,kind: int,hit: bool,omit := ""):
	var s = ui.s
	var c = s.council
	var index: int = c.letters.request(c,route)
	var before: Array = c.stock.duplicate()
	var gain: Array = c.yield_for(3+route) if c.built.size()<9 else [0,0,0]
	ui.chapter.board.choose(ui,3+route)
	var cab = game.driver
	var offered := false
	var step: float = 1./[12.,30.,60.][route]
	for i in 4500:
		if not game.driver: break
		if cab.junction:
			game._process(.05)
			continue
		var job = cab.booking
		if job.paused:
			assert(not offered and job.index==index)
			offered = true
			var at: float = game.journey
			game._process(3.)
			assert(game.journey==at)
			if hit and index==0:
				await capture("shared-offer" if kind==2 else "platform-offer")
				if render: assert(job.panel.get_global_rect().end.x<=1280)
			if not c.letters.shared(c,index):
				case_key(KEY_3)
				assert(job.paused)
			case_key(KEY_ESCAPE if kind<0 else KEY_1+kind)
			assert((job.windows!=null)==(kind>=0))
			if hit and kind>=0:
				var near: float = game.camera.near
				assert(job.windows.batches.has(job.windows.HEAD)==(kind!=1))
				assert(job.windows.get_child_count()<=4)
				case_key(KEY_V)
				assert(job.visiting and game.coach_shot==2)
				game._process(.5)
				assert(game.journey==at)
				if kind==2: await capture("coach-load-%d"%index)
				case_key(KEY_ESCAPE)
				assert(not job.visiting and game.driver==cab and game.camera.near==near and not job.windows.glow.visible)
			continue
		if cab.waiting<=0.:
			if cab.second_leg and hit:
				if kind==0 and job.progress>=.30 and not job.success:
					if index==0:
						await capture("paper-whistle")
						if "--profile-platform" in OS.get_cmdline_user_args():
							var previous: int = game.quality
							for tier in 3:
								game.quality = tier
								game.configure()
								game.update_view()
								await capture("platform-drive-%d"%tier)
							game.quality = previous
							game.configure()
							game.update_view()
					case_key(KEY_X)
				if kind==2 and omit!="whistle" and job.progress>=.30 and job.progress<=.48 and not job.sounded:
					if hit and index==0:
						var mark: float = job.progress
						var speed: float = cab.speed
						case_key(KEY_V)
						case_key(KEY_X)
						case_key(KEY_SPACE)
						game._process(2.)
						assert(job.progress==mark and cab.speed==speed and not job.sounded and cab.lever==1)
						case_key(KEY_V)
						assert(not job.visiting and cab.scale_line.visible)
						await capture("shared-drive")
					case_key(KEY_X)
				if kind in [1,2] and omit!="coast" and job.progress>=.16 and job.progress<.4 and cab.lever==0:
					case_key(KEY_RIGHT)
				if index==3 and hit and job.progress>=.33 and job.progress<.34 and not written.has("lamps-coast"): await capture("lamps-coast")
				if kind in [1,2] and job.progress>.5 and cab.lever==1: case_key(KEY_UP)
			if cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23:
				case_key(KEY_SPACE)
		game._process(step)
	assert(offered and not game.driver)
	for i in 900:
		if not game.moving: break
		game._process(.08)
	assert(not game.moving)
	if hit:
		gain[c.letters.goods(route,kind)] += 1 if kind==2 else 3
		if kind==2: gain[2] += 1
	# The optional booking can fail independently of the two platform stops.
	var sisters: Array = s.charter.sister_goods(c,3+route)
	if sisters:
		for i in 3: gain[i] += sisters[i]
	for i in 3: assert(c.stock[i]==before[i]+gain[i])
	assert(c.letters.choices[route].size()==index%3+int(hit))
	if hit: assert(not c.letters.deliver(s,index,kind))
