extends "res://tests/home_guide.gd"

# Breadth-first over reachable cursor positions. Score the first visit
# to each possible reunion with the ordinary cheapest suffix.
func check_invitation(planner,c) -> int:
	var v = planner.forecast(c,c.built)
	var offer = planner.services.invitation(v)
	var t = v.tour
	var slots: int = t.reunions.crew_slots(v)
	var minimum := 19
	var pinned := 19
	for charter in [false,true]:
		t.select_schedule(charter)
		var baseline: int = t.remaining([0,0])
		assert(offer.runs[int(charter)]==baseline)
		if not slots: continue
		var queue := [[0,0]]
		var depth := {[0,0]:0}
		while queue:
			var at: Array = queue.pop_front()
			for line in t.options(at):
				var next: Array = t.advance(at,line)
				if not depth.has(next):
					depth[next] = depth[at]+1
					queue.append(next)
				if not (slots&(1<<at[0])) or next[0]==at[0] or next[1]==at[1]: continue
				if t.queues[0][at[0]]!=t.queues[1][at[1]]: continue
				var cost: int = depth[at]+1+t.remaining(next)-baseline
				minimum = mini(minimum,cost)
				if offer.pin==at[0]+1 and charter==(offer.when=="Charter"): pinned = mini(pinned,cost)
	assert(pinned==minimum and offer.extra==minimum)
	assert(bool(offer.pin)==(minimum<19))
	return minimum

func survey():
	var planner := preload("res://works_plan.gd").new()
	var c = preload("res://valley_council.gd").new()
	var checked := 0
	var costs := {}
	for home in 3:
		c.home = home
		var plans := []
		for mask in 64:
			c.built = []
			for i in 6:
				c.built.append((home+1+((mask>>i)&1))%3)
				if i%2: c.built.append(home)
			planner.base = home
			var cost := check_invitation(planner,c)
			costs[cost] = costs.get(cost,0)+1
			if mask%8==0:
				c.yard.host = home
				check_invitation(planner,c)
				c.yard.host = -1
			var road: int = c.outings.stage(c)
			var city: int = c.outings.terminal(c)
			var index: int = road if road>=0 else 3*posmod(city-home,3)+c.built.count(city)-4
			plans.append([c.built,index])
		for start in plans:
			for locked in 10:
				var nearest := {}
				for other in plans:
					if start[0].slice(0,locked)!=other[0].slice(0,locked): continue
					var n := 0
					for i in 9:
						if start[0][i]!=other[0][i]: n += 1
					nearest[other[1]] = mini(nearest.get(other[1],7),n)
				planner.freight.compare(home,start[0],locked)
				var left: int = (home+1)%3
				for n in 7:
					var option = planner.freight.choices[n]
					var prefix: Array = start[0].slice(0,locked)
					var possible: bool = prefix.count(left)<=n and prefix.count((home+2)%3)<=6-n
					assert(possible==not option.is_empty())
					if option:
						assert(option.sites.slice(0,locked)==prefix and option.sites.count(left)==n)
						assert(option.changed.size()==absi(start[0].count(left)-n))
				planner.services.compare(home,start[0],locked)
				var choices: Dictionary = planner.services.choices
				assert(choices.size()==nearest.size())
				for k in nearest:
					assert(choices.has(k) and choices[k].changed.size()==nearest[k])
					assert([choices[k].sites,k] in plans)
					assert(choices[k].sites.slice(0,locked)==start[0].slice(0,locked))
					checked += 1
	print("Invitation costs (19 for balanced) ",costs)
	print("Verified ",checked," minimum edits across 192 drafts at 10 construction stages")

func compare_pairs(s,p):
	var f = p.pairs
	var before: Array = s.council.pack().duplicate(true)
	for home in 3:
		var results := []
		for route in f.SAMPLES[home]:
			f.trains = route.duplicate()
			f.compare(s,home)
			var winners := 0
			for i in 4:
				var option = f.choices[i]
				var trial = option.railway
				var standard: bool = not trial.missing(home).max()
				var ready: bool = standard or trial.Bids.offer(trial,home)==trial.Bids.PACT
				assert(ready==option.ready and option.allowed)
				if ready: winners |= 1<<i
			results.append(winners)
		print("Founding routes ",home," ",results)
		assert(results==[[6,1,8,4],[6,1,8,2],[1,3,15]][home])
	assert(before==s.council.pack())

