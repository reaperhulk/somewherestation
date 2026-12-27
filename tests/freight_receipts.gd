extends "res://tests/town_plans.gd"

func survey():
	for source in 3:
		for buyer in 3:
			if source==buyer: continue
			var third := 3-buyer-source
			var c = preload("res://valley_council.gd").new()
			c.built = [source,source,buyer,source,source,buyer,source,source,buyer]
			c.water.served = [source,buyer,third]
			c.winter.supplied = [source,third,buyer]
			c.outings.sponsor = source
			var m = c.mail
			var line: int = c.orders.corridor(c,buyer,source)
			for rank in 5:
				var book = m.receipts.get_script().new()
				c.orders.sent[source] = []
				for i in rank: c.orders.sent[source].append(buyer)
				c.tour.linked[source] = rank
				c.orders.sent[source].append(buyer)
				m.prepare(c,buyer)
				assert(not book.offer(c,line))
				c.orders.sent[source].append(buyer)
				assert(not book.offer(c,line))
				m.prepare(c,buyer)
				assert(book.offer(c,line)==[source,rank,buyer,line])
				book.signed[source] |= 1<<rank
				assert(book.offer(c,line)==[source,rank+1,buyer,line])
				book.restore(c,[63,63,63])
				assert(not book.offer(c,line) and book.signed[source]==3<<rank)
				assert(book.bonus(c,line)==4 and book.bonus(c,source)==0)
				m.job = -1
				var invalid = book.get_script().new()
				invalid.restore(c,[63,63,63])
				assert(not invalid.signed.max())
				m.delivered = [buyer]
				invalid.restore(c,book.signed)
				assert(invalid.signed==book.signed)
				m.delivered = []
	print("Checked all 30 specialist receipt pairs")

func counter_cost() -> Array:
	var saved: int = game.quality
	var rows := []
	for tier in 3:
		game.quality = tier
		game.configure()
		rows.append(await freight_counters())
	game.quality = saved
	game.configure()
	return rows

func run():
	survey()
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
	c.built = [1,2,0,1,2,0,1,2,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	c.tour.post = 0
	c.winter.supplied = [1,2,0]
	c.outings.begin(c,1)
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	for town in [1,0,2]:
		var w = c.water
		w.prepare(c,town)
		while w.job>=0:
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	for town in [1,2]:
		dispatch(s,town)
		assert(c.orders.settle(s,town,0,0))
	game.build_shop(4)
	game.refresh()
	var m = c.mail
	m.prepare(c,0)
	m.pending = 1
	dispatch(s,1)
	ui.open("autumn_mail")
	await capture("receipt-route")
	for line in [3,4,4,3]:
		m.send(ui,line)
		var cab = game.driver
		for tick in 300:
			if not cab.junction: break
			game._process(.04)
		var source: int = line-2
		var signed_before: int = m.receipts.signed[source]
		if signed_before:
			assert(not cab.receipt and cab.tip>=cab.TIP+2)
		else:
			assert(cab.receipt==[source,0,0,line])
			if line==3:
				assert(cab.clerk_trip)
				await capture("receipt-drive")
			var camera: Transform3D = game.camera.transform
			var before: float = cab.metres
			var price: int = cab.tip
			case_key(KEY_I)
			var view = cab.spring_view
			assert(view and view.origin==source)
			await capture("receipt-%d"%source)
			case_key(KEY_1+(view.stop+1)%3)
			assert(view.stroke<0. and not view.sealed)
			if source==1:
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.position = game.camera.unproject_position(view.to_global(view.tile(view.stop)))
				click.pressed = true
				game._unhandled_input(click)
			else: case_key(KEY_1+view.stop)
			for tick in 21: game._process(.03)
			assert(view.sealed and cab.tip==price+2 and before==cab.metres)
			assert(reload_game(s).council.mail.receipts.signed==m.receipts.signed)
			await capture("receipt-signed-%d"%source)
			var costs := []
			if render and line==3 and "--profile" in OS.get_cmdline_user_args(): costs = await counter_cost()
			case_key(KEY_I)
			assert(not cab.spring_view and game.camera.transform.is_equal_approx(camera))
			case_key(KEY_I)
			assert(not cab.spring_view and not cab.receipt)
			if line==3:
				case_key(KEY_K)
				assert(cab.spring_view and cab.spring_view.stop==0)
				if costs:
					var base := await counter_cost()
					for tier in 3:
						print("Clerk → receipts ",tier," ",base[tier]," → ",costs[tier])
						assert(base[tier][0]>0 and costs[tier][0]==base[tier][0] and costs[tier].slice(2)==base[tier].slice(2))
				case_key(KEY_ESCAPE)
		case_key(KEY_ESCAPE)
		for tick in 3000:
			if not game.moving: break
			game._process(.06)
		assert(not game.moving)
		ui.open("autumn_mail")
	assert(m.receipts.signed==[0,1,1])
	ui.open("freight_links")
	assert("Receipts signed" in ui.sheet.get_node("Link0").tooltip_text)
	await capture("receipt-book")
	case_key(KEY_1)
	assert(ui.page=="autumn_mail" and m.job==0)
	ui.close()
	while m.job>=0:
		m.pending = m.search(m.state)[1]
		dispatch(s,m.pending)
	assert(reload_game(s).council.mail.receipts.signed==[0,1,1])
	ui.open("freight_links")
	case_key(KEY_1)
	assert(ui.page=="autumn_mail" and ui.sheet.get_node("Bag0").has_focus())
	ui.close()
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Freight receipts tests passed")
	quit()
