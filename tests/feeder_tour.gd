extends "res://tests/tour_crew.gd"

const Feeder = preload("res://feeder.gd")

func survey_links():
	var improved := [0,0]
	var different := [0,0]
	var saving := [0,0]
	var choices := 0
	var conflict := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var base: Array = c.peddler.estimate(c)
			for source in 3:
				if c.built.count(source)<2: continue
				var a := Feeder.estimate(c,source,Feeder.STOPS[source][0])
				var b := Feeder.estimate(c,source,Feeder.STOPS[source][1])
				choices += 1
				for k in 2:
					assert(maxi(a[k],b[k])<=base[k])
					if a[k]!=b[k]: different[k] += 1
					var gain: int = base[k]-mini(a[k],b[k])
					if gain: improved[k] += 1
					saving[k] = maxi(saving[k],gain)
				if (a[0]-b[0])*(a[1]-b[1])<0:
					if not conflict: print("Split ",home,c.built," source ",source," times ",a,b)
					conflict += 1
			assert(not c.tour.queues[0] and c.feeders.max()<0)
	print("Feeder choices ",choices," faster ",improved," different ",different," saved ",saving," conflicting ",conflict)

	assert(choices==534 and different==[168,174] and conflict==18)

func check_link(stop: int):
	var s = opening()
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [2,2,0,1,1,0,1,1]
	c.stock = [50,50,50]
	s.cab_grades = 5
	var v = preload("res://works_plan.gd").new().projected(c)
	var expected := Feeder.estimate(v,2,stop)
	assert(expected==[[13,11],[12,12]][stop])
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.build_shop(4)
	game.refresh()
	if stop==1:
		ui.open("feeders")
		await capture("feeder-tours")
		ui.close()
	c.feeders[2] = stop
	assert(c.invest(s,0,solve(0,1)))
	var t = c.tour
	assert(reload_game(s).council.tour.feeders==c.feeders)
	game.build_shop(4)
	game.refresh()
	var met := false
	for kind in 2:
		if kind:
			c.feeders[2] = 1-stop
			t.restart(true)
		t.prepare(c)
		assert(t.remaining([0,0])==expected[kind])
		for i in 18:
			if c.finished(): break
			var line: int = t.recommended()
			if not met and t.feeder(t.cursor)==stop and line==t.next(t.cursor,0):
				met = true
				game.refresh()
				ui.open("council")
				var panel = ui.sheet.get_node("TourBoard")
				var prev: Array = t.cursor.duplicate()
				case_key(KEY_H)
				assert("Collect" in panel.advice.text)
				if stop: await capture("feeder-board")
				case_key(KEY_2)
				assert(panel.at==[prev[0],prev[1]+1])
				case_key(KEY_Z)
				case_key(KEY_1)
				assert(panel.at==[prev[0]+1,prev[1]+1])
				var loaded = reload_game(s).council.tour
				assert(loaded.plan==[line] and loaded.feeder(loaded.cursor)==stop)
				ui.close()
				ui.chapter.board.choose(ui,line)
				var cab = game.driver
				for tick in 500:
					if not cab.junction: break
					game._process(.03)
				assert(t.feeder_aboard()==stop and t.aboard.size()==2)
				case_key(KEY_P)
				assert(cab.spring_view.feeder_stop==stop and cab.spring_view.chosen==0)
				var view = cab.spring_view
				assert(view.carvings.size()==2 and view.get_child_count()==4)
				assert(view.batches[0].mesh.get_faces().size()==30)
				var original: Transform3D = view.batches[view.HEAD].get_instance_transform(0)
				for seat in 2:
					if seat:
						var before: Array = view.angles.duplicate()
						case_key(KEY_3)
						assert(before==view.angles)
					assert(cab.label.text==preload("res://tour_stories.gd").FEEDER[2][stop][seat])
					var film := render and "--coach-film" in OS.get_cmdline_user_args()
					if film: await record_turn(seat,0,11)
					else:
						for frame in 11: game._process(.04)
					assert(view.angles[0].x>0. and view.angles[1].x<0.)
					assert(view.heights[seat]==1. and view.heights[1-seat]==0.)
					if render: assert(not view.batches[view.HEAD].get_instance_transform(0).is_equal_approx(original))
					if film: await record_turn(seat,11,60)
					elif stop:
						await capture("feeder-coach-"+str(seat))
						if not seat and render and "--profile-coach" in OS.get_cmdline_user_args():
							await profile_coach(view)
				for frame in 25: game._process(.04)
				assert(view.heights==[0.,0.] and not view.lifting.has(true))
				case_key(KEY_1)
				assert(view.angles==[Vector2.ZERO,Vector2.ZERO])
				if render: assert(view.batches[view.HEAD].get_instance_transform(0).is_equal_approx(original))
				case_key(KEY_P)
				finish_leg()
			else: dispatch(s,line)
			if kind and i==2:
				t.pause_charter()
				var held = reload_game(s).council
				assert(held.tour.paused==t.paused and held.tour.feeders[2]==stop)
				held.tour.restart(true)
				t.restart(true)
				assert(held.tour.cursor==t.cursor)
		var saved = reload_game(s).council
		assert(c.finished() and t.runs.size()==expected[kind] and saved.tour.pack()==t.pack())
		assert(saved.tour.feeders[2]==stop and saved.feeders==c.feeders)
		print("Receiver ",stop," schedule ",kind," trains ",t.runs.size()," joined ",met)
	assert(met)
	if stop:
		# A crowded charter has to keep the coach, mail and yard controls visible.
		s.cab_grades = 7
		c.feeders = [-1,0,0]
		c.yard.host = 1
		c.first.seals = 3
		c.peddler.partners = [2,2,0]
		c.shift.school.crews = 6
		var crowded = t.get_script().new()
		c.tour = crowded
		crowded.prepare(c)
		crowded.select_schedule(true)
		c.finale = 0
		game.refresh()
		ui.open("council")
		await capture("feeder-charter")
		if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
		ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	if render:
		# Drain the Vulkan frame queue after releasing the temporary window batches.
		for frame in 5: await RenderingServer.frame_post_draw
	await process_frame

func profile_coach(view):
	var saved: int = game.quality
	for k in view.batches:
		var b = view.batches[k]
		print("shape ",k,": ",b.instance_count," x ",b.mesh.get_faces().size()/3)
	for tier in 3:
		game.quality = tier
		game.configure()
		game.update_view()
		for shown in [false,true]:
			view.visible = shown
			for step in 4: await RenderingServer.frame_post_draw
			var counts := []
			for kind in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					counts.append(root.get_render_info(kind,metric))
			print("Coach tier ",tier," visible ",shown," ",counts)
	game.quality = saved
	game.configure()
	game.update_view()

func record_turn(seat: int,start: int,end: int):
	for frame in range(start,end):
		game._process(1./24.)
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		assert(picture.save_png("build/coach-film/%03d.png"%(60*seat+frame))==OK)

func run():
	if not render: survey_links()
	await check_link(1)
	if not render: await check_link(0)
	DirAccess.remove_absolute(slot)
	print("Feeder tour tests passed")
	quit()
