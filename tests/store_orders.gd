extends "res://tests/desk.gd"

const Service = preload("res://service.gd")

func sell(s, key: int) -> int:
	assert(s.book_pair(key/3,key%3) and (s.done==7 or s.serve(2)))
	var fare: int = s.quote()
	assert(s.dispatch()==fare and s.register.total(0)==fare)
	return fare

func open_store(s):
	for key in [5,6,1]:
		sell(s,key)
		s.improve()
	assert(s.level==2 and s.stamps==[1,1,1] and s.Orders.active(s))

# Follow the new prices into the late game without assigning a cash balance.
func earn(s, cost: int):
	for i in 12:
		if s.funds>=cost: return
		sell(s,(s.day%3)*3+(s.day+1)%3)
	assert(s.funds>=cost)

func store_to_hotel(slot: String):
	var s := Service.new()
	for key in [5,6,1,0,7,5,8,3,1]:
		assert(s.book_pair(key/3,key%3) and s.serve(2))
		assert(preload("res://tests/lamp_routes.gd").send(s)>0)
		s.improve()
	assert(s.level==4 and s.funds==123 and not s.Orders.active(s))
	s.celebrated = true
	for trip in 8:
		var site := (trip/2)%3
		sell(s,((site+2)%3)*3+site)
		if trip<6 and trip%2: assert(s.build_venue(site))
	assert(s.fair.ready())
	s.fair.opened = true
	for site in 3:
		earn(s,s.district.COST[site])
		assert(s.fund(site))
		for stage in 2:
			assert(s.donate(site))
			assert(s.select(1-s.district.job(site)[0],0) and s.dispatch()>0)
	for site in 3:
		for town in 3:
			assert(s.donate(site,town))
			assert(s.select(1,s.district.assignment()) and s.dispatch()>0)
	earn(s,s.MAIL_COST)
	assert(s.open_mail())
	for i in 4: sell(s,(i%3)*3+(i+1)%3)
	earn(s,s.hotel.COST[2])
	assert(s.furnish(2))
	sell(s,7)
	assert(s.hotel.task(2)=="Indigo cloth for Nell")
	assert(s.save_game(slot,1)==OK)
	var saved := Service.new()
	assert(saved.try_restore(slot)==1 and saved.hotel.task(2)==s.hotel.task(2))
	sell(saved,0)
	sell(saved,7)
	assert(saved.hotel.stays[2]==1)
	print("Store orders through Nell’s checkout in %d trips"%(saved.day-1))

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	open_store(s)
	game.build_shop(2)
	game.refresh()
	var slot := "user://orders-%d.cfg"%OS.get_process_id()
	assert(s.save_game(slot,1)==OK)
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	data.erase_section_key("station","store_orders")
	assert(data.save(slot)==OK)
	var old := Service.new()
	assert(old.try_restore(slot)==1 and not old.Orders.active(old))
	assert(old.pair_quote(1,2)==35 and old.pair_quote(0,0)==24)
	# Both split orders pay $36. The press can go west for a lamp
	# even though Red Bluff already has two completed projects.
	var tomorrow = s.next_day(0)
	assert(tomorrow.pair_quote(2,0)==tomorrow.pair_quote(2,1))
	assert(s.project_train()==0 and tomorrow.project_train()==6)
	assert(s.pair_quote(0,0)==38 and s.pair_quote(2,1)==36)
	ui.choose(4)
	await capture("orders-town")
	ui.close()
	ui.choose(0)
	var form = ui.sheet.get_child(-1)
	form.picks[0].grab_focus()
	assert("$14 pair" in form.income.text)
	await capture("orders-pair")
	ui.close()
	case_key(KEY_R)
	ui.planner.cells[7].grab_focus()
	assert("Mrs. Reed" in ui.planner.notes.text and "Water pipes" in ui.planner.notes.text)
	await capture("orders-today")
	case_key(KEY_T)
	ui.planner.cells[5].grab_focus()
	assert(ui.planner.forecast.pair_quote(1,2)==42 and not s.charter.waiting())
	await capture("orders-tomorrow")
	press("Book today")
	assert(s.manifest==[2,1] and s.reminder(1)==5 and "Tomorrow" in ui.instruction.text)
	game.act(2)
	game.act(3)
	game._process(15.)
	assert(s.register.total(0)==36 and s.charter.held==[0,2,1])
	assert(s.save_game(slot,1)==OK)
	var copy := Service.new()
	assert(copy.try_restore(slot)==1 and copy.reminder()==5 and copy.pair_quote(1,2)==42)
	assert(sell(copy,5)==42 and copy.stamps==[1,2,2])
	assert(copy.register.entries[0].charges["Coach order"]==9 and copy.register.entries[0].charges["Freight order"]==9)
	assert(sell(copy,0)==38 and copy.register.entries[0].charges["Together order"]==14)
	assert(copy.improve() and copy.pair_quote(2,2)==42)
	ui.choose(1)
	await capture("orders-return")
	ui.close()
	case_key(KEY_2,true)
	await capture("orders-sidings")
	ui.close()
	store_to_hotel(slot)
	DirAccess.remove_absolute(slot)
	for first in 9:
		var line := Service.new()
		open_store(line)
		var next = line.next_day(first)
		sell(line,first)
		for key in 9:
			assert(next.pair_quote(key/3,key%3)==line.pair_quote(key/3,key%3))
		if first==5: assert(line.pair_quote(2,1)==32)
		if first==7:
			sell(line,0)
			assert(line.pair_quote(1,2)==42)
	if render:
		await process_frame
		game.queue_free()
		await process_frame
	print("Store orders tests passed")
	quit()
