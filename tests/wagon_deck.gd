extends "res://tests/transfer_car.gd"

func check_decks(c):
	var boards := {}
	var checked := 0
	for base in 3:
		for first in [(base+1)%3,(base+2)%3]:
			for second in [first,3-first-base]:
				c.home = base
				c.built = [first,second]
				for size in range(2,9):
					for i in 2:
						var f = c.shift
						f.clear()
						f.ticket = i
						f.step = 1
						var deck = f.deck
						deck.setup(c)
						var signature := [deck.towns,deck.floor_mask,deck.star]
						boards[signature] = true
						for t in deck.towns:
							var path: Array = deck.solve(t)
							assert(path.size()==6 and not deck.moves)
							var line: int = f.next(c)
							var plain: Array = c.yield_for(line)
							for m in path.slice(0,5):
								assert(deck.place(m) and not deck.place(m))
								if deck.moves.size()<5: assert(deck.reward()<0 and c.yield_for(line)==plain)
							plain[t] += 2
							assert(deck.reward()==t and not deck.room() and c.yield_for(line)==plain)
							assert(not deck.solve(3-deck.towns[0]-deck.towns[1]))
							deck.moves.clear()
							checked += 1
					c.built.append(base if size%3==2 else first)
	print("Wagon decks ",boards.size()," variants and ",checked," reward checks")
	assert(boards.size()==84 and checked==336)

func shot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func pack_one(board,side: int):
	case_key(KEY_1+side)
	assert(board.tip and board.has_focus())
	var n: int = board.deck.moves.size()
	var piece: int = board.tip
	for i in 24:
		if not piece&(1<<i): continue
		if not side:
			var click := InputEventMouseButton.new()
			click.pressed = true
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = board.OFFSET+Vector2(i%6+.5,i/6+.5)*board.SIDE
			board._gui_input(click)
		else:
			var event := InputEventKey.new()
			event.pressed = true
			while board.cursor/6!=i/6:
				event.keycode = KEY_DOWN
				board._gui_input(event)
			while board.cursor!=i:
				event.keycode = KEY_RIGHT
				board._gui_input(event)
			event.keycode = KEY_SPACE
			board._gui_input(event)
	assert(board.deck.moves.size()==n+1)

func run():
	if not render: check_decks(preload("res://valley_council.gd").new())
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
	assert(c.found(s,1))
	game.build_shop(4)
	for side in 2:
		c.built = [0,0] if not side else [0,2]
		var f = c.shift
		f.clear()
		game.build_shop(4)
		game.refresh()
		ui.open("council")
		case_key(KEY_F)
		case_key(KEY_P)
		assert(ui.page=="founders_shift")
		case_key(KEY_1)
		ui.close()
		dispatch(s,f.next(c))
		ui.open("council")
		case_key(KEY_F)
		if not side: await shot("wagon-offer")
		case_key(KEY_P)
		assert(ui.page=="wagon_deck")
		var board = ui.sheet.get_node("WagonBoard")
		if not side: await shot("wagon-start")
		pack_one(board,side)
		case_key(KEY_Z)
		assert(not f.deck.moves)
		pack_one(board,side)
		case_key(KEY_X)
		assert(not f.deck.moves)
		for j in 2: pack_one(board,side)
		var saved = reload_game(s).council
		assert(saved.shift.deck.moves==f.deck.moves and saved.shift.deck.star==f.deck.star)
		for bad in [[true],[0],[-1],[f.deck.moves[0],f.deck.moves[0]]]:
			saved.shift.deck.restore(saved,bad)
			assert(not saved.shift.deck.moves)
		case_key(KEY_ESCAPE)
		assert(ui.page=="founders_shift")
		ui.close()
		dispatch(s,1)
		assert(f.step==1 and f.deck.moves.size()==2)
		ui.open("council")
		case_key(KEY_F)
		case_key(KEY_P)
		board = ui.sheet.get_node("WagonBoard")
		case_key(KEY_1+side)
		if side: await shot("wagon-hint")
		for j in 3: pack_one(board,side)
		var t: int = f.deck.towns[side]
		assert(f.deck.reward()==t and reload_game(s).council.shift.deck.reward()==t)
		await shot("wagon-packed-%d"%side)
		var line: int = f.next(c)
		var gain: Array = c.yield_for(line)
		var stock: Array = c.stock.duplicate()
		var manifest: Array = f.payload(c)
		case_key(KEY_D)
		var cab = game.driver
		assert(cab)
		for tick in 300:
			if not cab.junction: break
			game._process(.05)
		assert(f.step==2 and game.transfer_car.manifest==manifest)
		assert(is_equal_approx(cab.thrust,1.65/game.transfer_car.weight()))
		for j in 3: assert(c.stock[j]==stock[j]+gain[j])
		case_key(KEY_W)
		for tick in 260:
			if cab.metres>6.: break
			game._process(.033)
		await capture("wagon-extra-%d"%side)
		case_key(KEY_ESCAPE)
		home()
		assert("Packed deck" in str(s.register.entries[0].notes))
		assert(not reload_game(s).council.shift.deck.moves)
	DirAccess.remove_absolute(slot)
	game.free()
	print("Wagon deck tests passed")
	quit()
