extends "res://tests/desk.gd"

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var s = game.service
	s.stamps = [2,2,2]
	s.level = 3
	game.build_shop(3)
	game.refresh()
	ui = game.desk
	s.book_pair(2,2)
	case_key(KEY_G,true)
	case_key(KEY_2)
	assert(ui.page=="creek_switch" and ui.switch_panel.telegram.visible)
	case_key(KEY_F)
	case_key(KEY_ESCAPE)
	assert(s.manifest==[2,2] and s.done==3)
	ui.close()
	var i := 0
	for pair in [[1,0],[1,2],[0,2],[2,1]]:
		case_key(KEY_6)
		press("Work the creek switch")
		case_key(KEY_B)
		var panel = ui.switch_panel
		for k in 2:
			for step in 3:
				if panel.pair[k]!=pair[k]: case_key([KEY_P,KEY_F][k])
		assert(panel.pair==pair)
		case_key(KEY_1 if i%2==0 else KEY_2)
		assert(panel.send.disabled)
		case_key(KEY_ENTER)
		assert(s.day==i+1 and not game.moving)
		case_key(KEY_2 if i%2==0 else KEY_1)
		assert(not panel.send.disabled)
		game._process(.55)
		await capture("ferry-wire%d"%i)
		case_key(KEY_ENTER)
		assert(s.done==7 and s.manifest==pair and not game.moving)
		var total: int = s.funds+s.quote()
		case_key(KEY_ENTER)
		assert(game.moving and game.westbound()==(i%2==0))
		assert(s.funds==total and s.ferry.dates.size()==i+1)
		game._process(30.)
		assert(not game.moving)
		i += 1
	case_key(KEY_6)
	press("Work the creek switch")
	case_key(KEY_B)
	case_key(KEY_R)
	assert(ui.switch_panel.ringing)
	assert(game.landing and game.landing.foundry==1)
	var bell = game.landing
	assert(bell.mesh==bell.close and bell.close.get_surface_count()==1)
	assert(bell.far.get_faces().size()<bell.close.get_faces().size()/4)
	assert(bell.far.get_faces().size()<=900)
	game._process(.26)
	assert(bell.hits==1)
	if render:
		# The clapper shoulder approaches the inside taper at reversal.
		var turn: Vector4 = bell.get_instance_shader_parameter("swing")
		var angle := atan2(turn.y,turn.x)-atan2(turn.w,turn.z)
		for shoulder in [Vector2(.419,.036),Vector2(.447,.044)]:
			var tip: Vector2 = shoulder.rotated(angle)
			var gap := lerpf(.129,.214,(tip.x-.33)/.12)-tip.y
			assert(gap>=0. and gap<.001)
	await capture("ferry-strike")
	game._process(4.)
	assert(game.landing.hits==8)
	game._process(1.)
	assert(not ui.switch_panel.ringing and ui.switch_panel.visible)
	assert(bell.mesh==bell.far or game.camera.position.distance_to(bell.position)<10.5)
	await capture("ferry-finished")
	case_key(KEY_R)
	case_key(KEY_ESCAPE)
	assert(not ui.switch_panel.ringing and ui.page=="creek_switch")
	await check_crossing()
	await check_stalls()
	if render:
		case_key(KEY_ESCAPE)
		ui.close()
		s.day = 100004
		s.ferry.dates = [100000,100001,100002,100003]
		case_key(KEY_6)
		press("Work the creek switch")
		case_key(KEY_B)
		await capture("ferry-long")
	case_key(KEY_ESCAPE)
	print("Ferry tests passed")
	if render:
		for k in 30: await RenderingServer.frame_post_draw
	quit()