func run():
	if not render: survey()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.s.celebrated = true
	ui.s.fair.opened = true
	game.build_shop(4)
	ui.chapter.enabled = true
	game.refresh()
	var p = ui.chapter.board.planner
	var c = ui.s.council
	compare_pairs(ui.s,p)
	ui.open("council")
	press("Red Bluff")
	press("Nine works")
	case_key(KEY_L)
	var initial: Array = p.draft.duplicate()
	case_key(KEY_M)
	assert(ui.page=="market_forecast")
	await capture("freight-futures")
	fits()
	case_key(KEY_4)
	assert(ui.page=="works_plan" and p.draft.count(2)==3 and p.service_edits==["4","5","6"])
	case_key(KEY_Z)
	assert(p.draft==initial and not c.sites)
	press("M    Markets")
	case_key(KEY_ESCAPE)
	assert(p.draft==initial and ui.page=="works_plan")
	case_key(KEY_F)
	assert(ui.page=="founding_pairs" and p.pairs.trains==[0,5,0,5])
	await capture("founders-red")
	fits()
	case_key(KEY_H)
	await capture("founders-guild")
	fits()
	assert(p.pairs.trains==[0,0,5,3])
	case_key(KEY_X)
	for n in 7: case_key(KEY_6)
	assert(p.pairs.trains.size()==6)
	case_key(KEY_Z)
	assert(p.pairs.trains.size()==5)
	await capture("founders-flyer")
	fits()
	case_key(KEY_ESCAPE)
	assert(ui.page=="works_plan" and p.draft==initial)
	press("F    First two works")
	case_key(KEY_C)
	assert(ui.page=="works_plan" and p.service_edits==["1"] and p.draft.slice(0,2)==[2,1])
	assert(c.home<0 and not c.sites)
	case_key(KEY_Z)
	assert(p.draft==initial and not p.service_edits)
	case_key(KEY_S)
	assert(ui.page=="service_plans" and p.services.choices.size()==9)
	await capture("service-choices")
	fits()
	case_key(KEY_T)
	assert(ui.page=="tour_plans" and p.draft==initial and c.home<0)
	await capture("service-tours")
	fits()
	case_key(KEY_T)
	assert(ui.page=="service_plans")
	press("T    Compare tours")
	case_key(KEY_4)
	assert(p.draft.count(1)==4 and ui.page=="works_plan")
	case_key(KEY_Z)
	assert(p.draft==initial)
	case_key(KEY_S)
	fits()
	case_key(KEY_ESCAPE)
	assert(p.draft==initial and ui.page=="works_plan")
	press("S    Plan by service")
	case_key(KEY_3)
	assert(ui.page=="works_plan" and c.home<0 and c.sites.is_empty())
	assert(p.draft==[1,1,0,1,2,0,2,2,0] and p.service_edits==["4","5","6"])
	case_key(KEY_1)
	assert(p.service_edits.is_empty())
	case_key(KEY_Z)
	assert(p.service_edits==["4","5","6"])
	press("Z    Undo")
	assert(p.draft==initial and not p.service_edits)
	case_key(KEY_S)
	case_key(KEY_3)
	await capture("service-revised")
	fits()
	case_key(KEY_C)
	await capture("service-spring")
	fits()
	case_key(KEY_ESCAPE)
	press("Keep for practice")
	press("Confirm permanent home")
	assert(c.sites==p.draft)
	c.stock = c.price(1)
	assert(c.invest(ui.s,1,solve(1,0)))
	ui.open("council")
	press("Edit nine works")
	case_key(KEY_M)
	case_key(KEY_1)
	assert(ui.page=="market_forecast" and not p.freight.choices[0])
	await capture("freight-fixed")
	fits()
	case_key(KEY_2)
	assert(p.draft.front()==1 and p.draft.count(2)==5 and p.draft!=c.sites)
	case_key(KEY_Z)
	assert(p.draft==c.sites and not p.history)
	case_key(KEY_F)
	case_key(KEY_D)
	assert(ui.page=="founding_pairs" and not p.pairs.choices[3].allowed)
	await capture("founders-fixed")
	fits()
	case_key(KEY_ESCAPE)
	case_key(KEY_S)
	assert(not p.history and not p.services.choices.has(1))
	case_key(KEY_2)
	assert(ui.page=="service_plans" and p.draft==c.sites)
	await capture("service-locked")
	fits()
	case_key(KEY_T)
	case_key(KEY_2)
	assert(ui.page=="tour_plans" and p.draft==c.sites)
	await capture("tour-locked")
	fits()
	case_key(KEY_8)
	assert(p.draft.count(2)==5 and p.draft.front()==1 and p.draft!=c.sites)
	press("Save building order")
	assert(c.sites==p.draft)
	assert(ui.s.save_game(slot,1)==OK)
	var saved := Service.new()
	assert(saved.try_restore(slot)==1 and saved.council.sites==c.sites)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Service plans tests passed")
	quit()
