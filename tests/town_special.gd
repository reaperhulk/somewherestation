extends "res://tests/excursions.gd"

func shot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func boarding_rules():
	var c := preload("res://valley_council.gd").new()
	c.home = 1
	var o = c.outings
	for city in 4:
		# One party from each town, with the home party at the end of its row.
		c.home = 1 if city==2 else 2
		c.built = [
			[0,0,2,1,0,2,1,0,2],
			[0,1,2,1,1,2,0,1,2],
			[0,2,1,2,2,1,2,0,1],
			[0,1,2,1,0,2,1,0,2]
		][city]
		o.prepare(c,1,o.Special.ID)
		assert(o.special==city)
		o.stops.fill(0)
		for leg in 2:
			var pos := [leg,4+leg,leg] if city==2 else [leg,leg,4+leg]
			var expected := city==1 or city==3 or (city==0 and leg==0) or (city==2 and leg==1)
			assert((o.riders(c,pos,0).size()==3)==expected)
			assert(o.riders(c,pos,1).is_empty())
		if city==1:
			o.stops[6] = 1
			assert(o.riders(c,[0,0,4],3)==[0,1])
			o.stops[16] = 1
			assert(o.riders(c,[0,0,4],3)==[0,1,2])

func survey():
	boarding_rules()
	var wins := [0,0,0,0]
	var totals := [0,0,0,0]
	var triples := [0,0,0,0]
	var longer := [0,0,0,0]
	var positions := 0
	for home in 3:
		var c := preload("res://valley_council.gd").new()
		c.home = home
		for path in 64:
			c.built = []
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var o = c.outings
			for host in 3:
				o.sponsor = -1
				o.prepare(c,host)
				var ordinary: int = o.target
				o.prepare(c,host,o.Special.ID)
				var city: int = o.special
				totals[city] += 1
				if o.target<ordinary: wins[city] += 1
				if o.target>ordinary: longer[city] += 1
				if path in [0,3,21,63] or "--exhaustive" in OS.get_cmdline_user_args():
					var seen := {}
					assert(exhaustive(c,o,o.at,seen)==o.target)
					positions += seen.size()
				var steps := 0
				while o.host>=0:
					var line: int = o.suggest(c)
					var seats: Array = o.riders(c,o.at,line)
					assert(seats)
					for row in seats: assert(c.MASK[line]&(1<<int(o.stops[6*row+o.at[row]])))
					if seats.size()==3: triples[city] += 1
					o.arrive(c,line,[])
					assert(o.special_ride==(city if seats.size()==3 else -1))
					steps += 1
				assert(steps==o.target)
	print("Spring specials ",wins," faster, ",longer," slower of ",totals," triples ",triples," verified ",positions," positions")
	assert(wins.min()>0 and triples.min()>0)

# Keep a gold ordinary record while a leisurely special earns the panel.
func late_special(s):
	var c = s.council
	var o = c.outings
	o.begin(c,0)
	while o.host>=0: dispatch(s,o.suggest(c))
	assert(o.panels==2 and o.gold[0])
	var price: int = o.fee(0)
	o.begin(c,0,o.Special.ID)
	while o.host>=0:
		var line: int = o.suggest(c)
		for i in 6:
			var seats: Array = o.riders(c,o.at,i)
			if seats and o.distance(c,o.step(o.at,seats))>=o.distance(c,o.at):
				line = i
				break
		dispatch(s,line)
	assert(o.records[0]==-1 and o.gold[0] and o.fee(0)==price+1)
	var saved = reload_game(s).council.outings
	assert(saved.panels==3 and saved.fee(0)==price+1)
	for bad in [-1,8,"3",null]:
		saved.restore_panels(bad)
		assert(saved.panels==2)

