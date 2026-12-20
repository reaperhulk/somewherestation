extends SceneTree

# Capture both banks and count visible and shadow draws and primitives.
func _init(): call_deferred("run")

func run():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.desk.controls.hide()
	paused = true
	Engine.time_scale = 0.
	var args := OS.get_cmdline_user_args()
	var tag := args[1] if args.size()>1 else "jacket"
	for tier in [1,0,2]:
		game.quality = tier
		game.configure()
		for shot in ["side","wash","pump","far","cover","valley"]:
			game.reset_view()
			game.pitch = .08
			game.yaw = game.cars[0].rotation.y-.19
			game.distance = 2.96
			game.focus = game.cars[0].transform*Vector3(-.54,1.2,.33)
			if shot=="wash": game.rods_view(4)
			if shot=="pump": game.rods_view(3)
			if shot=="far":
				game.rods_view(4)
				game.yaw = -PI+.25
				game.pitch = .21
				game.distance = 2.86
			if shot=="cover":
				game.focus = Vector3(-4.67,1.36,4.07)
				game.distance = 12.7
				game.pitch = .245
				game.yaw = -.54
			if shot=="valley": game.reset_view()
			game.update_view()
			for n in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier," ",row)
			assert(root.get_texture().get_image().save_png("build/"+tag+"-"+shot+str(tier)+".png")==OK)
	quit()
