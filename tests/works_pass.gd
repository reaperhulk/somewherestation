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

func stamp_survey():
	var wins := [[0,0,0],[0,0,0]]
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var m = c.mail
			var kind := int(c.built[0]!=c.built[1])
			var link: int = m.seal_line(c,2)
			assert(link in range(3,6))
			var alternative: int = m.seal_line(c,2,1<<(link-3))
			assert(alternative==(c.built[1] if kind else home))
			c.winter.supplied = [0,1,2]
			c.water.served = [home,(home+1)%3,(home+2)%3]
			c.outings.sponsor = c.built[0]
			for town in 3:
				var cost := []
				for seal in 3:
					m.seals[town] = seal
					m.prepare(c,town)
					assert(m.target>0 and (not seal or m.target<=cost[0]))
					cost.append(m.target)
				wins[kind][1+signi(cost[1]-cost[2])] += 1
	print("Pass stamps local / tied / through ",wins)
	for row in wins: assert(row[0]>0 and row[2]>0)

func check_forecasts():
	var count := 0
	var switches := 0
	for home in 3:
		for guild in [false,true]:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			var a := (home+1)%3
			var b := (home+2)%3
			c.built = [a,a if guild else b,home,b,b,home,a,b,home]
			c.outings.sponsor = b
			c.outings.signers = [1,4,16]
			c.outings.cards.mailed = [0,1,4]
			c.shift.school.crews = 1<<a
			c.tour.post = 2
			for host in 3:
				var board = preload("res://pass_forecast.gd").new()
				board.prepare(c,host)
				var wins := []
				for last in 3:
					board.winter = last
					c.winter.supplied = [(last+2)%3,(last+1)%3,last]
					for office in 3:
						board.office = office
						board.compare()
						var first: int = board.offices[office]
						for water in 3:
							c.water.served = [water,(water+1)%3,(water+2)%3]
							var row: Array = board.prices[water]
							wins.append(signi(row[1]-row[2]))
							for seal in 3:
								c.mail.seals[host] = seal
								c.mail.delivered = [first] if host!=first else []
								c.mail.prepare(c,host)
								assert(c.mail.target==row[seal])
								count += 1
				if wins.min()<0 and wins.max()>0: switches += 1
				board.free()
				c.mail.job = -1
				c.mail.delivered = []
				c.winter.supplied = []
				c.water.served = []
			c.winter.supplied = [home]
			c.winter.job = a
			c.mail.job = b
			c.water.job = home
			var fixed = preload("res://pass_forecast.gd").new()
			fixed.prepare(c,a)
			assert(fixed.winters==[b] and fixed.offices==[b] and fixed.meters==[home])
			fixed.free()
	assert(count==1458)
	print("Stamp forecasts ",count," reversals ",switches)

func run():
	if not render and "--quick" not in OS.get_cmdline_user_args(): check_forecasts()
	if not render and "--quick" not in OS.get_cmdline_user_args(): stamp_survey()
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
	assert(view.seal_button and o.pass_host==0)
	var cab_top: float = cab.offset_top
	case_key(KEY_B)
	var board = view.forecast
	assert(view.chosen==(speaking[1] if guild else speaking[0]))
	for tick in 10: game._process(.04)
	assert(board.visible and board.winters.size()==3 and board.offices.size()==3 and board.meters.size()==3)
	case_key(KEY_W)
	var costs: Array = board.prices[0].duplicate()
	print("Projected trains at the Red Bluff meter ",costs)
	await capture(prefix+"compare")
	if render: assert(root.get_visible_rect().encloses(cab.get_global_rect()))
	case_key(KEY_O)
	assert(board.office==1 and board.winter==1)
	await capture(prefix+"office")
	case_key(KEY_O)
	case_key(KEY_O)
	assert(board.prices[0]==costs and board.cache.size()==4)
	case_key(KEY_ESCAPE)
	assert(not board.visible and cab.offset_top==cab_top and cab.spring_view==view)
	assert(c.mail.job<0 and c.mail.seals==[0,0,0] and not c.water.served and not c.winter.supplied)
	view.compare_button.pressed.emit()
	case_key(KEY_1+speaking[0])
	case_key(KEY_F)
	assert(not board.visible and cab.offset_top==cab_top)
	assert(c.mail.seals==[1,0,0] and reload_game(s).council.mail.seals==[1,0,0])
	case_key(KEY_F)
	assert(view.chosen==speaking[1])
	view.seal_button.pressed.emit()
	assert(c.mail.seals==[2,0,0])
	await capture(prefix+"stamp")
	if render: assert(root.get_visible_rect().encloses(cab.get_global_rect()))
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
	assert(reload_game(s).council.mail.seals==[2,0,0])
	ui.open("excursions")
	await shot(prefix+"award")
	c.clocks.jewels = 7
	case_key(KEY_C)
	await shot(prefix+"full")
	ui.close()
	c.winter.supplied = [2,0,1]
	for town in 3:
		var w = c.water
		w.prepare(c,town)
		while w.job>=0:
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	var m = c.mail
	assert(m.unlocked(c))
	ui.open("autumn_mail")
	await shot(prefix+"bags")
	if render:
		var stamps: Array = m.seals
		var cards: Array = o.cards.mailed
		m.seals = [2,1,2]
		o.cards.mailed = [7,7,7]
		ui.open("autumn_mail")
		await shot(prefix+"three")
		m.seals = stamps
		o.cards.mailed = cards
	ui.close()
	m.prepare(c,0)
	assert(m.target==costs[2])
	assert(m.stamp_line==(3 if guild else 5) and not m.open_for_stamp(0))
	ui.open("autumn_mail")
	await shot(prefix+"letter")
	ui.close()
	for tick in m.target:
		m.pending = m.search(m.state)[1]
		dispatch(s,m.pending)
		var copy = reload_game(s).council.mail
		assert(copy.pack()==m.pack() and copy.seals==[2,0,0])
		if not tick: assert(copy.state&(4<<m.stamp_line))
	assert(m.gold[0] and not m.open_for_stamp(0))
	DirAccess.remove_absolute(slot)
	if render:
		for frame in 5: await RenderingServer.frame_post_draw
	game.free()
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	print("Works pass tests passed")
	quit()
