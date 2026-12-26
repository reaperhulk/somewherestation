extends "res://tests/shared_trains.gd"

const Post := preload("res://winter_post.gd")

func shot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func survey_post():
	var count := 0
	var holds := 0
	var missed := 0
	var detours := 0
	var c := preload("res://valley_council.gd").new()
	c.home = 0
	c.tour.cursor = [9,9]
	c.plans.links = 7
	c.plans.double_stage = 1
	c.clocks.jewels = 7
	for sites in [[1,1,0,1,1,0,2,1,0],[1,2,0,2,1,0,1,2,0],[2,2,0,2,2,0,2,2,0]]:
		c.built = sites
		for stage in 3:
			c.plans.partner = stage-1
			var w = c.winter
			w.supplied = [0,1,2].slice(0,stage)
			w.prepare(c)
			w.job = stage
			w.tracks = w.initial(c,stage)
			var o = c.outings
			for charter in o.coach_options(c):
				o.prepare(c,stage,charter)
				if stage==1: o.arrive(c,o.suggest(c),[])
				var offers := Post.compare(c,7,{})
				if not offers[1]: missed += 1
				elif offers[1].extra: detours += 1
				assert(offers[0].extra==0)
				for option in offers:
					if not option: continue
					count += 1
					if option.held: holds += 1
					w.plan = option.freight
					w.held = option.held
					assert(w.preview()==w.goal and w.switches(c).size()==option.free)
					assert(w.plan.size()==w.distances[w.tracks])
					var path: Array = o.plan.trace(c,option.rides)
					assert(path.back()==o.END)
					var pos: Dictionary = o.forecast(c,w.plan,w.held)
					assert(pos.pos==path[option.shared])
					o.plan.steps = option.rides
					assert(o.cards.preview(c,path)&option.mask==option.mask)
					o.plan.clear()
					w.plan = []
					w.held = 0
	print("Winter post schedules ",count," holds ",holds," detours ",detours," split requests ",missed)
	assert(holds and detours and missed)

func run():
	if not render: survey_post()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,0))
	c.plans.partner = 0
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	var o = c.outings
	assert(w.begin(c,0))
	o.begin(c,1)
	var day: int = s.day
	var original := [o.suggest(c)]
	o.plan.steps = original.duplicate()
	ui.open("winter")
	await shot("joint-start")
	case_key(KEY_T)
	assert(ui.page=="winter_post")
	case_key(KEY_4)
	var joint = ui.sheet.get_node("WinterPost")
	assert(joint.offers[0].days==11 and joint.offers[0].extra==0 and joint.offers[0].mask==2)
	assert(joint.offers[1].days==10 and joint.offers[1].extra==1 and joint.offers[1].mask==7)
	await shot("joint-post")
	case_key(KEY_ESCAPE)
	assert(not w.plan and o.plan.steps==original and not o.cards.wanted)
	case_key(KEY_T)
	case_key(KEY_2)
	case_key(KEY_G)
	assert(o.cards.wanted==2 and w.held==12 and o.plan.steps.size()==9)
	case_key(KEY_X)
	case_key(KEY_T)
	case_key(KEY_1)
	case_key(KEY_3)
	case_key(KEY_M)
	assert(ui.page=="winter" and w.preview()==w.goal and o.cards.wanted==7)
	assert(o.plan.steps.size()==10 and w.switches(c).size()==2)
	var board = ui.sheet.get_node("WinterBoard")
	var planned: Array = w.plan.duplicate()
	case_key(KEY_X)
	for line in planned:
		case_key(KEY_H)
		assert("With cards" in board.schedule.text)
		assert(board.hint.text=="Try "+str(line+1))
		case_key(KEY_1+line)
	assert(board.prediction.with_cards==7)
	await shot("joint-ready")
	var copy = reload_game(s).council
	assert(copy.winter.pack()==w.pack() and copy.outings.plan.steps==o.plan.steps and copy.outings.cards.wanted==7)
	case_key(KEY_J)
	advance()
	assert(w.job<0 and s.day==day+3 and o.history.size()==3 and o.plan.steps.size()==7)
	assert(reload_game(s).council.outings.plan.steps==o.plan.steps)
	ui.open("spring_plan")
	await shot("joint-remaining")
	case_key(KEY_C)
	advance()
	assert(o.host<0 and o.best[1].size()==10 and o.cards.mailed[1]==7 and s.day==day+10)
	assert(reload_game(s).council.outings.cards.mailed[1]==7)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Winter post tests passed")
	quit()