func check_crossing():
	var panel = ui.switch_panel
	var book = ui.s.ferry.crossing
	var before := [ui.s.day,ui.s.funds,ui.s.done,ui.s.manifest.duplicate()]
	case_key(KEY_C)
	assert(panel.puzzle and panel.puzzle.sail.disabled)
	var boat = panel.puzzle.boat
	check_skiff_loads(boat,panel.puzzle)
	var stones = game.scenery.scatter
	var hull := AABB(Vector3(-.32,-.044,-.12),Vector3(.64,.20,.24))
	var swept: AABB = AABB(hull.position+boat.FAR,hull.size+boat.NEAR-boat.FAR)
	for pose in stones.poses: assert(not swept.intersects(pose*stones.home.mesh.get_aabb()))
	case_key(KEY_H)
	assert("Hen" in panel.puzzle.note.text and panel.puzzle.picked==0)
	case_key(KEY_1)
	case_key(KEY_ENTER)
	assert(not book.history and panel.puzzle.sail.disabled)
	case_key(KEY_2)
	case_key(KEY_ENTER)
	game._process(.43)
	assert(panel.puzzle.travel>0. and boat.global_position.distance_to(boat.NEAR.lerp(boat.FAR,.5))<.001)
	assert(boat.selected==["Hen"])
	if render:
		var shaft: Transform3D = boat.batches[0].get_instance_transform(boat.pole)
		assert((shaft*Vector3(0,.11/.52,0)).distance_to(boat.GRIP)<.00001)
		assert((shaft*Vector3(0,-.5,0)).z>.12)
	await capture("skiff-first")
	case_key(KEY_ESCAPE)
	assert(not panel.puzzle and not game.landing.boat.visible)
	case_key(KEY_ESCAPE)
	ui.close()
	case_key(KEY_G,true)
	case_key(KEY_1+ui.notes.stories.rows(ui).find_custom(func(row): return row[3]=="boat"))
	panel = ui.switch_panel
	assert(panel.puzzle and panel.puzzle.book==book and book.far==2 and book.returning())
	var undo := InputEventKey.new()
	undo.keycode = KEY_Z
	undo.pressed = true
	undo.ctrl_pressed = true
	game._unhandled_input(undo)
	assert(not book.history)
	for trips in [[2,0,1,2,4,0,2],[10,0,1,2,20,8,10],[1,0,6,1,9,1,17,1,33]]:
		await capture("skiff-pick%d"%book.chapter)
		for load in trips:
			for i in 6:
				if load&(1<<i): case_key(KEY_1+i)
			assert(not panel.puzzle.sail.disabled)
			case_key(KEY_ENTER)
			if book.history.size()==3:
				game._process(.42)
				await capture("skiff-%d"%book.chapter)
			game._process(1.)
		assert(book.won() and book.best[book.chapter]==trips)
		if book.chapter<2: case_key(KEY_ENTER)
	await capture("skiff-earned")
	case_key(KEY_ESCAPE)
	assert(game.landing.boat.visible and not panel.puzzle)
	assert(boat.selected.is_empty())
	assert(before==[ui.s.day,ui.s.funds,ui.s.done,ui.s.manifest])

func check_skiff_loads(boat,board):
	var cases := 0
	var keys := {}
	for k in board.book.LOADS.size():
		var options: Array = board.book.LOADS[k]
		for mask in range(1,1<<options.size()):
			if board.book.count(mask)>(1 if k==0 else 2): continue
			var names := []
			var used: Array = boat.empty.duplicate()
			for j in options.size():
				if not mask&(1<<j): continue
				var kind: String = options[j]
				var recipe: Array = boat.loads.fetch(kind)
				var bottom := 1.
				for shape in 3:
					used[shape] += recipe[shape].size()
					assert(used[shape]<=boat.batches[shape].instance_count)
					for item in recipe[shape]:
						var bounds: AABB = item[0]*AABB(-Vector3.ONE*.5,Vector3.ONE)
						assert(maxf(absf(bounds.position.x),absf(bounds.end.x))<boat.PITCH*.5)
						assert(maxf(absf(bounds.position.z),absf(bounds.end.z))<.075)
						bottom = minf(bottom,bounds.position.y)
				assert(absf(bottom)<.00001)
				keys[kind] = true
				names.append(kind)
			boat.cargo(names)
			for shape in 3: assert(boat.batches[shape].visible_instance_count==used[shape])
			cases += 1
	assert(keys.size()==14 and cases==39)
	boat.cargo([])
	for shape in 3: assert(boat.batches[shape].visible_instance_count==boat.empty[shape])

