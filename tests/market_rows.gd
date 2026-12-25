extends "res://tests/council.gd"

func audit(c):
	var m = preload("res://market_rows.gd").new()
	var count := 0
	for path in 64:
		m.trees = [path%4,path/4%4,path/16]
		for i in 3:
			for water in m.peak(i)+2:
				var a := [0,0,0]
				a[i] = water
				for turn in 6:
					var line: int = m.hint(c,a,i)
					if m.sold(a,line,i) and a[i]==m.peak(i): break
					a = m.step(c,a,line)
				assert(a[i]==m.peak(i) and m.hint(c,a,i)==m.market(i))
				count += 1
	print("Checked ",count," row states across 64 orchard layouts")

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	game.build_shop(4)
	ui.chapter.enabled = true
	s.celebrated = true
	var c = s.council
	assert(c.found(s,1))
	audit(c)
	var m = c.market
	game.refresh()
	ui.chapter.band.pressed.emit()
	press("Plant the west")
	press("Winesap    /    3 water    →    Red Bluff")
	assert(not m.trees)
	await capture("market-plant")
	press("Plant Winesap")
	assert(m.trees==[0] and not m.available(c))
	press("West    /    Winesap")
	assert("Red Bluff" in m.note)
	press("Red Bluff")
	press("Canyon Mail")
	press("Valley Limited")
	press("Undo")
	assert(m.forecast(c)==[3] and m.water==[0])
	press("Valley Limited")
	assert(m.plan==[0,4,3] and c.suggestions(s).front()==0)
	press("Drive Red Bluff")
	assert(game.driver)
	case_key(KEY_ESCAPE)
	for tick in 800:
		game._process(.06)
		if not game.moving and not game.driver: break
	assert(m.water==[2] and m.plan==[4,3])
	assert(s.save_game(slot,1)==OK)
	var copy := Service.new()
	assert(copy.try_restore(slot)==1 and copy.council.market.pack()==m.pack())
	dispatch(s,4)
	assert(m.water==[3] and m.plan==[3])
	var before: int = s.funds
	dispatch(s,3)
	assert(m.water==[0] and not m.plan and m.ribbons==1)
	assert(c.charge==1 and m.loads(3) and not m.loads(5))
	assert(s.register.entries[0].charges["Apple market"]==7 and s.funds-before==s.register.total(0))
	dispatch(s,0)
	dispatch(s,0)
	assert(m.water==[4])
	dispatch(s,3)
	assert(s.register.entries[0].charges["Apple market"]==3 and c.charge==1)
	dispatch(s,2)
	assert(c.charge==0)
	dispatch(s,3)
	assert(c.charge==1 and not s.register.entries[0].charges.has("Apple market"))
	assert(s.save_game(slot,1)==OK and copy.try_restore(slot)==1)
	assert(copy.register.entries[0].charges==s.register.entries[0].charges)
	c.built = [0,0,1,0,2,1]
	s.fair.opened = true
	game.refresh()
	ui.chapter.band.pressed.emit()
	press("Plant the east")
	press("Maiden Blush    /    6 water    →    Silver Bend")
	press("Plant Maiden Blush")
	press("Plant the bend")
	press("Hubbardston    /    3 water    →    Red Bluff")
	press("Plant Hubbardston")
	assert(m.trees==[0,3,0])
	press("Cottonwood")
	press("Cottonwood")
	press("Cottonwood")
	press("Orchard Flyer")
	assert("Fruit +$12" in m.summary(c) and "Flyer" in m.summary(c))
	await capture("market-plan")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	for i in 7: press("Valley Limited")
	await capture("market-long-plan")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	ui.close()
	dispatch(s,4)
	assert(not m.plan)
	for i in 3:
		for turn in 6:
			if m.ribbons&(1<<i): break
			dispatch(s,m.hint(c,m.water,i))
	assert(m.ribbons==7 and m.fare(0)==4 and m.fare(2)==2)
	m.water = [3,6,3]
	game.refresh()
	ui.chapter.band.pressed.emit()
	assert(ui.chapter.band.text=="Sell fresh")
	await capture("market-ready")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	assert(m.goods(c,m.water,3)==[6,0,0])
	press("Market letters")
	await capture("market-letters")
	press("See Maiden Blush")
	await capture("market-ribbon")
	dispatch(s,3)
	assert(s.register.entries[0].charges["Apple market"]==20)
	assert(s.save_game(slot,1)==OK and copy.try_restore(slot)==1 and copy.council.market.pack()==m.pack())
	for bad in [[[0],[5],0,[]],[[1],[0],2,[]],[[9],[0],0,[]]]:
		var fresh = preload("res://market_rows.gd").new()
		fresh.restore(c,bad)
		assert(not fresh.trees)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Market rows tests passed")
	quit()
