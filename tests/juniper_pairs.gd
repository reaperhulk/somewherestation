extends "res://tests/supper_relay.gd"

# Try every possible first invitation, followed by two separate rides.
func check_mixed(s):
	var b = s.juniper
	var day: int = s.day
	for first in 4:
		var j: int = b.companion(s,first)
		assert(j>=0 and b.companion(s,j)==first)
		var dates := [day+1,day+2,day+3,day+4]
		dates[first] = day
		dates[j] = day
		var check = preload("res://juniper.gd").new()
		check.dates = b.dates
		s.day = day+5
		check.restore_guests(s,dates)
		assert(check.party()==4 and check.together(first)==j)
		assert(abs(check.places()[first]-check.places()[j])==1)
		s.day = day

func run():
	for host in [1,2]:
		var s = start()
		for town in 3: train(s,4*town)
		assert(s.improve())
		for key in s.bluff_street.TRAINS: train(s,key,true)
		for i in 5:
			for town in [host,3-host]:
				train(s,s.bluff_street.TRAINS[i],true)
				train(s,s.parcels.COURIERS[i]*3+town)
		var b = s.juniper
		for key in b.KEYS: train(s,key,true)
		assert(b.count()==4 and not b.party())
		check_mixed(s)
		game = preload("res://station.tscn").instantiate()
		game.service = s
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		for i in [0,3]:
			var j: int = i ^ host
			var key: int = b.KEYS[i]
			ui.reserve(0,key/3)
			ui.reserve(1,key%3)
			ui.choose(2)
			var cash: int = s.funds+s.quote()
			var day: int = s.day
			case_key(KEY_6)
			press("Juniper Halt")
			await capture("together-plan-%d-%d"%[host,i])
			if i: press(b.WORK[i])
			press("Take "+b.GUESTS[i]+" and "+b.GUESTS[j])
			assert(game.moving and game.bluff.companion==j and not b.sharing)
			case_key(KEY_A,true)
			ui.ride_map.watch_halt()
			game._process(game.bluff.arrival+.85)
			assert(game.bluff.party and game.bluff.visitors==b.party())
			assert(b.guests[i]==day and b.together(i)==j and b.together(j)==i)
			assert(ui.ride_map.loads[0]==b.DISHES[i]+" + "+b.DISHES[j])
			assert(game.cars[2].to_local(game.camera.position).z>.58)
			assert(ui.ride_map.detail.text.begins_with(b.GUESTS[i]+" and "+b.GUESTS[j]+" wave"))
			assert(game.camera.fov>80.)
			await capture("together-arrival-%d-%d"%[host,i])
			game._process(game.bluff.duration)
			assert(s.funds==cash and s.day==day+1 and not game.moving)
			var copy = reload_game(s)
			assert(copy.juniper.guests==b.guests)
			var bad := preload("res://juniper.gd").new()
			bad.dates = b.dates
			var swapped: Array = b.guests.duplicate()
			swapped[1] = b.guests[2]
			swapped[2] = b.guests[1]
			bad.restore_guests(s,swapped)
			assert(not bad.party())
			b.read(ui,i)
			press("Visit "+b.GUESTS[i]+" and "+b.GUESTS[j])
			assert(game.camera.fov==37.)
			game.bluff.party._process(.8)
			ui.hide()
			await capture("together-%d-%d"%[host,i])
			ui.show()
		assert(b.party()==4 and b.signatures()==0)
		for key in b.KEYS: train(s,key,true)
		assert(reload_game(s).juniper.signatures()==4)
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	print("Juniper pairs tests passed")
	quit()
