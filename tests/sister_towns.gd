extends "res://tests/transfer_car.gd"

func check_links():
	for line in range(3,6):
		var s := Service.new()
		var c = s.council
		var key: int = c.KEYS[line]
		var a := key/3
		var b := key%3
		for pair in [0,4,8,key,b*3+a]:
			assert(s.book_pair(pair/3,pair%3) and s.serve(2) and s.dispatch()>0)
		assert(s.charter.sister_line(c)==line and not s.charter.sister_goods(c,line))
		assert(c.found(s,a))
		for other in 6:
			assert(s.charter.sister_goods(c,other).is_empty()==(other!=line))
		for n in 5:
			var goods: Array = s.charter.sister_goods(c,line)
			assert(goods[a]==mini(n+1,3) and goods[b]==1 and goods[3-a-b]==0)
			c.built.append(b)
		c.built.resize(9)
		assert(not s.charter.sister_goods(c,line))

func ride(miss: int):
	var s = ui.s
	var c = s.council
	var cab = launch(5)
	assert(cab.sister_load==[0,1,1])
	var stock: Array = c.stock.duplicate()
	assert("♥ 0/2" in cab.buttons.get_child(2).text)
	if miss<0: await capture("sister-train")
	var stopped := false
	for tick in 3800:
		if not game.driver: break
		if not stopped and cab.waiting>0.:
			stopped = true
			assert(("♥ 1/2" in cab.buttons.get_child(2).text)==(miss!=0))
			if cab.booking.paused: case_key(KEY_ESCAPE)
			if miss<0:
				assert(cab.sister_label in cab.label.text+cab.report.text)
				await capture("sister-stop")
		if cab.booking.paused: case_key(KEY_ESCAPE)
		elif int(cab.second_leg)!=miss and cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23: case_key(KEY_SPACE)
		game._process(1./30.)
	assert(stopped)
	home()
	if miss<0:
		stock[1] += 1
		stock[2] += 1
	assert(c.stock==stock and reload_game(s).council.stock==stock)
	assert(s.register.entries[0].notes.any(func(note): return note.begins_with("Sister towns"))==(miss<0))

func run():
	check_links()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	assert(s.council.found(s,0) and s.charter.sister_line(s.council)==5)
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	await capture("sister-board")
	ui.close()
	for miss in [-1,0,1]: await ride(miss)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Sister towns tests passed")
	quit()
