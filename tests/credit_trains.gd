extends "res://tests/yard_run.gd"

func audit():
	var tables := {}
	var fewer := 0
	var different := 0
	var improved := 0
	var total := 0
	var peak := 0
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
			j.compare(c,o.Special.ID)
			var old: Array = j.offers
			j.use_credits = true
			j.compare(c,o.Special.ID)
			for i in 9:
				var before: Dictionary = old[i]
				var pick: Dictionary = j.offers[i]
				var saving: int = before.total-pick.total
				assert(saving>=j.count_full(before.spend))
				assert(j.alternatives[i].total>=pick.total)
				if saving>j.count_full(before.spend):
					improved += 1
				peak = maxi(peak,saving)
				fewer += int(saving>0)
				different += int(before.plan!=pick.plan or before.held!=pick.held)
				total += 1
				for item in [pick,j.alternatives[i]]:
					o.prepare(c,item.host,o.Special.ID)
					var w = j.forecast.winter
					w.tracks = w.initial(c,item.town)
					w.plan = item.plan
					w.held = item.held
					var free := 0
					for index in w.switches(c,true): free |= 1<<index
					assert(free==item.spend and item.total==item.plan.size()-j.count_full(free)+item.left)
					assert(o.forecast(c,item.plan,item.held).left==item.left and item.left+item.shared==o.target)
					o.host = -1
	print("Credit schedules ",total," fewer ",fewer," rerouted ",different," improved ",improved," peak ",peak)
	assert(total==1728 and improved>0)

func shot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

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
	c.built = [2,1,0,2,1,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var j = ui.chapter.board.joint
	var o = c.outings
	var w = c.winter
	var crew = c.dispatcher
	j.begin(ui)
	case_key(KEY_T)
	case_key(KEY_2)
	case_key(KEY_V)
	# A musician pays after arrival. The train earning a credit must run.
	var yard = j.forecast.winter
	var outing = j.forecast.outings
	outing.at = outing.END.duplicate()
	yard.verse = 3
	yard.fiddle_line = 0
	j.use_credits = true
	var tune: Dictionary = j.timetable(yard,outing,yard.initial(c,0),outing.END,{},0,1)
	yard.tracks = yard.initial(c,0)
	yard.plan = tune.plan
	var mask := 0
	for i in yard.switches(c,true): mask |= 1<<i
	assert(mask==tune.spend and 0 in tune.plan and not (mask&(1<<tune.plan.find(0))))
	yard.verse = 0
	yard.fiddle_line = -1
	yard.plan = []
	j.use_credits = false
	var initial: Dictionary = j.offers[j.chosen]
	assert(initial.total==9 and not initial.spend)
	await shot("credit-before")
	case_key(KEY_K)
	assert(j.use_credits and j.revealed)
	var pick: Dictionary = j.offers[j.chosen]
	assert(pick.total==7 and pick.held==8 and pick.spend==10 and pick.full==5)
	await shot("credit-after")
	case_key(KEY_K)
	assert(not j.use_credits and j.offers[j.chosen]==initial)
	case_key(KEY_K)
	press("Use this timetable")
	assert(w.plan==[2,0,5,0,4] and w.held==8 and not w.credit)
	assert(w.switches(c,true)==[1,3] and w.switches(c)==[])
	var board = ui.sheet.get_node("WinterBoard")
	assert(board.credit_run.visible and not board.yard_run.visible)
	var pos: Array = board.prediction.pos
	await shot("credit-dispatch")
	var day: int = s.day
	case_key(KEY_K)
	assert(crew.banner and crew.total==3 and crew.credit_slots)
	crew.banner.pressed.emit()
	advance()
	assert(w.credit and s.day==day+1 and w.plan==[0,5,0,4] and not crew.credit_slots)
	var copy = reload_game(s).council
	assert(copy.winter.pack()==w.pack() and copy.outings.pack()==o.pack())
	assert(not copy.dispatcher.credit_slots and copy.winter.switches(copy,true)==[0,2])
	ui.open("winter")
	await shot("credit-resume")
	case_key(KEY_K)
	assert(crew.banner and crew.total==2 and crew.departures==1 and not w.credit)
	advance()
	assert(w.job<0 and w.supplied==[0] and s.day==day+3)
	assert(o.at==pos and o.distance(c,pos)==4 and not crew.banner and not crew.credit_slots)
	while o.host>=0: dispatch(s,o.suggest(c))
	assert(s.day==day+7 and o.gold[1] and reload_game(s).council.outings.gold[1])
	DirAccess.remove_absolute(slot)
	game.free()
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	await process_frame
	print("Credit trains tests passed")
	quit()
