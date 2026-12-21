extends "res://tests/desk.gd"

const Service = preload("res://service.gd")

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	for trip in 9:
		var town := trip%3
		assert(s.book_pair(town,town) and s.serve(2))
		assert(preload("res://tests/lamp_routes.gd").send(s)>0)
		assert(s.seats.choose(s,s.seats.aboard,trip%2))
		s.improve()
	assert(s.level==4 and s.charter.invite(s,6))
	var c = s.charter
	assert(not c.fit_shard(s,1,0))
	c.restore_shards(s,[1,2,3,4,5,6,7,8,9])
	assert(c.shards.count(0)==9)
	game.build_shop(4)
	s.celebrated = true
	c.tales.printed = (1<<27)-1
	c.restore_shards(s,[63,64,-2,null,false,0.,-1,"0",[]])
	assert(c.shards.count(0)==9)
	game.refresh()
	var slot := "user://potter-%d.cfg"%OS.get_process_id()
	var saved := [s.day,s.funds,s.register.entries.duplicate(true)]
	for pick in 2:
		c.tiles = 0
		s.seats.choices.fill(pick)
		for writer in [1,4,8,3,2,6,7,0,5]:
			ui.show_postscripts(c.tales.issues(writer)[0])
			if not pick and writer==1: await capture("potter-letter")
			press("Mend the tile")
			var board = ui.mending
			assert(board.writer==writer and board.glaze==pick and board.mask==0)
			for i in 6:
				assert(board.inside(board.ORIGIN+board.center(i))==i)
				assert(Geometry2D.triangulate_polygon(board.shapes[i]).size()>0)
			if not pick and writer==1: await capture("potter-tray")
			var k: int = board.order[0]
			case_key(KEY_1)
			case_key(KEY_A+(k+1)%6)
			assert(board.mask==0)
			case_key(KEY_A+k)
			assert(board.mask==1<<k and not c.fit_shard(s,writer,k))
			assert(s.save_game(slot,1)==OK)
			var copy = Service.new()
			assert(copy.restore(slot)==1 and copy.charter.shards==c.shards)
			assert(copy.charter.invite(copy,writer) and copy.charter.set_tile())
			assert(copy.charter.shards[writer]==0 and not copy.charter.can_mend(copy,writer))
			case_key(KEY_ESCAPE)
			assert(ui.page=="postscripts")
			press("Resume the tile")
			board = ui.mending
			assert(board.mask==1<<k)
			var button := InputEventMouseButton.new()
			button.button_index = MOUSE_BUTTON_LEFT
			button.pressed = true
			button.position = board.tray(1)
			board._gui_input(button)
			assert(board.dragging and board.selected==board.order[1])
			button.pressed = false
			button.position = board.ORIGIN+board.center(board.selected)
			board._gui_input(button)
			assert(not board.dragging and board.mask==(1<<k | 1<<board.order[1]))
			case_key(KEY_H)
			if not pick and writer==1: await capture("potter-mending")
			for j in range(3,6):
				case_key(KEY_1+j)
				case_key(KEY_A+board.order[j])
			assert(board.mask==63 and c.shards[writer]==0 and not c.can_mend(s,writer))
			assert(game.scenery.tiles.mask==c.tiles and c.tiles & (1<<writer))
			if pick and writer==8: await capture("potter-glaze")
			press("See the tile")
			assert(ui.page=="" and ui.guide.selected==writer and game.focus==game.Tiles.FOCUS)
			if not pick and writer==1: await capture("potter-first")
			if writer==1:
				ui.show_postscripts(c.tales.issues(writer)[0])
				press("See the tile")
				assert(ui.guide.selected==writer)
			case_key(KEY_ENTER)
			assert(ui.page=="tile")
			case_key(KEY_ESCAPE)
		assert(c.tiles==511 and c.lamp_guest==6 and not c.day_off(s).is_empty())
		assert(s.save_game(slot,1)==OK)
		var restored = Service.new()
		assert(restored.restore(slot)==1 and restored.charter.tiles==511)
		await capture("potter-window"+str(pick))
	# Keep the whole row between the case and the oak counter lip.
	assert(game.Tiles.FOCUS.y-.07>=game.PinCase.FOCUS.y+.181-.00001)
	assert(game.PinCase.FOCUS.y-.181>.34 and game.Tiles.FOCUS.y+.07<.858)
	for i in 9: s.letters.dates[i] = i+1
	game.refresh()
	for kind in 2:
		if kind: game.pin_view()
		else: game.tile_view()
		for i in 9: assert(ui.guide.slot(ui.guide.hook(i))==i)
		await capture("potter-pins" if kind else "potter-together")
	assert(saved==[s.day,s.funds,s.register.entries])
	DirAccess.remove_absolute(slot)
	print("Potter tests passed")
	quit()
