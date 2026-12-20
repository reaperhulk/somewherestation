extends SceneTree

# Movie Maker at 16 fps. Use exact score time for the camera and boat
# so mixer buffer size cannot move a receipt turn into the next bar.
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
	s.day = 11
	s.ferry.restore(s,[1,1,2,3,4])
	var book = s.ferry.crossing
	for i in 3:
		book.restart(i)
		while not book.won(): assert(book.row(book.hint()))
	s.ferry.market.restore(s,[[5,0,1],[6,1,0],[7,0,2],[8,2,1],[9,1,2],[10,2,0]])
	game.build_shop(3)
	game.refresh()
	game.desk.work_switch()
	var panel = game.desk.switch_panel
	panel.toggle_wire()
	panel.market_day()
	var board = panel.puzzle
	game.porch_music.level = 2
	board.play_song()
	assert(board.song and board.song.tune.get_length()==21.)
	for frame in 336:
		board.perform(frame/16.)
		await RenderingServer.frame_post_draw
		if frame%48==23:
			assert(root.get_texture().get_image().save_png("build/waltz%d.png"%(frame/48))==OK)
			print("Waltz ",frame," ",board.note.text)
	board.stop_song()
	for k in 9: await RenderingServer.frame_post_draw
	print("Market film finished")
	quit()
