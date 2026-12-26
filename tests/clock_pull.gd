extends "res://tests/engine_route.gd"

func survey():
	var checked := 0
	var saved := 0
	var changed := 0
	for sites in [[1,1,0,1,1,0,2,1,0],[2,1,0,1,1,0,2,2,0]]:
		var c := preload("res://valley_council.gd").new()
		c.home = 0
		c.built = sites
		c.tour.cursor = [9,9]
		var w = c.winter
		for stage in [[],[0],[0,1]]:
			w.supplied = stage.duplicate()
			w.prepare(c)
			for partner in 3:
				c.plans.partner = partner
				for flags in 3:
					var totals := []
					for offset in 3:
						c.plans.host = (partner+offset)%3 if offset else -1
						w.job = stage.size()
						w.tracks = w.initial(c,w.job)
						w.credit = flags==1
						w.engine_used = flags==2
						var g := Guide.new()
						g.find(c)
						assert(g.trains==minimum(c))
						totals.append(g.trains)
						var paid := 0
						for move in g.route:
							assert(w.job==stage.size())
							if move>=Guide.PULL:
								var wagon: int = move-Guide.PULL
								var i: int = w.goal[wagon]
								assert(w.pull(c,i,wagon-w.offsets[i]))
							elif move>=Guide.SHUNT:
								w.plan = [move-Guide.SHUNT]
								assert(w.shunt(c))
							else:
								w.plan = [move]
								w.arrive(c,move,[])
								paid += 1
						assert(w.job<0 and not w.clock_used and paid==g.trains)
						w.supplied = stage.duplicate()
						w.prepare(c)
						checked += 1
					assert(totals[0]==totals.max())
					if totals[1]!=totals[2]: changed += 1
					if totals.min()<totals[0]: saved += 1
	print("Clock routes ",checked," saved ",saved," host matters ",changed)
	assert(saved>0 and changed>0)

func run():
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
	c.plans.partner = 0
	c.sites = [1,1,0,1,1,0,2,1,0]
	c.focus = 1
	var expected: Array = c.plans.forecast(c,2)
	assert(c.tour.queues[0].is_empty() and c.plans.host<0)
	for line in [0,2,0,2]: dispatch(s,line)
	assert(c.plans.host==2)
	c.built = c.sites.duplicate()
	c.tour.prepare(c)
	assert(c.tour.remaining([0,0])==expected[0])
	c.tour.select_schedule(true)
	assert(c.tour.remaining([0,0])==expected[1])
	c.tour.select_schedule(false)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	assert(w.begin(c,0))
	w.engine_used = true
	var town := 2
	var index: int = w.offsets[town]+1
	w.tariff(c.plans.partner)
	for at in w.starts:
		var moved: Array = w.front(at,town,1)
		if moved and w.prices[moved]/w.TRAIN<w.prices[at]/w.TRAIN and w.distances[moved]<w.distances[at]:
			w.tracks = at.duplicate()
			break
	var before: Array = w.tracks.duplicate()
	var after: Array = w.pull_preview(c,town,1)
	assert(after and c.built.count(town)==1 and not w.credit)
	var day: int = s.day
	ui.open("winter")
	await capture("clock-winter")
	case_key(KEY_W)
	assert(ui.page=="switch_engine")
	case_key(KEY_1+index)
	await capture("clock-pull")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	case_key(KEY_ENTER)
	assert(w.tracks==after and w.clock_used and w.engine_used and s.day==day)
	assert(reload_game(s).council.winter.pack()==w.pack())
	w.credit = true
	assert(not w.pull(c,town,1))
	var legacy = w.get_script().new()
	legacy.restore(c,w.pack().slice(0,8))
	assert(legacy.clock_ready(c) and legacy.engine_used)
	c.plans.host = 1
	w.tracks = before
	w.engine_used = false
	w.clock_used = false
	for at in w.starts:
		if w.front(at,1,1):
			w.tracks = at.duplicate()
			break
	assert(w.pull(c,1,1) and not w.clock_used and w.credit)
	assert(w.pull(c,1,1) and w.clock_used and w.credit)
	assert(w.pull(c,1,1) and not w.credit)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Clock pull tests passed")
	quit()
