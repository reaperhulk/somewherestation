extends "res://tests/excursions.gd"

func best(c) -> int:
	var clocks = c.clocks
	var last: int = clocks.last_train(c,clocks.active)
	var spare: Array = clocks.step(c,clocks.left,last)
	if spare.max()==0: return last
	var d: int = clocks.distance_to_noon(c,spare)
	for line in clocks.options(c):
		if clocks.distance_to_noon(c,clocks.step(c,spare,line))==d-1: return line
	return -1

func survey():
	var full := "--exhaustive" in OS.get_cmdline_user_args()
	var improved := 0
	var fastest := 0
	var states := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var o = c.outings
			for town in 3:
				o.prepare(c,town)
				var normal: int = o.target
				var previous := normal
				for line in o.routes(c):
					o.prepare(c,town,line)
					previous = mini(previous,o.target)
				var record := previous
				for ruby in 3:
					o.prepare(c,town,ruby)
					if full:
						var seen := {}
						assert(exhaustive(c,o,o.at,seen)==o.target)
						states += seen.size()
					if o.target<normal: improved += 1
					record = mini(record,o.target)
				if record<previous: fastest += 1
	print("Ruby benches improve ",improved," of 1728 ordinary runs and beat every earlier coach in ",fastest," of 576 openings")
	if full: print("Checked ",states," positions")
	assert(improved==1242 and fastest==168)

func pairings(c):
	var o = c.outings.get_script().new()
	for town in 3:
		for other in 3:
			if town==other: continue
			var line: int = c.MASK.find((1<<town)|(1<<other))
			for odd in 3:
				o.prepare(c,town,town)
				var expected := []
				for i in 3:
					o.stops[6*i] = other if i==odd else town
					if i!=odd: expected.append(i)
				o.arrive(c,line,[])
				assert(o.bench_seats==expected and o.bench_town==town)
				o.clear_coach()
				assert(o.bench_town==-1 and not o.bench_seats and not o.roster)
		o.prepare(c,town,town)
		o.at = [5,6,5]
		o.stops[5] = town
		o.stops[17] = town
		o.arrive(c,town,[])
		assert(o.host==-1 and o.charter==-1 and o.bench_town==town and o.bench_seats==[0,1])

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	if not render: survey()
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
	c.built = [1,2,0,1,2,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	pairings(c)
	o.begin(c,0,0)
	assert(o.host<0)
	s.funds = 800
	for town in 3:
		assert(c.clocks.commission(s,town))
		while c.clocks.active>=0: dispatch(s,best(c))
	assert(reload_game(s).council.clocks.jewels==7)
	var j = ui.chapter.board.joint
	j.begin(ui)
	press("Ruby    /    Red Bluff")
	await capture("ruby-pair")
	assert(j.route==0 and j.offers.size()==9)
	for item in j.offers:
		var sample = o.get_script().new()
		sample.prepare(c,item.host,0)
		var result: Dictionary = sample.forecast(c,item.plan,item.held)
		assert(result.left==item.left and result.extra==0)
	ui.close()
	ui.open("excursions")
	press("C    Compare")
	assert(ui.page=="spring_coaches")
	await capture("ruby-coaches")
	var buttons = ui.sheet.find_children("*","Button",true,false)
	buttons[3*o.coach_options(c).find(0)].pressed.emit()
	assert(o.host==0 and o.charter==0 and o.target==8)
	var pictured := false
	while o.host>=0:
		var copy = reload_game(s).council.outings
		assert(copy.at==o.at and copy.pack()==o.pack())
		var line: int = o.suggest(c)
		var seats: Array = o.riders(c,o.at,line)
		if seats.size()==3 and not pictured:
			ui.open("excursions")
			case_key(KEY_H)
			await capture("ruby-three")
			case_key(KEY_1+line)
			var cab = game.driver
			for i in 500:
				if not cab.junction: break
				game._process(.03)
			var pos: float = cab.metres
			case_key(KEY_P)
			var view = cab.spring_view
			print("Bench ",view.pair," town ",view.bench_town," batches ",view.get_child_count()," roster ",o.roster)
			assert(view.pair==[0,1] and view.bench_town==0 and view.get_child_count()==4)
			await capture("ruby-windows")
			for i in 3:
				case_key(KEY_1+i)
				assert(view.chosen==i)
				if i==2: assert(cab.label.text==view.NOTES[o.roster[i][0]][o.roster[i][1]])
				else: assert(cab.label.text==view.BENCH[0][o.roster[0][0]][i])
				for tick in 10: game._process(.04)
				if i in view.pair:
					assert(view.voices[view.speaker]==i and view.lifting[i])
					assert(view.angles[0].x>0. and view.angles[1].x<0.)
				else:
					assert(view.speaker==-1 and view.angles==[Vector2.ZERO,Vector2.ZERO])
				if i!=2: await capture("ruby-seat-"+str(i))
			case_key(KEY_P)
			assert(not cab.spring_view and cab.metres==pos)
			for tick in 1800:
				game._process(.06)
				if not game.driver and not game.moving: break
			assert(not game.driver and not game.moving)
			pictured = true
		else: dispatch(s,line)
		assert(o.roster.size()==seats.size())
		for seat in o.roster: assert(seat.size()==2)
	var saved = reload_game(s).council.outings
	assert(pictured and saved.gold[0] and saved.records[0]==0)
	DirAccess.remove_absolute(slot)
	if render:
		root.disable_3d = true
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	print("Ruby bench tests passed")
	quit()
