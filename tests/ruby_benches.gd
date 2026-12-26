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
			ui.close()
			pictured = true
		dispatch(s,line)
		assert(o.roster.size()==seats.size())
		for seat in o.roster: assert(seat.size()==2)
	var saved = reload_game(s).council.outings
	assert(pictured and saved.gold[0] and saved.records[0]==0)
	DirAccess.remove_absolute(slot)
	game.free()
	print("Ruby bench tests passed")
	quit()
