extends "res://tests/wagon_budget.gd"

class RoundBolts extends "res://transfer_car.gd":
	func stake_bolts():
		for side in [-1,1]:
			for x in [-1.54,-.68,.31,1.11]:
				for y in [.785,.912]:
					part(Vector3(x,y,side*.577),Vector3(.028,.028,.018),BRASS,Vector3(PI/2,0,0),1)

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	game.desk.hide()
	game.reset_view()
	Engine.time_scale = 0.
	paused = true
	var passed := true
	var offset: float = game.PARKED-game.CAR_OFFSETS[3]
	for town in [2,1,0]:
		var old := RoundBolts.new()
		var wagon = game.TransferCar.new()
		for car in [old,wagon]:
			car.build(town,5)
			game.add_child(car)
			car.place(game.path,offset,0.,game.cars[3].transform)
			if town==2: car.greet(4.,car.position)
			car.hide()
		game.focus = wagon.transform*Vector3(0,.72,0)
		game.yaw = wagon.rotation.y+.32
		game.pitch = .49
		game.distance = 5.32
		for tier in [1,0,2]:
			game.quality = tier
			game.configure()
			game.update_view()
			var label := "build/bolts-%d-%d"%[town,tier]
			wagon.hide()
			old.show()
			var before := await measure()
			if render: assert(root.get_texture().get_image().save_png(label+"-old.png")==OK)
			old.hide()
			wagon.show()
			var after := await measure()
			if render: assert(root.get_texture().get_image().save_png(label+"-new.png")==OK)
			print(label," ",before," -> ",after)
			passed = passed and before[0]>0 and before[0]==after[0] and after[1]<before[1] and after[2]==before[2] and after[3]<=before[3]
		old.free()
		wagon.free()
	paused = false
	Engine.time_scale = 1.
	game.free()
	print("Flatcar budget passed ",passed)
	quit(0 if passed else 1)
