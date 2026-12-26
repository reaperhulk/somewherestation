extends "res://tests/founders_week.gd"

const Book = preload("res://night_register.gd")

func check_stories():
	var endings := {}
	var letters := {}
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var story := Book.story(c)
			endings[story] = true
			letters[story[1]] = true
	print("Night register ",endings.size()," combinations, ",letters.size()," parcels")
	assert(endings.size()==48 and letters.size()==9)

func advance(expected: String):
	var b = root.gui_get_focus_owner()
	assert(b and b.text.contains(expected),str(expected," vs ",b.text))
	b.pressed.emit()

func run():
	check_stories()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	prepare_year(s,true)
	var c = s.council
	var m = c.markets
	game.build_shop(4)
	m.prepare(c)
	m.supplier = 2
	m.best = m.targets[2].duplicate()
	m.week.prepare(c,m)
	m.best[1] += 2
	c.ditch.best[1] += 2
	c.coach.gold[2] = false
	c.coach.best[2] += 1
	for n in 13:
		game.refresh()
		ui.open("market_days")
		assert(root.gui_get_focus_owner().text.begins_with("F " if n<6 else "V " if n<12 else "N "))
		ui.open("council")
		assert(Book.total(m)==42+n)
		if n==8: await shot("register-council")
		advance("%d / 54"%(42+n))
		assert(ui.page=="sunday_book")
		if n in [0,6,12]: await shot("register-book"+str(n))
		if n<12:
			case_key(KEY_N)
			assert(ui.page=="sunday_book" and not Book.ready(c))
			advance("Founders" if n<6 else "Hospital")
			assert(ui.page==("founders_week" if n<6 else "valley_hospital"))
			advance(m.DAYS[n+6])
			assert(m.job==n+6)
			ui.close()
			while m.job>=0:
				m.pending = m.search(m.job,m.supplier,m.state)[1]
				dispatch(s,m.pending)
		else:
			assert(Book.ready(c))
			advance("Night register")
	assert(ui.page=="night_register")
	await shot("register-gold")
	var copy = reload_game(s).council
	assert(Book.ready(copy) and Book.story(copy)==Book.story(c))
	case_key(KEY_ESCAPE)
	assert(ui.page=="sunday_book")
	m.week.best[4] += 1
	m.hospital.best[4] += 2
	game.refresh()
	case_key(KEY_N)
	assert(ui.page=="night_register")
	await shot("register-replay")
	press("Replay Children")
	assert(m.job==16 and not Book.ready(c))
	ui.open("council")
	assert(root.gui_get_focus_owner().text.contains("Resume Children"))
	m.begin(-1)
	ui.open("night_register")
	press("Hospital")
	assert(game.headgate.toys.house.here(game))
	ui.open("night_register")
	press("Replay Brass")
	assert(m.job==10 and Book.total(m)==54)
	DirAccess.remove_absolute(slot)
	game.free()
	print("Night register tests passed")
	quit()
