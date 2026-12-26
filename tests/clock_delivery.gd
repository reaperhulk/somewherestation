extends "res://tests/early_services.gd"

func press_return():
	await process_frame
	var action = root.gui_get_focus_owner()
	assert(action is Button and action.text.begins_with("Return    "))
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.pressed = down
		root.push_input(event)

func run():
	for partner in [2,1,0]:
		var s = start()
		var c = s.council
		c.plans.focus = partner
		assert(s.book_pair(partner,partner) and s.serve(2) and s.dispatch()>0)
		var pickup := preload("res://flag_stops.gd").new()
		var passenger: int = (partner+1)%3
		pickup.calls = pickup.offers(s,[passenger,partner])
		assert(s.book_pair(passenger,partner) and s.serve(2) and s.dispatch()>0)
		assert(pickup.collect(s) and c.plans.loaded)
		game = preload("res://station.tscn").instantiate()
		game.service = reload_game(s)
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		game.build_shop(2)
		game.refresh()
		ui.update()
		s = ui.s
		c = s.council
		var guide = ui.chapter.board.guide
		var delivery = ui.chapter.offer.delivery
		var before: Array = c.pack().duplicate(true)
		assert(ui.chapter.offer_button.is_visible_in_tree())
		for i in 2:
			var line: int = c.plans.UNLOAD[partner][i]
			for base in 3:
				if render and (i!=1 or base!=0): continue
				case_key(KEY_5,true)
				assert(ui.page=="clock_delivery")
				case_key(KEY_1+i)
				assert(delivery.choice==i)
				await process_frame
				await process_frame
				assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
				if i==1 and base==0 and partner==2: await capture("delivery-homes")
				case_key(KEY_3+base)
				assert(ui.page=="home_preview" and guide.town==base and guide.route==[line])
				assert(guide.today==(line!=5 or base==1))
				var model = guide.rehearsal(s)
				assert(model.plans.visits[c.plans.destination(line)]==1)
				case_key(KEY_ESCAPE)
				ui.close()
				assert(c.pack()==before and c.plans.loaded and c.morning.is_empty())
		var home: int = (partner+2)%3
		var slot_index := int(partner!=1)
		ui.chapter.offer_button.pressed.emit()
		case_key(KEY_1+slot_index)
		case_key(KEY_3+home)
		var result = guide.rehearsal(s)
		if partner==2: await capture("delivery-plan")
		press("Confirm permanent home")
		game.refresh()
		var run_line: int = c.plans.UNLOAD[partner][slot_index]
		assert(c.morning==[run_line] and reload_game(s).council.morning==[run_line])
		assert(ui.chapter.offer_button.visible)
		case_key(KEY_5,true)
		assert(delivery.choice==slot_index)
		case_key(KEY_1)
		case_key(KEY_ESCAPE)
		assert(c.morning==[run_line] and not game.driver)
		case_key(KEY_5,true)
		if partner==2: await capture("delivery-train")
		await press_return()
		assert(game.driver)
		finish(run_line)
		assert(c.stock==result.stock and c.plans.visits==result.plans.visits)
		assert(not c.plans.loaded and "Collect" in ui.chapter.offer_button.text)
		assert(not game.exchange_clock)
		case_key(KEY_5,true)
		assert(ui.page=="clock_delivery")
		case_key(KEY_2)
		assert(delivery.choice==int(partner==1))
		case_key(KEY_1)
		if partner==1: await capture("clock-collect")
		await press_return()
		assert(game.driver)
		finish(c.plans.LOAD[partner][0])
		assert(c.plans.loaded and reload_game(s).council.plans.loaded)
		assert("Deliver" in ui.chapter.offer_button.text)
		case_key(KEY_5,true)
		assert(delivery.choice==slot_index)
		var winner: int = c.plans.destination(run_line)
		if partner==2: await capture("clock-decide")
		await press_return()
		assert(game.driver)
		finish(run_line)
		assert(c.plans.host==winner and game.exchange_clock.location==winner)
		assert(s.level==2 and "Clock letter" in ui.chapter.offer_button.text)
		case_key(KEY_5,true)
		if partner==2: await capture("clock-awarded")
		await press_return()
		assert(game.post_portrait() and ui.page=="")
		ui.hide()
		await capture("clock-before-night-%d"%winner)
		ui.show()
		game.exchange_clock.free()
		game.exchange_clock = null
		assert(reload_game(s).council.plans.host==winner)
		game.refresh()
		assert(game.exchange_clock and game.exchange_clock.location==winner)
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	await create_timer(.35).timeout
	print("Clock delivery tests passed")
	quit()
