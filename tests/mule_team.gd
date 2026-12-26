extends "res://tests/winter_visits.gd"

func run():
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
	game.build_shop(4)
	game.refresh()
	c.tour.cursor = [9,9]
	var w = c.winter
	for i in 3:
		c.built = []
		c.home = (i+1)%3
		for j in 3: c.built.append_array([(i+2)%3,(i+2)%3,c.home])
		w.supplied = [i]
		game.fit_works()
		var site = game.landmarks[i]
		assert(cost(site)[0]==5 and cost(site)[1]<190)
		print("Team ",i," batches and pieces ",cost(site))
		ui.open("winter")
		case_key(KEY_7+i)
		assert(w.viewing(game)==i and site.team and not site.is_processing())
		case_key(KEY_TAB)
		assert(w.viewing(game)==i and game.focus==w.team_view(site,i))
		assert(game.shadow_range==game.ShadowRange.TEAM)
		var saved: Array = w.pack().duplicate(true)
		ui.hide()
		await capture("mule-stop-%d"%i)
		if render and "--profile" in OS.get_cmdline_user_args():
			if "--compare" in OS.get_cmdline_user_args():
				print("Default shadows")
				var delivered: Array = w.supplied
				w.supplied = []
				await profile(i)
				w.supplied = delivered
				print("Portrait shadows")
			await profile(i)
		ui.show()
		case_key(KEY_SPACE)
		case_key(KEY_SPACE)
		assert(site.is_processing() and site.team.bites==1)
		site._process(1.04)
		if render:
			var hand: Transform3D = site.batches[2].get_instance_transform(site.team.sleeve[2])
			assert(hand.origin.y>site.team.sleeve[3].origin.y+.07)
		site.set_process(false)
		ui.hide()
		await capture("mule-apple-%d"%i)
		ui.show()
		site._process(2.)
		if render: assert(site.batches[2].get_instance_transform(site.team.apple).is_equal_approx(site.team.fruit))
		assert(not site.is_processing() and w.pack()==saved)
		case_key(KEY_SPACE)
		assert(site.team.bites==2 and site.team.TALES[i][1] in ui.instruction.text)
		site._process(3.)
		case_key(KEY_TAB)
		assert(game.focus.is_equal_approx(site.to_global(w.LOOK[i])))
		case_key(KEY_ENTER)
		assert(ui.page=="winter")
		w.supplied.append_array([c.home,(i+2)%3])
		game.fit_works()
		assert(game.landmarks[i]==site and site.team.bites==2)
		assert(not game.landmarks[c.home].team)
		ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.porch_music.silence()
	game.free()
	# Let the mixer release the final Silver Bend playback before quitting.
	if not render: await create_timer(.35).timeout
	if render:
		for frame in 5: await RenderingServer.frame_post_draw
	await process_frame
	print("Mule team tests passed")
	quit()
