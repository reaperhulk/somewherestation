extends "res://tests/midnight_wire.gd"
func shot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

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
	setup_year(s,true,true)
	game.build_shop(4)
	game.refresh()
	var c = s.council
	var o = c.outings
	var cards = o.cards
	var m = c.mail
	ui.open("excursions")
	press("A    Postcards")
	assert(ui.page=="spring_album" and cards.total()==0)
	case_key(KEY_LEFT)
	assert(cards.leaf==8)
	case_key(KEY_RIGHT)
	assert(cards.leaf==0)
	case_key(KEY_ESCAPE)
	assert(ui.page=="excursions")
	ui.close()
	for town in 3:
		o.begin(c,town,o.Pass.ID)
		game.refresh()
		ui.open("spring_cards")
		case_key(KEY_A)
		assert(ui.page=="spring_album" and cards.leaf==3*town)
		if town==0: await shot("folio-missing")
		case_key(KEY_M)
		assert(cards.wanted==1 and ui.page=="spring_cards")
		case_key(KEY_4)
		ui.close()
		while o.host>=0:
			var line: int = cards.solve(c,o,o.at,cards.wanted)[1]
			assert(line>=0)
			dispatch(s,line)
	assert(cards.total()==9 and reload_game(s).council.outings.cards.total()==9)
	m.prepare(c,1,true)
	game.refresh()
	ui.open("excursions")
	await shot("folio-index")
	case_key(KEY_A)
	for i in 9:
		case_key(KEY_1+i)
		assert(cards.leaf==i and ui.page=="spring_album")
		await shot("folio-%d"%i)
	press("Next")
	assert(cards.leaf==0)
	case_key(KEY_A)
	assert(ui.page=="excursions")
	DirAccess.remove_absolute(slot)
	game.free()
	print("Spring album tests passed")
	quit()
