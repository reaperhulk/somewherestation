extends "res://tests/home_guide.gd"

func sweep():
	var lengths := [[],[]]
	var changed := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			for variant in 2:
				var t = preload("res://closing_tour.gd").new()
				if variant:
					c.yard.host = c.built[0]
					c.orders.sent[home] = [c.built[1]]
					t.linked[home] = 1
				t.prepare(c)
				assert(t.special!=t.standard and t.special.size()==9)
				for call in t.standard: assert(t.special.count(call)==1)
				while t.cursor!=[9,9]: assert(t.arrive(c,t.recommended()))
				var saved: Array = t.record.duplicate()
				t.restart(true)
				assert(t.charter and t.queues[1]==t.special)
				var n: int = t.remaining([0,0])
				if not variant:
					lengths[int(t.guild(c))].append(n)
					if saved.size()!=n: changed += 1
				while t.cursor!=[9,9]: assert(t.arrive(c,t.recommended()))
				assert(t.charter_record.size()==n and t.record==saved)
				var restored = t.get_script().new()
				restored.restore(c,t.pack())
				assert(restored.pack()==t.pack() and restored.cursor==[9,9])
				t.restart()
				assert(t.replay(saved)==[9,9] and t.premium()==18-n)
	print("Co-op ",lengths[0].min(),"–",lengths[0].max()," Guild ",lengths[1].min(),"–",lengths[1].max()," changed ",changed," of 192")
	assert(changed>0)

func run():
	if not render: sweep()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	game.build_shop(4)
	ui.chapter.enabled = true
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,0))
	for guild in [false,true]:
		c.built = [1,1 if guild else 2,0,2,1,0,1,1,0]
		c.tour = preload("res://closing_tour.gd").new()
		var t = c.tour
		t.prepare(c)
		while not c.finished(): dispatch(s,t.recommended())
		game.refresh()
		ui.open("council")
		if not guild: await capture("charter-offer")
		fits()
		press(t.title(c))
		assert(t.charter and not c.finished())
		case_key(KEY_1)
		case_key(KEY_2)
		await capture("guild-express" if guild else "coop-relay")
		fits()
		ui.close()
		dispatch(s,t.plan.front())
		assert(s.save_game(slot,1)==OK)
		var copy := Service.new()
		assert(copy.try_restore(slot)==1 and copy.council.tour.pack()==t.pack())
		var kept: Array = t.pack().duplicate(true)
		ui.open("council")
		press("Pause charter")
		assert(c.finished() and t.paused)
		assert(s.save_game(slot,1)==OK)
		copy = Service.new()
		assert(copy.try_restore(slot)==1 and copy.council.tour.pack()==t.pack())
		copy.council.tour.restart(true)
		assert(copy.council.tour.pack()==kept)
		press("Resume")
		assert(t.pack()==kept and not c.finished())
		ui.close()
		dispatch(s,t.plan.front())
		while not c.finished(): dispatch(s,t.recommended())
		assert(t.premium()>0)
		for i in 3:
			for j in 3:
				var receipt := {}
				s.pair_quote(i,j,receipt)
				var earns := i==1 and j==1 if guild else i+j==3
				assert(receipt.get(t.title(c),0)==(t.premium() if earns else 0))
				assert(receipt.get("Shared trains")==t.bonus())
		game.refresh()
		ui.open("council")
		if guild: await capture("guild-return")
		fits()
		press("Run another tour")
		assert(not t.charter and t.premium()>0)
		assert(s.save_game(slot,1)==OK)
		copy = Service.new()
		assert(copy.try_restore(slot)==1 and copy.council.tour.pack()==t.pack())
		var bad: Array = t.pack().duplicate(true)
		bad[4][1] = [9]
		var check = t.get_script().new()
		check.restore(c,bad)
		assert(not check.premium() and check.record==t.record)
		ui.close()
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Charter tour tests passed")
	quit()