func check_stalls():
	var s = ui.s
	var market = s.ferry.market
	for pair in [[0,1],[1,0],[0,2],[2,1],[1,2],[2,0]]:
		if market.slips.is_empty():
			case_key(KEY_ESCAPE)
			ui.close()
			case_key(KEY_G,true)
			case_key(KEY_1+ui.notes.stories.rows(ui).find_custom(func(row): return row[3]=="market"))
		else: case_key(KEY_D)
		var board = ui.switch_panel.puzzle
		assert(board.book==market)
		assert(not board.listen)
		case_key(KEY_L)
		assert(not board.song)
		if market.slips.size()==1:
			case_key(KEY_1)
			assert(board.page==0 and board.boat.selected==["Hen","Roses"])
			case_key(KEY_ENTER)
			assert(board.page==-1)
		if market.slips.size()==3:
			while board.pair[1]!=0: case_key(KEY_F)
			assert(board.sail.disabled and "cut off" in board.note.text)
			await capture("stalls-cut")
		for k in 2:
			for step in 3:
				if board.pair[k]!=pair[k]: case_key([KEY_P,KEY_F][k])
		assert(not board.sail.disabled and board.boat.selected==market.cargo(pair))
		await capture("stalls%d"%market.slips.size())
		var day: int = s.day
		case_key(KEY_ENTER)
		assert(not game.moving and s.manifest==pair and s.done==7)
		var total: int = s.funds+s.quote()
		case_key(KEY_ENTER)
		assert(game.moving and market.slips.back()==[day]+pair)
		assert(s.funds==total and not market.signing)
		game._process(40.)
		assert(not game.moving)
		ui.work_switch()
		case_key(KEY_B)
	assert(game.landing.boat.selected==["Hen","Roses"])
	case_key(KEY_D)
	var page = ui.switch_panel.puzzle
	assert(page.page==5)
	await capture("stalls-done")
	for i in 6:
		case_key(KEY_ENTER)
		assert(page.page==i and page.boat.selected==market.cargo(market.slips[i].slice(1)))
		await capture("stalls-slip%d"%i)
	var receipts: Array = market.slips.duplicate(true)
	var player = game.porch_music
	var level: int = player.level
	player.level = 0
	case_key(KEY_L)
	assert(not page.song and page.listen.disabled)
	player.level = 1
	page.refresh()
	case_key(KEY_L)
	assert(player.playing and player.stream==page.song.tune)
	assert(page.song.order==[1,3,2,7,5,6,0])
	await create_timer(.12).timeout
	game._process(.12)
	assert(page.bar==0 and page.page==0)
	for i in 6:
		var slip: Array = market.slips[i]
		page.perform(i*3.)
		assert(page.page==i and page.boat.selected==market.cargo(slip.slice(1)))
		assert(market.RIDERS[slip[1]] in page.note.text)
		page.perform(i*3.+1.5)
		assert(market.RIDERS[slip[2]] in page.note.text)
		assert(page.boat.global_position.distance_to(page.boat.NEAR.lerp(page.boat.FAR,.5))<.01)
		if i==1: await capture("stalls-duet")
	page.perform(19.6)
	assert("All three" in page.note.text and page.boat.global_position==page.boat.NEAR)
	page.perform(21.)
	assert(not player.playing and not page.song and player.stream==player.porch)
	case_key(KEY_L)
	await create_timer(.12).timeout
	case_key(KEY_4)
	assert(not player.playing and not page.song and page.page==3)
	case_key(KEY_L)
	await create_timer(.12).timeout
	case_key(KEY_M)
	assert(not page.song and not player.playing and page.listen.disabled)
	case_key(KEY_M)
	assert(not page.listen.disabled)
	case_key(KEY_L)
	await create_timer(.12).timeout
	assert(page.song and market.slips==receipts)
	player.level = level
	case_key(KEY_ESCAPE)
	assert(not player.playing and player.stream==player.porch)
	assert(game.landing.boat.selected==["Hen","Roses"])
	case_key(KEY_C)
	case_key(KEY_ESCAPE)
	assert(game.landing.boat.selected==["Hen","Roses"])
	for i in 7:
		market.display(game.landing.boat,s.day+i)
		assert(game.landing.boat.selected==market.cargo(market.slips[i%6].slice(1)))
