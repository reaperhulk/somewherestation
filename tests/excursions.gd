extends "res://tests/town_plans.gd"

# Check the fast solver even after inefficient trips. The reference
# search deliberately tries every useful line without pruning.
static func exhaustive(c,o,pos: Array,seen: Dictionary) -> int:
	if pos==o.END: return 0
	if not seen.has(pos):
		var n := 19
		for line in 6:
			var seats: Array = o.riders(c,pos,line)
			if seats: n = mini(n,1+exhaustive(c,o,o.step(pos,seats),seen))
		assert(o.distance(c,pos)==n)
		seen[pos] = n
	return seen[pos]

func audit():
	var full := "--exhaustive" in OS.get_cmdline_user_args()
	var reachable := 0
	var totals := []
	var splits := 0
	var expanded := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var optimum := []
			for sponsor in 3:
				c.outings = preload("res://excursions.gd").new()
				for offset in 3:
					var host := (sponsor+offset)%3
					var o = c.outings
					o.prepare(c,host)
					expanded += o.costs.size()
					if full:
						var seen := {}
						assert(exhaustive(c,o,o.at,seen)==o.target)
						reachable += seen.size()
					optimum.append(o.target)
					var runs := 0
					while o.host>=0 and runs<18:
						var line: int = o.suggest(c)
						assert(line>=0)
						var expected: String = o.names(o.at,o.riders(c,o.at,line))
						o.arrive(c,line,[])
						var boarded := []
						for seat in o.roster:
							boarded.append(c.tour.GUESTS[seat[0]][seat[1]])
						assert(" + ".join(boarded)==expected)
						runs += 1
					assert(o.host==-1 and o.at==o.END and runs==o.target)
					totals.append(runs)
				assert(c.outings.sponsor==sponsor and c.outings.gold==[true,true,true])
			if optimum.max()!=optimum.min(): splits += 1
	print("Outings ",totals.size()," optimal departures ",totals.min()," to ",totals.max()," railways with varying totals ",splits)
	print("Initial route search expanded ",expanded," states")
	if full: print("Checked ",reachable," reachable positions")
	assert(expanded<60000 and totals.size()==1728 and splits>0)

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	if not render: audit()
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
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	ui.open("council")
	await capture("spring-council")
	press("Spring excursions")
	await capture("spring-choose")
	press("Riverside dance")
	assert(o.host==2 and o.sponsor<0)
	case_key(KEY_H)
	assert(o.hint in range(6))
	await capture("spring-board")
	var line: int = o.hint
	var colors: Array = o.colors(c,line)
	assert(colors.size()==2)
	press("See passengers")
	assert(game.party.visible and game.party.badges==colors and s.manifest==[-1,-1])
	ui.hide()
	await capture("spring-ribbons")
	ui.show()
	game.reset_view()
	ui.chapter.trains[0].pressed.emit()
	case_key(KEY_1+line)
	assert(game.driver and game.party.badges==colors)
	for tick in 500:
		if not game.driver.junction: break
		game._process(.03)
	var cab = game.driver
	game._process(.08)
	var speed: float = cab.speed
	var pos: float = cab.metres
	case_key(KEY_F,true)
	var previous_shot: int = game.coach_shot
	case_key(KEY_P)
	assert(cab.spring_view and cab.spring_view.seats.size()==2)
	case_key(KEY_LEFT)
	assert(cab.spring_view.chosen==1)
	for tick in 30: game._process(.03)
	case_key(KEY_P)
	assert(cab.speed==speed and cab.metres==pos and game.coach_shot==previous_shot)
	case_key(KEY_F)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving and o.history==[line])
	ui.chapter.trains[0].pressed.emit()
	assert(ui.page=="excursions")
	await capture("spring-progress")
	ui.close()
	for town in [2,0,1]:
		if o.host<0: o.begin(c,town)
		assert(o.host==town)
		while o.host>=0:
			var loaded = reload_game(s).council.outings
			assert(loaded.pack()==o.pack() and loaded.at==o.at)
			var n: int = o.history.size()
			dispatch(s,o.suggest(c))
			assert(o.host<0 or o.history.size()==n+1)
		assert(o.best[town].size()==o.target and o.sponsor==2)
		var receipt := {}
		s.pair_quote(town,town,receipt)
		assert(receipt["Excursion coach"]==(6 if town==2 else 4))
		dispatch(s,town)
		assert(reload_game(s).register.entries[0].charges["Excursion coach"]==receipt["Excursion coach"])
	game.refresh()
	ui.open("excursions")
	await capture("spring-album")
	assert(o.count()==3 and reload_game(s).council.outings.gold==[true,true,true])
	var practice = o.get_script().new()
	practice.begin(c,1)
	for i in 18:
		if practice.host<0: break
		for candidate in 3:
			if practice.riders(c,practice.at,candidate):
				practice.arrive(c,candidate,[])
				break
	assert(practice.host<0 and practice.sponsor==1)
	var previous: int = practice.best[1].size()
	practice.begin(c,1)
	while practice.host>=0: practice.arrive(c,practice.suggest(c),[])
	assert(practice.gold[1] and practice.fee(1)==6 and practice.best[1].size()<=previous)
	var other = o.get_script().new()
	other.restore(c,[2,o.best,0,[5,-1]])
	assert(other.host<0 and other.count()==3)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Excursion tests passed")
	quit()
