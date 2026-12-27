extends "res://tests/early_services.gd"

const Quote = preload("res://sister_quote.gd")

func fits_quote():
	await process_frame
	await process_frame
	assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func run():
	for line in range(3,6):
		var s = Service.new()
		var c = s.council
		var key: int = c.KEYS[line]
		var outside := 3-key/3-key%3
		for ticket in [0,4,8,key,key%3*3+key/3,4*outside]:
			assert(s.book_pair(ticket/3,ticket%3) and s.serve(2) and s.dispatch()>0)
			if s.level<2 and s.ready_to_build(): assert(s.improve())
		assert(s.level==2 and s.charter.sister_line(c)==line)
		if line==5:
			var blocked = reload_game(s)
			assert(blocked.council.found(blocked,0) and Quote.route(blocked)<0)
		assert(c.found(s,[0,2,1][line-3]))
		game = preload("res://station.tscn").instantiate()
		game.service = s
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		game.build_shop(2)
		game.refresh()
		assert(Quote.route(s)==line)
		ui.open("council")
		await fits_quote()
		case_key(KEY_J,true)
		await fits_quote()
		var panel = ui.sheet.get_node("SisterQuote")
		assert(panel.line==line and panel.loads[1][outside]==1)
		panel.choices[1].pressed.emit()
		var goods: Array = panel.loads[1]
		var ordinary: Array = panel.ordinary
		press("D    Drive")
		var cab = game.driver
		assert(cab and cab.junction)
		if line==5: case_key(KEY_2)
		for tick in 300:
			if not cab.junction: break
			game._process(.05)
		assert(not cab.junction)
		if line==5:
			assert(not cab.sister_load and not cab.sister_button and not cab.sister_pairs)
			finish(1)
		else:
			assert(cab.sister_load==goods and cab.sister_pairs==1)
			finish(line)
			assert(c.stock==ordinary)
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	print("Sister quote tests passed")
	quit()
