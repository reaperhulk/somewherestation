extends "res://tests/home_guide.gd"

const Year = preload("res://railway_year.gd")

func check(title: String,expected: String):
	ui.open("council")
	var focus = root.gui_get_focus_owner()
	assert(focus and focus.text.begins_with(expected),str(focus.text," expected ",expected))
	await capture(title)
	fits()

func spring_first():
	var trial = opening()
	trial.celebrated = true
	trial.fair.opened = true
	var valley = trial.council
	assert(valley.found(trial,1))
	valley.built = [0,0,1,2,2,1,0,2,1]
	valley.tour.prepare(valley)
	while not valley.finished(): dispatch(trial,valley.tour.recommended())
	for town in [2,1,0]:
		valley.outings.begin(valley,town)
		assert(Year.priority(valley)==1)
		while valley.outings.host>=0: dispatch(trial,valley.outings.suggest(valley))
		assert(Year.priority(valley)==0 and not Year.unlocked(valley)[2])
	for town in [0,2,1]:
		var yard = valley.winter
		assert(yard.begin(valley,town) and Year.priority(valley)==0)
		while yard.job>=0:
			yard.plan.append(yard.suggest(yard.tracks))
			dispatch(trial,yard.plan.front())
	assert(Year.priority(valley)==2 and Year.unlocked(valley)[2])
	assert(trial.save_game(slot,1)==OK)
	var loaded := Service.new()
	assert(loaded.try_restore(slot)==1 and Year.priority(loaded.council)==2)
	assert(Year.progress(loaded.council)==[3,3,0,0,0,0,0,0])
	DirAccess.remove_absolute(slot)

func run():
	if not render: spring_first()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	game.build_shop(4)
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,2,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.refresh()
	await check("year-start","Pair winter")
	for key in [KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8]:
		case_key(key)
		assert(ui.page=="council")
	case_key(KEY_1)
	assert(ui.page=="winter")
	ui.close()
	assert(c.clocks.commission(s,1))
	await check("year-clock","Milestones")
	press("Milestones")
	assert(ui.page=="town_clocks")
	ui.close()
	while c.clocks.active>=0: dispatch(s,c.clocks.departures(c).front())
	for town in [1,2,0]:
		var w = c.winter
		assert(w.begin(c,town))
		while w.job>=0:
			w.plan.append(w.suggest(w.tracks))
			dispatch(s,w.plan.front())
	await check("year-spring","Spring excursions")
	case_key(KEY_2)
	assert(ui.page=="excursions")
	ui.close()
	c.outings.begin(c,1)
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	await check("year-summer","Summer water")
	case_key(KEY_3)
	assert(ui.page=="water_trains")
	ui.close()
	for town in [2,0,1]:
		var w = c.water
		w.prepare(c,town)
		while w.job>=0:
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	await check("year-mail","Autumn mail")
	case_key(KEY_4)
	assert(ui.page=="autumn_mail")
	ui.close()
	for town in [0,2,1]:
		c.mail.prepare(c,town)
		while c.mail.job>=0:
			c.mail.pending = c.mail.search(c.mail.state)[1]
			dispatch(s,c.mail.pending)
	await check("year-return","Spring excursions")
	case_key(KEY_5)
	assert(ui.page=="council")
	ui.close()
	for town in [2,0]:
		c.outings.begin(c,town)
		while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	await check("year-night","Midnight wire")
	case_key(KEY_5)
	assert(ui.page=="midnight_wire")
	ui.close()
	for town in [0,1,2,2,1,0,1,2,0]:
		assert(c.midnight.settle(c,town,c.midnight.next(town),true)!="")
	c.tour.restart(true)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.refresh()
	await check("year-garden","The acequia")
	case_key(KEY_6)
	assert(ui.page=="acequia")
	ui.close()
	assert(c.ditch.buy(s,1))
	c.ditch.begin_job(0)
	assert(Year.priority(c)==5)
	await check("year-active","The acequia")
	ui.close()
	for i in 9:
		var d = c.ditch
		if i: d.begin_job(i)
		while d.job>=0:
			d.pending = d.search(d.tanks,d.goal)[d.goal][1]
			dispatch(s,d.line(c,d.pending))
		assert(d.best[i]==d.depths[i])
	game.refresh()
	assert(Year.priority(c)==6)
	await check("year-full","Last coach")
	case_key(KEY_8)
	assert(ui.page=="council")
	case_key(KEY_7)
	assert(ui.page=="last_coach")
	case_key(KEY_1)
	assert(c.coach.job==0)
	await check("year-evening","Last coach")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Railway year tests passed")
	quit()
