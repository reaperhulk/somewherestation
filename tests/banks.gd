extends "res://tests/west_budget.gd"

func run():
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or "--integration" not in args:
		quit(1)
		return
	var g = preload("res://station.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.service.stamps = [2,2,2]
	g.service.level = 3
	g.service.day = 5
	g.service.ferry.restore(g.service,[1,1,2,3,4])
	g.build_shop(3)
	g.refresh()
	g.desk.controls.hide()
	Engine.time_scale = 0.
	paused = true
	for tier in [1,0,2]:
		g.quality = tier
		g.configure()
		for shot in ["landing","bend","water","bridge"]:
			g.reset_view()
			match shot:
				"landing":
					g.focus = g.landing.position+Vector3.DOWN*.29
					g.distance = 2.85
					g.yaw = -.53
					g.pitch = .138
				"bend":
					g.focus = g.landing.position+Vector3.DOWN*.29
					g.distance = 5.2
					g.pitch = .54
					g.yaw = .26
				"water":
					g.focus = Vector3(-9.1,-1.,.9)
					g.distance = 4.8
					g.pitch = .71
					g.yaw = -.44
				"bridge":
					g.bridge_view()
					g.cycle_bridge()
			g.update_view()
			var row := await sample()
			print(shot,tier," ",row[0]," ",row[1])
			assert(row[2].save_png("build/bank-"+shot+str(tier)+".png")==OK)
	quit()
