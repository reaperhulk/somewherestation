extends "res://tests/desk.gd"

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	for key in [5,6,1,5,6,1]:
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()>0)
		s.improve()
	game.build_shop(3)
	var book = s.mailbag
	book.restore_call(s,[1,2,3,0])
	assert(book.motif.is_empty())
	for step in 4:
		if step==1:
			case_key(KEY_V,true)
			assert(ui.page=="canyon_letter" and ui.canyon_slot==0)
			await capture("return-reply")
			for bad in [[1,2,3],[4,2,1,0],[-1,0,0,0],[0,0,"G",0]]:
				book.restore_call(s,bad)
				assert(book.motif.is_empty())
			press("Write an arrival call")
			case_key(KEY_4)
			case_key(KEY_ESCAPE)
			assert(not game.site_work and book.motif.is_empty())
			press("Write an arrival call")
			var panel = game.site_work
			panel.set_process(false)
			var tap := InputEventMouseButton.new()
			tap.button_index = MOUSE_BUTTON_LEFT
			tap.pressed = true
			tap.position = game.camera.unproject_position(panel.Frame.AT+Vector3(.4875,.703,0))
			assert(root.get_visible_rect().has_point(tap.position))
			game._unhandled_input(tap)
			case_key(KEY_3)
			case_key(KEY_2)
			case_key(KEY_1)
			assert(panel.pattern==[3,2,1,0])
			case_key(KEY_LEFT)
			panel._process(.03)
			await capture("return-call")
			case_key(KEY_SPACE)
			assert(game.porch_music.stream==panel.preview and game.porch_music.playing)
			assert(is_equal_approx(panel.preview.get_length(),2.))
			case_key(KEY_ENTER)
			assert(book.motif==[3,2,1,0] and not game.site_work and not game.porch_music.playing)
			var path := "user://ring-%d.cfg"%OS.get_process_id()
			assert(s.save_game(path,1)==OK)
			var restored = preload("res://service.gd").new()
			assert(restored.try_restore(path)==1 and restored.mailbag.motif==book.motif)
			assert(restored.mailbag.recent(restored)==0)
			assert(restored.book_pair(1,2))
			restored.mailbag.drive_reply({"s":restored},0)
			assert(restored.manifest==[1,2] and restored.done==3)
			DirAccess.remove_absolute(path)
			press("Drive for the reply")
			assert(game.driver and game.driver.selected==2)
			game._process(.71)
			assert(game.driver.crane and game.driver.crane.slots.has(0))
			case_key(KEY_ESCAPE)
		else:
			var key: int = book.key(0)
			assert(s.book_pair(key/3,key%3) and s.serve(2))
			book.selected = 0
			game.refresh()
			game.run_mail()
		assert(game.moving)
		game._process(45.)
		assert(not game.moving)
		if step>0:
			assert(game.porch_music.stream is AudioStreamWAV)
			assert(game.porch_music.stream.data==book.bells(book.motif).data)
		if step==1:
			assert(book.dates[0].size()==1)
			assert(s.book_pair(0,2) and s.serve(2))
			book.selected = 0
			game.refresh()
			game.run_mail()
			game._process(45.)
		assert(book.dates[0].size()==step+1)
	case_key(KEY_V,true)
	assert(ui.page=="canyon_letter")
	await capture("return-finale")
	press("Watch at the depot")
	assert(game.letter_band.visible and game.letter_band.mask==1)
	var arrangement = game.porch_music.stream
	assert(arrangement.stream_count==2)
	var reply = arrangement.get_sync_stream(1)
	assert(is_equal_approx(reply.get_length(),16.))
	var signal_bytes: PackedByteArray = book.bells(book.motif).data
	for i in 8:
		var piece = reply.data.slice(i*signal_bytes.size(),(i+1)*signal_bytes.size())
		if i in [0,4,7]: assert(piece==signal_bytes)
		else: assert(piece.count(0)==piece.size())
	await capture("return-performance")
	case_key(KEY_V,true)
	press("Edit arrival bells")
	assert(not game.porch_music.playing)
	case_key(KEY_R)
	assert(not game.site_work and book.motif.is_empty())
	game.free()
	# Let the dummy mixer release the stopped synchronized streams before exit.
	await create_timer(.35).timeout
	await process_frame
	print("Return call tests passed")
	quit()
