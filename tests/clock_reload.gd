extends "res://tests/spare_bay.gd"

func joint(s,a: int,b: int):
	var flags = Flags.new()
	flags.calls = Flags.offers(s,[a,b])
	flags.second_bay = Flags.double_call(s,flags.calls)
	assert(flags.second_bay)
	assert(s.book_pair(a,b) and s.serve(2) and s.dispatch()>0)
	assert(flags.collect(s) and not reload_game(s).council.plans.linked(a,b))
	assert(flags.collect(s) and s.council.plans.linked(a,b))
	assert(reload_game(s).council.plans.linked(a,b))

func charter(a: int,partner: int):
	var s = opening_trip(a)
	joint(s,a,1-a)
	s.council.plans.focus = partner
	joint(s,a,2)
	assert(s.council.plans.links==((1<<2)|(1<<(1-a))))
	return finish_opening(s,a,partner)

func finish_opening(s,a: int,partner: int):
	for turn in 15:
		if s.level==4: break
		s.improve()
		if s.level==4: break
		var town: int = s.stamps.find(s.stamps.min())
		if s.stamps.min()==3 and s.lamps_left(): town = s.TOWNS.find(s.lamps_left()[0])
		assert(s.book_pair(town,town) and s.serve(2))
		assert(preload("res://tests/lamp_routes.gd").send(s)>0)
	assert(s.level==4 and s.council.plans.partner==partner)
	s.celebrated = true
	assert(s.council.found(s,a))
	return reload_game(s)

func run():
	for a in 2:
		for partner in 3:
			var s = charter(a,partner)
			var c = s.council
			var p = c.plans
			assert(p.links==((1<<2)|(1<<(1-a))) and p.host<0)
			var to := 1-a if partner==a else a
			var drop := to+4 if partner==2 else to
			var pickup: int = p.LOAD[partner][0]
			dispatch(s,pickup)
			assert(p.loaded and p.reloads(to))
			var guide = p.Guide.new()
			guide.town = a
			guide.target = 2
			guide.route = [drop,drop]
			var future = guide.rehearsal(s)
			assert(future.plans.host==to and p.visits==[0,0,0] and p.loaded)
			if a==0 and partner==0:
				game = preload("res://station.tscn").instantiate()
				game.service = s
				root.add_child(game)
				game.set_process(false)
				ui = game.desk
				ui.chapter.enabled = true
				game.build_shop(4)
				game.refresh()
				ui.open("town_plans")
				await capture("reload-plans")
				press(c.NAMES[partner])
				assert(ui.page=="exchange")
				await capture("reload-clock")
				assert(ui.sheet.get_parent().size.y<=720)
				ui.close()
				game.free()
				await process_frame
			dispatch(s,drop)
			assert(p.loaded and not p.reloads(to) and p.visits[to]==1)
			assert(c.NAMES[to] not in p.neighbors(c,partner))
			var copy = reload_game(s)
			assert(copy.council.plans.loaded)
			dispatch(copy,drop)
			assert(copy.council.stock==future.stock and copy.council.plans.host==to and not copy.council.plans.loaded)
			assert(reload_game(copy).council.plans.host==to)
			var other := 3-partner-to
			var switch := other+4 if partner==2 else other
			dispatch(s,switch)
			assert(p.host<0 and p.loaded==(partner==a))
			if not p.loaded: dispatch(s,pickup)
			dispatch(s,switch)
			assert(p.host==other and not p.loaded)
			dispatch(s,pickup)
			dispatch(s,drop)
			assert(not p.loaded)
	DirAccess.remove_absolute(slot)
	print("Clock reload tests passed")
	quit()
