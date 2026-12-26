extends "res://tests/excursions.gd"

func survey():
	var better := [0,0]
	var fastest := [0,0]
	var triples := [0,0]
	var states := 0
	var full := "--exhaustive" in OS.get_cmdline_user_args()
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var o = c.outings
			var kind := int(c.built[0]!=c.built[1])
			for town in 3:
				o.prepare(c,town)
				var normal: int = o.target
				var best: int = normal
				for line in o.routes(c).slice(1):
					o.prepare(c,town,line)
					best = mini(best,o.target)
				o.prepare(c,town,o.Pass.ID)
				if o.target<normal: better[kind] += 1
				if o.target<best: fastest[kind] += 1
				if full:
					var seen := {}
					assert(exhaustive(c,o,o.at,seen)==o.target)
					states += seen.size()
				var n := 0
				while o.host>=0:
					var line: int = o.suggest(c)
					var seats: Array = o.riders(c,o.at,line)
					assert(seats)
					for row in seats: assert(c.MASK[line]&(1<<int(o.stops[6*row+o.at[row]])))
					o.arrive(c,line,[])
					n += 1
					if o.pass_pair:
						for i in 2: assert(o.roster[o.pass_pair[i]][0]==c.built[i])
					if seats.size()==3:
						assert(o.pass_pair)
						triples[kind] += 1
				assert(n==o.target)
				o.sponsor = -1
	print("Guild / co-op faster than ordinary ",better," best outright ",fastest," triples ",triples," positions ",states)
	assert(fastest.min()>0)

func shot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func check_seats():
	for first in 3:
		for second in 3:
			if first==second: continue
			var view = preload("res://spring_windows.gd").new()
			view.pair = [first,second]
			view.partners = [first,second]
			view.build([[0,0],[1,0],[2,0]])
			assert(view.pair==[first,second] and view.voices==[mini(first,second),maxi(first,second)])
			for i in 2:
				var seat: int = view.voices[i]
				for part in view.carvings[i]:
					assert(absf(part[2].origin.x-(-.57+.38*seat))<.07)
			for seat in view.pair:
				view.speaker = view.voices.find(seat)
				view.start_angles.assign(view.angles)
				view.start_heights.assign(view.heights)
				view.conversation_time = 0.
				for tick in 32: view.wave(1./24.)
				assert(view.angles[0].x>0. and view.angles[1].x<0. and not view.lifting.has(true))
			view.free()

func run():
	check_seats()
	if not render and "--quick" not in OS.get_cmdline_user_args(): survey()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	var guild := "--guild" in OS.get_cmdline_user_args()
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,1,0,2,2,0,1,1,0] if guild else [1,2,0,2,1,0,1,1,0]
	var line := 3 if guild else 5
	var speaking := [0,2] if guild else [0,1]
	var prefix := "guild-pass-" if guild else "works-pass-"
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	var j = ui.chapter.board.joint
	j.begin(ui)
	press("Guild pass" if guild else "Co-op pass")
	assert(j.route==6 and j.offers.size()==9)
	await shot(prefix+"shared")
	for item in j.offers:
		var sample = o.get_script().new()
		sample.prepare(c,item.host,6)
		var result: Dictionary = sample.forecast(c,item.plan,item.held)
		assert(result.left==item.left and result.extra==0)
	j.inspect(ui,0)
	await shot(prefix+"plan")
	ui.close()
	ui.open("excursions")
	case_key(KEY_C)
	await shot(prefix+"coaches")
	var buttons = ui.sheet.find_children("*","Button",true,false)
	buttons[3*o.coach_options(c).find(6)].pressed.emit()
	assert(o.host==0 and o.charter==6 and o.riders(c,o.at,line)==[0,1,2])
	await shot(prefix+"queue")
	assert(o.riders(c,o.at,8-line).size()<3)
	case_key(KEY_1+line)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	var pos: float = cab.metres
	case_key(KEY_P)
	var view = cab.spring_view
	assert(view.pair==speaking and view.partners==c.built.slice(0,2) and view.get_child_count()==4)
	await capture(prefix+"window")
	for i in 3:
		case_key(KEY_1+i)
		if i in speaking: assert(cab.label.text==o.Pass.TALK[1][c.built[1]][speaking.find(i)])
		else: assert(cab.label.text==view.NOTES[o.roster[i][0]][o.roster[i][1]])
		for tick in 10: game._process(.04)
		if i in view.pair:
			assert(view.voices[view.speaker]==i and view.lifting[i])
			assert(view.angles[0].x>0. and view.angles[1].x<0.)
		else:
			assert(view.speaker==-1 and view.angles==[Vector2.ZERO,Vector2.ZERO])
		if i in speaking: await capture(prefix+"seat-"+str(speaking.find(i)))
	case_key(KEY_P)
	assert(not cab.spring_view and cab.metres==pos)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving)
	while o.host>=0:
		var copy = reload_game(s).council.outings
		assert(copy.at==o.at and copy.pack()==o.pack() and copy.charter==6)
		dispatch(s,o.suggest(c))
	var saved = reload_game(s).council.outings
	assert(saved.records[0]==6 and saved.best==o.best)
	ui.open("excursions")
	await shot(prefix+"award")
	c.clocks.jewels = 7
	case_key(KEY_C)
	await shot(prefix+"full")
	DirAccess.remove_absolute(slot)
	if render:
		root.disable_3d = true
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	print("Works pass tests passed")
	quit()
