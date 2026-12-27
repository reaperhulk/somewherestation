extends "res://tests/sister_towns.gd"

func measure(board,tier: int,far: bool):
	var counts := []
	for active in [false,true]:
		board.visible = active
		for i in 3: await RenderingServer.frame_post_draw
		counts.append(Vector2i(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)))
	print("Coach board tier ",tier," far ",far," draws and primitives ",counts," delta ",counts[1]-counts[0])

func run():
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	assert(not game.sister_board)
	for line in range(3,6):
		var s := Service.new()
		var key: int = s.council.KEYS[line]
		for ticket in [0,4,8,key,key%3*3+key/3]:
			assert(s.book_pair(ticket/3,ticket%3) and s.serve(2) and s.dispatch()>0)
		game.service = s
		ui.s = s
		game.refresh()
		var board = game.sister_board
		assert(board and board.line==line and board.get_parent()==game.cars[2])
		assert(not board.gilded and board.mesh.get_surface_count()==1)
		assert(board.mesh.get_faces().size()==56*3)
		var first = board.mesh
		game.refresh()
		assert(board.mesh==first)
		ui.open("town_plans")
		press("♥    View")
		assert(not ui.page)
		await capture("sister-enamel-%d"%line)
		await process_frame
		assert(root.get_visible_rect().encloses(ui.menu.get_global_rect()))
		if line==5:
			assert(s.council.found(s,1))
			s.council.winter.sister_line = line
			game.refresh()
			assert("Winter crew hired" in ui.instruction.text)
			assert(board.gilded and board.mesh!=first and board.mesh.get_faces().size()==96*3)
			ui.open("views")
			await process_frame
			await process_frame
			assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
			press("♥    Coach nameboard")
			await capture("sister-stars")
			await process_frame
			assert(root.get_visible_rect().encloses(ui.menu.get_global_rect()))
			if render and "--measure" in OS.get_cmdline_user_args():
				for tier in 3:
					game.quality = tier
					game.configure()
					game.sister_view()
					await measure(board,tier,false)
					game.reset_view()
					game.update_view()
					await measure(board,tier,true)
	game.service = Service.new()
	ui.s = game.service
	game.refresh()
	assert(not game.sister_board)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Sister board tests passed")
	quit()
