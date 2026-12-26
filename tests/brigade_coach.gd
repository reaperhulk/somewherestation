extends "res://tests/garden_shuttle.gd"

func census_crews():
	var savings := []
	var routed := 0
	var changed := 0
	var total := 0
	var sums := []
	for owner in 3:
		for size in 7:
			if owner and size==3: continue
			if "--exhaustive" not in OS.get_cmdline_user_args() and size!=2: continue
			var c := preload("res://valley_council.gd").new()
			c.built = [owner,owner,owner]
			for i in 6: c.built.append((owner+1+int(i>=size))%3)
			var w = c.coach
			for base in 3:
				for direction in [1,2]:
					c.winter.supplied = [base,(base+direction)%3,(base+2*direction)%3]
					var totals := [0,0,0]
					for evening in 6:
						w.fleet = 0
						w.begin(c,evening)
						var standard: int = w.par
						var times := []
						for town in 3:
							w.fleet = 6+town
							w.begin(c,evening)
							if owner==0 and size==2 and base==0: assert(w.solve(c,w.state)==reference(c,w.state))
							assert(w.shuttle.route[0]==town and w.shuttle.route.has(3) and w.shuttle.route.has(base))
							var at: Array = w.state
							var reversed := false
							for leg in w.par:
								var step: Array = w.solve(c,at)
								assert(step[0]==w.par-leg and not step[1]&16)
								var back := bool(step[1]&32)
								if back: reversed = true
								var after: Array = w.choices(c,at)[step[1]]
								assert(after[4]==w.shuttle.other(at[4],back))
								for i in 3: assert(after[i+1]-at[i+1] in [0,1])
								at = after
							assert(w.home(at))
							if reversed: routed += 1
							totals[town] += w.par
							times.append(w.par)
							savings.append(standard-w.par)
						if times.min()!=times.max(): changed += 1
						total += 1
					sums.append_array(totals)
	print("Brigade evenings ",savings.size()," savings ",savings.min()," to ",savings.max()," faster ",savings.size()-savings.count(0)," reverse ",routed," choice matters ",changed," of ",total," six nights ",sums.min()," to ",sums.max())
	assert(savings.min()>=0 and changed and routed)

func run():
	if not render:
		census_crews()
		if "--audit" in OS.get_cmdline_user_args():
			quit()
			return
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	setup_year(s)
	var c = s.council
	c.midnight.visits = [1,0,2,2,1,0,0,2,1]
	var d = c.ditch
	assert(d.buy(s,1))
	d.best = d.depths.duplicate()
	game.build_shop(4)
	game.refresh()
	var w = c.coach
	ui.open("last_coach")
	case_key(KEY_B)
	case_key(KEY_1)
	assert(ui.page=="brigade_coach" and not w.fleet)
	await shot("brigade-locked")
	case_key(KEY_ESCAPE)
	for i in 3:
		c.water.prepare(c,3+i)
		while c.water.job>=0:
			c.water.pending = c.water.search(c.water.tanks,c.water.goal)[c.water.goal][1]
			dispatch(s,c.water.line(c,c.water.pending))
	ui.open("last_coach")
	case_key(KEY_B)
	await shot("brigade-timetable")
	var drove := false
	for town in 3:
		if town: case_key(KEY_B)
		case_key(KEY_1+town)
		assert(w.fleet==town+6 and ui.page=="last_coach")
		assert(reload_game(s).council.coach.fleet==w.fleet)
		for evening in 6:
			case_key(KEY_1+evening)
			assert(w.solve(c,w.state)==reference(c,w.state))
			case_key(KEY_B)
			assert(w.shuttle.reverse and w.departures(c).keys().front()&32)
			if town==1 and evening==4: await shot("brigade-switch")
			case_key(KEY_P)
			for j in w.par:
				case_key(KEY_H)
				var choice = root.gui_get_focus_owner()
				assert(choice.name=="CoachHint")
				choice.pressed.emit()
				assert(w.plan.steps.size()==j+1)
				if town==1 and evening==5 and j==0: await shot("brigade-plan")
			assert(w.plan.complete(c))
			if evening==5:
				var saved = reload_game(s).council
				assert(saved.coach.plan.steps==w.plan.steps and saved.coach.plan.complete(saved))
			if town==2 and evening==5:
				await shot("brigade-ready")
				case_key(KEY_C)
				for tick in 9000:
					game._process(.05)
					if not c.dispatcher.banner: break
				assert(w.job==-1 and not c.dispatcher.banner)
			ui.close()
			while w.job>=0:
				var before: Array = w.state
				var action: int = w.plan.steps.front()
				var after: Array = w.choices(c,before)[action]
				var bus: int = w.shuttle.boarding(w.ROUTES[evening],before,bool(action&32))
				if bus and not drove:
					drove = true
					ui.open("last_coach")
					case_key(KEY_D)
					var cab = game.driver
					while cab.junction: game._process(.05)
					assert(cab.shuttle_strip and cab.shuttle_strip.service=="Volunteer brigade")
					for tick in 250:
						if cab.shuttle_strip.last>67: break
						game._process(.05)
					await capture("brigade-ride")
					case_key(KEY_ESCAPE)
					for tick in 3000:
						if not game.moving: break
						game._process(.05)
				else:
					w.pending = action
					dispatch(s,w.line(c,before[0],action%4))
				assert(w.shuttle.leg==[before[4],after[4],w.shuttle.roster(w,bus)])
				for rider in w.aboard: assert(not bus&(1<<rider[0]))
				if w.job>=0:
					assert(w.state==after)
					if evening==5 and w.history.size()==3:
						var restored = reload_game(s).council.coach
						assert(restored.state==after and restored.pack()==w.pack())
			assert(w.scores[w.fleet][evening]==w.par and w.stars[w.fleet][evening])
			ui.open("last_coach")
	await shot("brigade-earned")
	case_key(KEY_B)
	case_key(KEY_0)
	assert(drove and w.fleet==0 and w.pack().size()==13)
	assert(reload_game(s).council.coach.pack()==w.pack())
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Brigade coach tests passed")
	quit()
