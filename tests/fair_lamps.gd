extends "res://tests/garden_shuttle.gd"

func counter(title: String) -> int:
	await shot(title)
	if not render: return 0
	var calls := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var primitives := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	print(title," visible draws ",calls," primitives ",primitives)
	return calls

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	setup_year(s)
	var c = s.council
	c.midnight.visits = [1,0,2,2,1,0,0,2,1]
	var d = c.ditch
	assert(d.buy(s,1))
	d.best = d.depths.duplicate()
	game.build_shop(4)
	game.refresh()
	var w = c.coach
	ui.open("last_coach")
	case_key(KEY_F)
	case_key(KEY_1)
	assert(ui.page=="lantern_fair" and w.job<0)
	case_key(KEY_ESCAPE)
	for i in 3:
		c.water.prepare(c,3+i)
		while c.water.job>=0:
			c.water.pending = c.water.search(c.water.tanks,c.water.goal)[c.water.goal][1]
			dispatch(s,c.water.line(c,c.water.pending))
	var f = w.fair
	assert(not f.ready(c))
	for i in 6:
		w.begin(c,i)
		while w.job>=0:
			w.pending = w.solve(c,w.state)[1]
			dispatch(s,w.line(c,w.origin_for(w.pending),w.pending%4))
	assert(f.ready(c))
	w.separate_records()
	f.prepare(c)
	game.refresh()
	game.headgate.cabinet.visit(ui)
	var before := await counter("fair-before")
	var base: int = game.headgate.batches[0].instance_count
	for i in 6:
		var town: int = [2,1,2,1,0,0][i]
		f.record(town,f.times[i][town])
		game.refresh()
		var cabinet = game.headgate.cabinet
		assert(cabinet.lamps==f.nights and game.headgate.matches(d,w,c.markets))
		game.refresh()
		assert(game.headgate.cabinet==cabinet)
		if i==0:
			case_key(KEY_F)
			assert(ui.page=="keepsakes" and cabinet.fair_page)
			case_key(KEY_RIGHT)
			assert(cabinet.selected==0)
			case_key(KEY_ESCAPE)
	assert(f.best==f.goal and f.winners==f.nights)
	ui.open("lantern_fair")
	case_key(KEY_V)
	assert(game.at_cabinet() and ui.page=="")
	var after := await counter("fair-lights")
	assert(game.headgate.batches.size()==5 and game.headgate.batches[0].instance_count==base+60)
	assert(after==before)
	var box = game.headgate.cabinet
	for i in 6:
		var point: Vector2 = game.camera.unproject_position(game.headgate.to_global(box.bulb(i)))
		assert(box.pick(game,point)==i)
		for down in [true,false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = point
			click.pressed = down
			game._unhandled_input(click)
		assert(ui.page=="keepsakes" and box.selected==i and box.fair_page)
		await shot("fair-lamp-%d"%i)
		case_key(KEY_F)
		assert(box.selected==i and not box.fair_page)
		case_key(KEY_F)
		case_key(KEY_RIGHT)
		assert(box.selected==(i+1)%6 and box.fair_page)
		case_key(KEY_ESCAPE)
	case_key(KEY_F)
	press("Lantern Fair")
	assert(ui.page=="lantern_fair")
	var old := preload("res://lantern_fair.gd").new()
	assert(old.restore(c,[f.nights,f.best]) and old.winners==f.winners)
	case_key(KEY_R)
	assert(not f.nights and game.headgate.cabinet.lamps==f.winners)
	var saved = reload_game(s).council.coach.fair
	assert(saved.winners==f.winners and not saved.nights)
	f.record(0,f.times[0][0]+1)
	game.refresh()
	assert(game.headgate.cabinet.lamps[0]==f.nights[0] and game.headgate.cabinet.lamps[1]==f.winners[1])
	case_key(KEY_Z)
	assert(game.headgate.cabinet.lamps==f.winners)
	assert(old.restore(c,[[],f.best,[[7,4]]]) and not old.winners and old.best==f.best)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Fair lamps tests passed")
	quit()
