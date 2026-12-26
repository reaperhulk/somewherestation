extends "res://tests/early_services.gd"

func train(s,key: int,west := false):
	assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch(west)>0)

func check_tickets():
	var s = Service.new()
	s.bluff_street.dates = [4,5,6,7,8]
	var p = s.parcels
	for mask in 32:
		var first := []
		for shop in 5:
			first.append([shop,9+shop,9+shop,1+((mask>>shop)&1)])
		var host := 1 if p.gifts(first,1).size()>=3 else 2
		for shop in 5:
			p.ledger = first+[[shop,15,0,0]]
			var town: int = 3-first[shop][3]
			for key in 9:
				var expected: bool = key==p.COURIERS[shop]*3+town or key==(town if host==1 else town*3)
				assert(p.destination(s,key/3,key%3)==(town if expected else -1))
	print("Checked 1,440 tickets across all 32 supper tables")

func run():
	check_tickets()
	for host in [1,2]:
		var s = start()
		for town in 3: train(s,4*town)
		assert(s.improve() and s.level==3)
		for key in s.bluff_street.TRAINS: train(s,key,true)
		var p = s.parcels
		for i in 3:
			train(s,s.bluff_street.TRAINS[i],true)
			assert(p.waiting()==i and not p.relay(p.ledger))
			train(s,p.relay_key(host,host))
			assert(p.waiting()==i)
			train(s,p.COURIERS[i]*3+host)
			assert(p.stamp(i,host)==s.day-1)
		assert(p.relay(p.ledger)==host and p.RELAYS[host] in str(s.register.entries[0].notes))
		train(s,s.bluff_street.TRAINS[3],true)
		var other: int = 3-host
		for town in [1,2]:
			var right: int = p.relay_key(host,town)
			var wrong: int = p.relay_key(other,town)
			assert(p.destination(s,right/3,right%3)==town and p.destination(s,wrong/3,wrong%3)<0)
		var key: int = p.relay_key(host,other)
		game = preload("res://station.tscn").instantiate()
		game.service = s
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.open("parcels")
		await capture("relay-%d"%host)
		press(p.RELAYS[host]+" → "+s.TOWNS[other])
		assert(ui.page=="planner" and ui.planner.selected==key)
		assert("Story sheets to "+s.TOWNS[other] in str(ui.planner.effects(s,key/3,key%3)))
		ui.close()
		train(s,p.relay_key(other,other))
		assert(p.waiting()==3)
		train(s,key)
		assert(p.stamp(3,other)==s.day-1 and not p.stamp(3,host))
		var copy = reload_game(s)
		assert(copy.parcels.ledger==p.ledger and copy.parcels.relay(p.ledger)==host)
		# The same last ticket cannot authorize a delivery before the third gift.
		var partial := preload("res://bluff_parcels.gd").new()
		var early: Array = p.ledger.duplicate(true)
		early.remove_at(2)
		partial.restore(s,early)
		assert(partial.ledger.is_empty())
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	print("Supper relay tests passed")
	quit()
