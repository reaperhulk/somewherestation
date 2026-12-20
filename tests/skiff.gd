extends SceneTree

func _init(): call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var s = game.service
	s.stamps = [2,2,2]
	s.level = 3
	s.day = 5
	s.ferry.restore(s,[1,1,2,3,4])
	game.build_shop(3)
	game.refresh()
	game.desk.work_switch()
	var panel = game.desk.switch_panel
	panel.toggle_wire()
	panel.crossing()
	var board = panel.puzzle
	var book = s.ferry.crossing
	if "--film" in OS.get_cmdline_user_args():
		game.record_train = true
		book.restart(2)
		board.refresh()
		for i in 146:
			match i:
				7,62,99: board.toggle(0)
				15: board.toggle(3)
				105: board.toggle(5)
				30,72,111: board.cross()
			game._process(1./24.)
			await RenderingServer.frame_post_draw
		assert(book.history==[9,1,33])
		game.record_train = false
		for k in 10: await RenderingServer.frame_post_draw
		print("Skiff film finished")
		quit()
		return
	for tier in [1,0,2]:
		game.quality = tier
		game.configure()
		for shot in [[0,0],[0,2],[1,3],[2,9],[0,1],[0,4],[1,12],[1,16],[2,6],[2,48]]:
			if tier!=1 and shot[1] not in [0,2,3,9]: continue
			book.restart(shot[0])
			board.picked = shot[1]
			board.refresh()
			for k in 3: await RenderingServer.frame_post_draw
			var key := "load%d-%d-%d"%[tier,shot[0],shot[1]]
			var stats := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					stats.append(root.get_render_info(pass_type,metric))
			print(key," ",stats)
			assert(root.get_texture().get_image().save_png("build/"+key+".png")==OK)
	quit()
