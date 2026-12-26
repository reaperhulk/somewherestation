extends "res://tests/trade_circuit.gd"

func survey_pacts():
	var totals := 0
	var faster := [0,0]
	var different := [0,0]
	var saved := [0,0]
	var together := 0
	for home_town in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home_town
			for i in 6:
				c.built.append((home_town+1+((path>>i)&1))%3)
				if i%2: c.built.append(home_town)
			var p = c.peddler
			var base: Array = p.estimate(c)
			for owner in 3:
				if c.built.slice(0,8).count(owner)<2: continue
				totals += 1
				var a: Array = p.estimate(c,owner,(owner+1)%3)
				var b: Array = p.estimate(c,owner,(owner+2)%3)
				for j in 2:
					assert(maxi(a[j],b[j])<=base[j])
					var gain: int = base[j]-mini(a[j],b[j])
					if gain: faster[j] += 1
					if a[j]!=b[j]: different[j] += 1
					saved[j] = maxi(saved[j],gain)
				if a[0]<b[0] and b[1]<a[1] or b[0]<a[0] and a[1]<b[1]:
					if not together: print("Tradeoff ",c.built," owner ",owner," baseline ",base," routes ",a,b)
					together += 1
	print("Pacts ",totals," better ",faster," different ",different," saved ",saved," conflicting ",together)
	assert(totals==534 and faster==[192,162] and different==[132,120] and together==12)

func run():
	if not render: survey_pacts()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,0))
	var p = c.peddler
	c.built = [1,1]
	c.stock = [2,2,2]
	c.restore_sites([1,1,0,2,2,0,1,1,0])
	assert(c.sites)
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	case_key(KEY_J)
	case_key(KEY_R)
	await capture("pact-departures")
	case_key(KEY_T)
	assert(ui.page=="circuit_tour")
	var forecast = preload("res://works_plan.gd").new().projected(c)
	assert(p.estimate(forecast)==[12,12])
	assert(p.estimate(forecast,1,0)==[12,11] and p.estimate(forecast,1,2)==[11,12])
	assert(not c.tour.queues[0] and p.partners.max()<0)
	await capture("pact-tours")
	case_key(KEY_ESCAPE)
	assert(ui.page=="trade_circuit")
	await ride(p,1,3,1)
	assert(p.partners.max()<0)
	ui.open("trade_circuit")
	case_key(KEY_T)
	await capture("pact-pending")
	case_key(KEY_T)
	await ride(p,1,2,3)
	assert(p.partners==[-1,2,-1] and reload_game(s).council.peddler.partners==p.partners)
	c.stock = [60,60,60]
	assert(c.invest(s,0,solve(0,0)))
	assert(not p.used and p.partners[1]==2)
	game.build_shop(4)
	game.refresh()
	ui.open("trade_circuit")
	await ride(p,1,5,1)
	ui.open("trade_circuit")
	await ride(p,1,6,3)
	assert(p.partners[1]==2)
	for i in range(3,8):
		var town: int = c.goal()
		assert(c.invest(s,town,solve(town,c.built.count(town)/2) if c.needs_job(town) else null))
	assert(c.built==[1,1,0,2,2,0,1,1])
	game.build_shop(4)
	game.refresh()
	ui.open("trade_circuit")
	case_key(KEY_T)
	assert(ui.page=="circuit_tour")
	await capture("pact-signed")
	assert(ui.sheet.get_parent().size.y<=720)
	ui.close()
	forecast = preload("res://works_plan.gd").new().projected(c)
	assert(p.estimate(forecast)==[11,12] and forecast.tour.partners==p.partners)
	assert(c.invest(s,0,solve(0,1)))
	var t = c.tour
	t.prepare(c)
	assert(t.partners==p.partners)
	game.build_shop(4)
	var used_pact := false
	for kind in 2:
		if kind: t.restart(true)
		var target: int = t.remaining([0,0])
		assert(target==[11,12][kind])
		while not c.finished():
			var line: int = t.recommended()
			if t.pact(t.cursor) and line==t.next(t.cursor,0) and not used_pact:
				used_pact = true
				var pos: Array = t.cursor.duplicate()
				var link: int = t.connection(pos,line)
				assert(link==4)
				game.refresh()
				ui.open("council")
				var board = ui.sheet.get_node("TourBoard")
				case_key(KEY_H)
				await capture("pact-train")
				assert(ui.sheet.get_parent().size.y<=720)
				case_key(KEY_2)
				assert(board.at==[pos[0],pos[1]+1])
				case_key(KEY_Z)
				case_key(KEY_1)
				assert(board.at==[pos[0]+1,pos[1]+1])
				var saved = reload_game(s).council
				assert(saved.tour.pack()==t.pack() and saved.tour.pact(saved.tour.cursor))
				ui.close()
				dispatch(s,line)
				assert(t.post&link and t.aboard.size()==2)
			else: dispatch(s,line)
		assert(t.runs.size()==target)
		var restored = reload_game(s).council
		assert(restored.finished() and restored.tour.pack()==t.pack() and restored.tour.partners==p.partners)
	assert(used_pact)
	# A pact still applies with all yard tickets spent, even on the charter.
	c.yard.host = 1
	c.first.seals = 5
	p.partners = [2,2,0]
	var check = t.get_script().new()
	check.prepare(c)
	for kind in 2:
		check.select_schedule(bool(kind))
		var count := 0
		for i in 9:
			for j in 9:
				var at := [i,j,check.tickets]
				if not check.pact(at): continue
				count += 1
				assert(check.transfer(at))
				assert(check.advance(at,check.next(at,0)).slice(0,2)==[i+1,j+1])
				var fresh: Array = check.advance([i,j],check.next(at,0))
				assert(fresh==[i+1,j+1])
		assert(count>0)
	c.tour = check
	check.cursor = [0,0]
	c.finale = 0
	game.refresh()
	ui.open("council")
	await capture("pact-charter")
	if render:
		var panel: Rect2 = ui.sheet.get_parent().get_global_rect()
		assert(root.get_visible_rect().encloses(panel))
	ui.close()
	var bad = p.get_script().new()
	bad.restore_partners(c,[0,4,"1"])
	assert(bad.partners.max()<0)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Circuit tour tests passed")
	quit()
