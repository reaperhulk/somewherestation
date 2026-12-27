extends "res://tests/joint_service.gd"

func audit():
	var tables := {}
	var faster := 0
	var slower := 0
	var fuller := 0
	var shared := 0
	var total := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var key := [c.built.count(0),c.built.count(1)]
			if not tables.has(key):
				c.winter.prepare(c)
				tables[key] = c.winter
			var j = preload("res://joint_service.gd").new()
			j.forecast = c.get_script().new()
			j.forecast.built = c.built.duplicate()
			j.forecast.home = home
			j.forecast.winter = tables[key]
			var o = c.outings
			j.compare(c,-1)
			var ordinary: Array = j.offers
			j.compare(c,o.Special.ID)
			assert(j.offers.size()==9 and j.alternatives.size()==9)
			for i in 9:
				var quick: Dictionary = j.offers[i]
				var full: Dictionary = j.alternatives[i]
				total += 1
				faster += int(quick.total<ordinary[i].total)
				slower += int(quick.total>ordinary[i].total)
				shared += int(quick.full!=0)
				assert(quick.total<=full.total and j.count_full(quick.full)<=j.count_full(full.full))
				if quick.full!=full.full:
					fuller += 1
					assert(full.total>quick.total)
				for pick in [quick,full]:
					o.prepare(c,pick.host,o.Special.ID)
					var w = j.forecast.winter
					var tracks: Array = w.initial(c,pick.town)
					var pos: Array = o.at
					for n in pick.plan.size():
						var line: int = pick.plan[n]
						tracks = w.step(tracks,line)
						var seats: Array = [] if pick.held&(1<<n) else o.riders(c,pos,line)
						assert(bool(pick.full&(1<<n))==(seats.size()==3))
						if seats: pos = o.step(pos,seats)
					assert(tracks==w.goal and pick.plan.size()==5)
					assert(o.distance(c,pos)==pick.left and pick.shared+pick.left==o.target)
					o.host = -1
	print("Freight pairings ",total," faster ",faster," slower ",slower," with full cars ",shared," fuller options ",fuller)
	assert(total==1728 and faster and fuller)

func snapshot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func check_exceptions(s):
	for scenario in ["held","saved","detour","final"]:
		var copy = reload_game(s)
		var c = copy.council
		var w = c.winter
		var o = c.outings
		var line: int = w.plan.front()
		assert(o.riders(c,o.at,line).size()==3)
		match scenario:
			"held": w.held |= 1
			"saved": w.credit = true
			"detour":
				w.tracks = w.step(w.tracks,line)
				assert(w.distances[w.step(w.tracks,line)]>w.distances[w.tracks])
			"final":
				w.supplied = [0,2]
				w.prepare(c)
				w.tracks = w.step(w.goal,line,true)
				w.plan = [line]
		var notes := []
		w.arrive(c,line,notes)
		assert(w.credit==(scenario=="saved") and "Full coach earned" not in str(notes))

func run():
	if not render and "--quick" not in OS.get_cmdline_user_args(): audit()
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
	assert(c.found(s,0))
	c.built = [1,1,0,2,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var j = ui.chapter.board.joint
	var o = c.outings
	var w = c.winter
	j.begin(ui)
	case_key(KEY_T)
	assert(j.route==o.Special.ID and j.can_toggle())
	await snapshot("winter-specials")
	case_key(KEY_6)
	assert(j.offers[j.chosen].host==2 and j.offers[j.chosen].town==1)
	case_key(KEY_V)
	assert(j.revealed and j.offers[j.chosen].total==9)
	await snapshot("winter-fastest")
	case_key(KEY_F)
	var pick: Dictionary = j.offers[j.chosen]
	assert(pick.total==10 and pick.held==1 and pick.full==20 and pick.spend==8)
	await snapshot("winter-full")
	press("Use this timetable")
	assert(w.plan==pick.plan and w.held==1 and o.charter==o.Special.ID)
	ui.close()
	for i in 3:
		if i==2: check_exceptions(s)
		dispatch(s,w.plan.front())
		assert(w.credit==(i==2))
	assert(o.special_ride==1 and "Full coach earned" in str(s.register.entries[0].notes))
	var restored = reload_game(s).council
	assert(restored.winter.credit and restored.winter.pack()==w.pack() and restored.outings.pack()==o.pack())
	var pos: Array = o.at.duplicate()
	ui.open("winter")
	await snapshot("winter-special-shunt")
	case_key(KEY_S)
	assert(not w.credit and w.plan.size()==1 and o.at==pos)
	ui.close()
	dispatch(s,w.plan.front())
	assert(w.credit and w.supplied==[1] and o.distance(c,o.at)==pick.left)
	assert(reload_game(s).council.winter.credit)
	game.refresh()
	j.begin(ui)
	assert(j.route==o.Special.ID and j.offers.size()==2 and j.ordinary.is_empty())
	await snapshot("winter-carry")
	j.inspect(ui,0,true)
	await snapshot("winter-carry-plan")
	ui.close()
	while o.host>=0: dispatch(s,o.suggest(c))
	assert(o.gold[2])
	# Check a nine-move delivery also fits when the last two towns are busy.
	w.supplied = [1,2]
	j.begin(ui)
	case_key(KEY_T)
	j.inspect(ui,0,true)
	await snapshot("winter-last-special")
	ui.close()
	DirAccess.remove_absolute(slot)
	game.free()
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	await process_frame
	print("Special freight tests passed")
	quit()