func panel_click(index: int,drag := false):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = game.camera.unproject_position(game.Enamel.center(index)+Vector3.BACK*game.Enamel.SIZE.z*.5)
	event.pressed = true
	game._unhandled_input(event)
	if drag:
		var motion := InputEventMouseMotion.new()
		motion.position = event.position+Vector2(8,0)
		game._unhandled_input(motion)
	event.pressed = false
	game._unhandled_input(event)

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
	var planner = ui.chapter.board.planner
	planner.base = 0
	planner.draft = [1,2,0,2,1,0,1,2,0]
	var original: Array = planner.draft.duplicate()
	ui.open("works_plan")
	case_key(KEY_N)
	assert(ui.page=="special_plans" and planner.services.choices.size()==9)
	await shot("special-choices")
	case_key(KEY_4)
	assert(ui.page=="works_plan" and planner.draft.count(1)==4 and planner.service_edits==["6"])
	assert(not c.built and not c.sites and c.outings.host<0)
	await shot("special-draft")
	case_key(KEY_Z)
	assert(planner.draft==original)
	c.built = original.slice(0,4)
	press("N    Valley fair")
	case_key(KEY_6)
	assert(ui.page=="special_plans" and planner.draft==original)
	await shot("special-locked")
	case_key(KEY_ESCAPE)
	assert(ui.page=="works_plan" and not planner.history)
	case_key(KEY_N)
	press("4    Cottonwood ×4\nPicnic 7    Blossom 7    Dance 8")
	assert(planner.draft.slice(0,4)==c.built and planner.draft.count(1)==4)
	case_key(KEY_Z)
	assert(planner.draft==original and not c.sites)
	c.built = []
	planner.preview(ui)
	case_key(KEY_T)
	assert(ui.page=="special_forecast")
	await shot("fair-forecast")
	case_key(KEY_ESCAPE)
	assert(ui.page=="coach_forecast" and not c.built)
	ui.close()
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	ui.open("excursions")
	case_key(KEY_C)
	await shot("special-coaches")
	case_key(KEY_T)
	assert(ui.page=="town_special")
	await shot("orchard-special")
	case_key(KEY_2)
	assert(o.host==1 and o.charter==o.Special.ID and o.special==1)
	case_key(KEY_H)
	await shot("special-board")
	assert(o.target==7 and o.riders(c,o.at,5)==[0,1,2])
	case_key(KEY_P)
	assert(ui.page=="spring_plan")
	await shot("special-plan")
	ui.close()
	while o.host>=0:
		dispatch(s,o.suggest(c))
		var saved = reload_game(s).council.outings
		assert(saved.host==o.host and saved.charter==o.charter)
		if o.host>=0: assert(saved.at==o.at and saved.target==o.target)
		else: assert(saved.records[1]==o.Special.ID and saved.gold[1])
	assert(o.panels==2 and reload_game(s).council.outings.panels==2)
	if not render: late_special(reload_game(s))
	var quote: int = s.pair_quote(1,0)
	o.restore_panels(0)
	assert(o.panels==2)
	o.panels = 0
	assert(s.pair_quote(1,0)==quote-1)
	o.restore_panels(7)
	assert(o.panels==2)
	game.refresh()
	assert(game.enamel.displayed==2)
	for host in [0,2,1]:
		o.begin(c,host,o.Special.ID)
		while o.host>=0: dispatch(s,o.suggest(c))
		assert(o.panels&(1<<host))
	assert(o.panels==7 and reload_game(s).council.outings.panels==7)
	assert(o.fee(1)==7+o.cards.count(o.cards.mailed[1]))
	game.refresh()
	assert(game.enamel.displayed==7 and game.enamel.mesh.get_surface_count()==1)
	ui.open("town_special")
	await shot("enamel-earned")
	case_key(KEY_V)
	assert(ui.page=="" and game.focus==game.Enamel.FOCUS)
	await capture("enamel-depot")
	var full: float = game.valley_far
	if render: assert(full>1. and is_equal_approx(game.camera.far,.95))
	panel_click(2,true)
	assert(game.enamel.chosen==-1)
	for i in [2,0,1]:
		panel_click(i)
		assert(game.enamel.chosen==i and ui.instruction.text==game.enamel.NOTES[1][i])
		panel_click(i)
		assert(game.enamel.chosen==-1)
	game.yaw += .1
	game.update_view()
	if full: assert(game.camera.far==full and not game.valley_far)
	game.enamel.visit(game,-1)
	if full: assert(is_equal_approx(game.camera.far,.95))
	for i in 3:
		case_key(KEY_1)
		assert(game.enamel.chosen==i and ui.instruction.text==game.enamel.NOTES[1][i])
		if i==1: await capture("enamel-seeds")
	case_key(KEY_1)
	assert(game.enamel.chosen==-1)
	case_key(KEY_ESCAPE)
	assert(ui.page=="town_special" and not game.enamel.here(game) and not game.enamel_hint)
	if full: assert(game.camera.far==full and not game.valley_far)
	assert(game.camera.fov==37. and -31 not in ui.chapter.keys)
	DirAccess.remove_absolute(slot)
	if render:
		for frame in 12: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Town special tests passed")
	quit()
