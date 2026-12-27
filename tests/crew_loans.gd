extends "res://tests/tour_loans.gd"

func shot(label: String):
	await process_frame
	await process_frame
	print(label," ",ui.sheet.get_parent().size)
	await capture(label)
	assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)

func verify(c,book):
	var t = c.tour
	var seen := {}
	for offer in book.offers:
		var key: int = offer.links|(offer.loaders<<3)
		assert(not seen.has(key))
		seen[key] = true
		var pos: Array = t.cursor
		var links: int = t.relay_stops
		var stars: int = t.freight_stars
		var mail: int = t.post
		for line in t.plan+offer.path:
			assert(line in t.options(pos))
			var stop: int = t.relay_stop(pos,line)
			if stop>=0: links |= 1<<stop
			stars |= t.star_at(pos,line)
			mail |= t.connection(pos,line)
			pos = t.advance(pos,line)
		assert(pos==[9,9] and links==offer.links and mail==offer.mail)
		assert(t.loading_stops(stars)==offer.loaders)
		assert(book.total(book.offers.front())<=book.total(offer))

# Independently enumerate the remaining trips, including slower finishes.
# Keep each crew territory distinct even when every relay is already in hand.
func enumerate_routes(c,pos: Array,mail: int,links: int,crews: int,trips: int,pin: int,results: Dictionary):
	var t = c.tour
	if pos==[9,9]:
		if (mail&pin)!=pin: return
		var key := links|(crews<<3)
		results[key] = mini(trips,results.get(key,99))
		return
	for line in t.options(pos):
		var stop: int = t.relay_stop(pos,line)
		var extra := 0
		if t.meeting(pos) and line==t.next(pos,0):
			extra = c.MASK[line]&c.MASK[t.next(pos,1)]
		enumerate_routes(c,t.advance(pos,line),mail|t.connection(pos,line),links|(1<<stop if stop>=0 else 0),crews|extra,trips+1,pin,results)

func pinned(c):
	var t = c.tour
	for charter in [false,true]:
		t.select_schedule(charter)
		var planner = Routes.new()
		var pos := [0,0]
		var crews := 0
		var links := 0
		for step in 3:
			var line: int = t.recommended(pos)
			t.plan.append(line)
			var stop: int = t.relay_stop(pos,line)
			if stop>=0: links |= 1<<stop
			crews |= t.loading_stops(t.star_at(pos,line))
			planner.known |= t.connection(pos,line)
			pos = t.advance(pos,line)
		var most: int = planner.best_for(planner.routes(t,pos,{}),0,true)[1]
		planner.wanted = most&~planner.known
		var results := {}
		enumerate_routes(c,pos,planner.known,links,crews,0,planner.wanted,results)
		var book = Loans.new()
		book.compare(c,planner)
		verify(c,book)
		assert(results.size()==book.offers.size())
		for offer in book.offers:
			assert((offer.mail&planner.wanted)==planner.wanted)
			assert(results[offer.links|(offer.loaders<<3)]==offer.path.size())
		t.plan.clear()
	t.select_schedule(false)

func run():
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
	c.built = [1,1,0,2,2,0,1,2,0]
	c.first.seals = 5
	c.orders.sent = [[1,2],[0,2],[1,1]]
	c.orders.returns = [0,1,0]
	var t = c.tour
	t.linked = [2,2,2]
	t.prepare(c)
	if not render: pinned(c)
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	case_key(KEY_F)
	case_key(KEY_W)
	var p = ui.chapter.board.dispatch_map
	var book = p.loans
	assert(book.offers.size()==8)
	verify(c,book)
	assert(p.winter_costs==book.forecast)
	case_key(KEY_W)
	case_key(KEY_1)
	case_key(KEY_W)
	assert(p.loans.offers.all(func(o): return o.mail&1))
	assert(p.winter_costs==book.forecast)
	case_key(KEY_W)
	case_key(KEY_X)
	case_key(KEY_W)
	book = p.loans
	await shot("crew-loans")
	# The same pilot line and same length can earn a different pull.
	var best: Dictionary = book.offers.front()
	assert(best.links==1 and best.loaders==4 and book.total(best)==14)
	assert(book.offers.any(func(o): return o.links==1 and not o.loaders and o.path.size()==best.path.size() and book.total(o)==15))
	case_key(KEY_RIGHT)
	case_key(KEY_RIGHT)
	case_key(KEY_RIGHT)
	case_key(KEY_3)
	assert(book.offset==6 and t.plan.is_empty())
	case_key(KEY_LEFT)
	assert(book.offset==3)
	case_key(KEY_S)
	assert(book.offset==0 and book.focus==1)
	verify(c,book)
	case_key(KEY_RIGHT)
	await shot("crew-loans-page")
	var choice: Dictionary = book.offers[book.offset]
	case_key(KEY_1)
	assert(ui.page=="council" and t.plan==choice.path)
	assert(reload_game(s).council.tour.plan==t.plan)
	case_key(KEY_X)
	case_key(KEY_F)
	assert(p.winter_costs.is_empty())
	case_key(KEY_W)
	case_key(KEY_1)
	assert(t.plan==best.path)
	var board = ui.sheet.get_node("TourBoard")
	var tags := []
	for ticket in board.rewards:
		tags.append(board.rewards[ticket][0])
		for row in 2:
			var col: int = board.numbers[row].find(ticket)
			assert(col>=0)
			var cell := row*9+col
			assert(board.rewards[ticket][1] in board._get_tooltip(board.origin(cell)+Vector2(20,20)))
			if board.rewards[ticket][0]=="CREW": board.hover(cell)
	assert("LOAN" in tags and "CREW" in tags)
	await shot("crew-tickets")
	ui.close()
	while not c.finished(): dispatch(s,t.plan.front())
	var saved = reload_game(s).council
	assert(saved.tour.relay_stops==best.links)
	assert(saved.winter.begin(saved,0))
	assert(saved.winter.loading_stops==best.loaders)
	assert(minimum(saved)==book.forecast[best.key][0])
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Crew loans tests passed")
	quit()
