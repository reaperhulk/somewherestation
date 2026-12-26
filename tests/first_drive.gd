extends "res://tests/desk.gd"

func run():
	if not "--integration" in OS.get_cmdline_user_args():
		quit(1)
		return
	var slot := "user://first-drive-%d.cfg"%OS.get_process_id()
	for run_index in 6:
		var path := 1 if run_index==5 else run_index
		game = preload("res://station.tscn").instantiate()
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		var s = ui.s
		ui.cover.show_cover()
		assert(not game.persist and root.gui_get_focus_owner()==ui.cover.drive_button)
		if path==4:
			ui.cover.start_button.pressed.emit()
			for pair in [[1,0],[0,1]]:
				ui.reserve(0,pair[0])
				ui.reserve(1,pair[1])
				ui.choose(2)
				ui.choose(3)
				game._process(14.1)
				assert(game.survey and game.survey_staffed==(pair[0]==0))
			game.free()
			await process_frame
			continue
		if path==0: await capture("first-drive-title")
		ui.cover.drive_button.pressed.emit()
		var cab = game.driver
		assert(game.moving and cab.guided and s.day==2)
		var step: float = [.016,.05,.2,.04][path]
		if run_index==5: case_key(KEY_F,true)
		case_key(KEY_V)
		assert(not cab.scouting)
		case_key(KEY_SPACE)
		case_key(KEY_2)
		for i in 1600:
			game._process(step)
			if cab.lesson_hold: break
		assert(cab.lesson_hold and cab.flags.calls.size()==2)
		var pos: float = cab.metres
		game._process(6.)
		assert(cab.metres==pos)
		assert(cab.flags.hand and cab.flags.hand_phase>0. and cab.pass_button.icon and cab.buttons.get_child(2).icon)
		if path==0: await capture("first-drive-choice")
		if path==0 and render and (not selected or selected.has("first-drive-choice")):
			assert(root.get_visible_rect().encloses(cab.get_global_rect()))
			var hand = cab.flags.hand
			assert(hand.get_child_count()<=4)
			for point in [Vector3.ZERO,Vector3.UP,Vector3(-.205,1.29,.139)]:
				var pixel: Vector2 = game.camera.unproject_position(hand.to_global(point))
				assert(pixel.y>0. and pixel.y<cab.get_global_rect().position.y)
			# Verify that terrain does not hide the hand’s teal jacket.
			var image := root.get_texture().get_image()
			var center: Vector2 = game.camera.unproject_position(hand.to_global(Vector3(0,.57,.115)))
			var teal := 0
			for y in range(-14,15):
				for x in range(-18,19):
					var pixel := image.get_pixelv(Vector2i(center)+Vector2i(x,y))
					if pixel.g>pixel.r+.045 and pixel.b>pixel.r+.035: teal += 1
			print("Survey coat ",teal," pixels at ",center)
			assert(teal>60)
		assert(game.coach_shot<0 and cab.lookout.visible)
		if path==0:
			cab.lookout.pressed.emit()
			assert(cab.scouting and cab.flags.bounce.visible)
			assert(not cab.pass_button.icon and not cab.buttons.get_child(2).icon)
			game._process(5.)
			assert(cab.metres==pos and s.stamps==[0,0,0])
			assert(cab.flags.phase>0.)
			var frame := root.get_visible_rect()
			frame.size.y = cab.get_global_rect().position.y
			for node in [cab.flags.guest,cab.flags.posts[1][0],cab.flags.posts[1][1]]:
				assert(frame.has_point(game.camera.unproject_position(node.global_position)))
			await capture("first-drive-lookout")
			case_key(KEY_V)
			assert(not cab.scouting and not cab.flags.bounce.visible)
		if path==3:
			case_key(KEY_V)
			case_key(KEY_ESCAPE)
			assert(not game.driver)
		else:
			if run_index==5:
				case_key(KEY_V)
				cab.buttons.get_child(2).pressed.emit()
				assert(cab.signalled and not cab.scouting and not cab.lesson_hold)
			elif path>0:
				case_key(KEY_2)
				for i in 500:
					game._process(step)
					if cab.lesson_hold: break
				assert(cab.lesson_hold and cab.flags.calls.size()==1)
			if path==2: cab.pass_button.pressed.emit()
			else:
				if path==0 and render:
					var click := InputEventMouseButton.new()
					click.pressed = true
					click.button_index = MOUSE_BUTTON_LEFT
					click.position = game.camera.unproject_position(cab.flags.hand.to_global(Vector3.UP*.58))
					cab.handle(click)
					assert(not cab.lesson_hold)
				elif path==0: case_key(KEY_SPACE)
				elif run_index!=5: cab.buttons.get_child(2).pressed.emit()
				for i in 500:
					game._process(step)
					if cab.flags.transfer>=0: break
				assert(cab.flags.transfer==path*3 and s.stamps[path]==1 and not cab.pass_button.disabled)
				case_key(KEY_UP)
			for i in 2400:
				game._process(step)
				if cab.lesson_hold: break
			assert(cab.lesson_hold and not cab.flags.calls)
			case_key(KEY_SPACE)
		for i in 2000:
			game._process(step)
			if not game.moving: break
		assert(not game.moving and not game.driver and s.ready_to_build())
		assert(s.register.entries[0].charges.get("Smooth stop",0)==(0 if path==3 else 4))
		assert(s.charter.waiting()==(1 if path<2 else 2))
		if path==0: await capture("first-drive-road")
		if path==1: await capture("first-drive-corral")
		if path<2:
			assert(ui.site_button.is_visible_in_tree())
			case_key(KEY_V,true)
			assert(game.site_work and game.site_work.pick==0)
			assert(game.site_work.get_global_rect().position.y>root.get_visible_rect().size.y*.7)
			await capture("fit-bell" if path==0 else "fit-ben")
			case_key(KEY_RIGHT)
			assert(game.site_work.pick==1 and s.tags.choices[path*3]<0)
			await capture("fit-muslin" if path==0 else "fit-welcome")
			case_key(KEY_ESCAPE)
			assert(not game.site_work and s.tags.choices[path*3]<0)
			if run_index!=5:
				ui.site_button.pressed.emit()
				if path: case_key(KEY_2)
				case_key(KEY_ENTER)
				assert(not game.site_work and s.tags.choices[path*3]==path and ui.site_button.visible)
				var site = game.survey if path==0 else game.cottonwood.plots
				assert(site.has_node("FreightTag"))
				game.refresh()
				assert(site.has_node("FreightTag"))
		assert(s.save_game(slot,1)==OK)
		var saved = preload("res://service.gd").new()
		assert(saved.try_restore(slot)==1 and saved.stamps==s.stamps and saved.funds==s.funds and saved.tags.choices==s.tags.choices)
		if run_index<2:
			game.free()
			game = preload("res://station.tscn").instantiate()
			game.service = saved
			root.add_child(game)
			game.set_process(false)
			ui = game.desk
			game.refresh()
			var loaded = game.survey if path==0 else game.cottonwood.plots
			assert(loaded.has_node("FreightTag") and ui.site_button.visible)
			var check = preload("res://service.gd").new()
			assert(check.try_restore(slot)==1)
			await rehearsal(path,slot,check)
		game.free()
		await process_frame
	print("First drive tests passed")
	quit()

func rehearsal(path: int, slot: String, saved):
	var s = ui.s
	var key := 5 if path==0 else 6
	assert(ui.BandTrain.offer(saved)==key and not ui.actions[3].disabled)
	saved.select(1,0)
	assert(ui.BandTrain.offer(saved)<0)
	if path==1:
		game.act(4)
		assert(s.level==1 and not ui.actions[3].disabled)
		ui.actions[3].pressed.emit()
	else: case_key(KEY_4)
	var cab = game.driver
	assert(cab and cab.rehearsal and cab.flags.calls.size()==1 and s.stamps==[1,1,0])
	assert(cab.flags.calls[0].town==2)
	var retry = preload("res://service.gd").new()
	assert(s.save_game(slot,1)==OK and retry.try_restore(slot)==1)
	assert(ui.BandTrain.offer(retry)==8)
	assert(retry.book_pair(2,2) and retry.serve(2) and retry.dispatch()>0)
	assert(ui.BandTrain.offer(retry)==9)
	if path==1:
		case_key(KEY_2)
		assert(cab.assist)
		cab.pass_button.pressed.emit()
		assert(not cab.assist)
		cab.pass_button.pressed.emit()
	for i in 1200:
		game._process(.032)
		if path==0 and "Space now" in cab.label.text:
			await capture("band-train")
			case_key(KEY_SPACE)
		if cab.flags.transfer>=0: break
	assert(cab.flags.transfer==6 and s.stamps==[1,1,1])
	case_key(KEY_UP)
	for i in 1400:
		game._process(.032)
		if not game.moving: break
		if game.driver and "Brake now" in cab.label.text: case_key(KEY_SPACE)
	assert(not game.moving and game.bend_stop.stage==1)
	assert(s.save_game(slot,1)==OK and retry.try_restore(slot)==1 and ui.BandTrain.offer(retry)==9)
	if path==0:
		await capture("band-invitation")
		game.muted = true
		ui.update()
		assert("Visit" in ui.actions[3].text)
		case_key(KEY_4)
		assert(ui.page=="bend" and not game.conductor)
		ui.close()
		game.muted = false
		ui.update()
	case_key(KEY_4)
	assert(game.conductor)
	var town = game.bend_stop.town
	assert(town.horns.multimesh.instance_count==3)
	var ensemble: Vector3 = game.focus
	game.conductor.cue(.26)
	assert(town.fingering==[0,5,0])
	for i in 3:
		case_key(KEY_V)
		assert(game.focus!=ensemble)
		if path==0: await capture(["brass-center","brass-left","brass-right"][i])
	case_key(KEY_V)
	assert(game.focus==ensemble and game.conductor.next==0)
	game.conductor.cue(.76)
	assert(town.fingering==[0,2,0])
	for i in 3:
		var pivot: Vector3 = town.players_at[i]
		var basis := Basis(Vector3.RIGHT,town.angles[i])
		# The headless dummy renderer does not retain MultiMesh transforms.
		if DisplayServer.get_name()!="headless":
			var horn: Transform3D = town.horns.multimesh.get_instance_transform(i)
			assert((horn*town.Cornet.MOUTH).distance_to(pivot)<.0001)
			assert(horn.basis.is_equal_approx(basis))
		for arm in town.elbows[i]:
			var wrist: Vector3 = basis*(arm[1]-pivot)+pivot
			var elbow: Vector3 = town.joint(arm[0],wrist,arm[2])
			if DisplayServer.get_name()!="headless":
				assert(elbow.distance_to(town.batches[2].get_instance_transform(arm[5]).origin)<.0001)
			assert(absf(elbow.distance_to(arm[0])-.215)<.0001)
			assert(absf(elbow.distance_to(wrist)-.215)<.0001)
	for bar in 8:
		case_key(KEY_1+bar%3)
		game.conductor.cue(3.*bar+1.6)
		if bar<3 and path==0:
			game.conductor.cue(3.*bar+1.8)
			for step in [2,1,3][bar]: case_key(KEY_V)
			await capture("cornet-"+str(bar))
			for step in 4-game.conductor.view: case_key(KEY_V)
		if bar==3 and path==0: await capture("band-reply")
	game.conductor.finish()
	assert(s.concert==[0,1,2,0,1,2,0,1] and ui.BandTrain.offer(s)==ui.BandTrain.TOUR)
	if path==0:
		await capture("band-tour")
		case_key(KEY_2)
	else:
		case_key(KEY_ESCAPE)
		assert(ui.page=="bend")
		ui.close()
		case_key(KEY_4)
		assert(ui.page=="guest_music")
		for row in ui.sheet.get_children():
			if row is HBoxContainer and row.get_child_count()==2 and "Drive to invite" in row.get_child(1).text:
				row.get_child(1).pressed.emit()
				break
	assert(game.driver.invite_button)
	await guest_song(path)
	for leg in (1 if path==0 else 2):
		assert(game.driver and game.bend_stop.active)
		assert(s.exchange.dates[path*2+leg]==s.day-1)
		for frame in 1200:
			game._process(.04)
			if not game.moving: break
			if game.driver and "Brake now" in game.driver.label.text: case_key(KEY_SPACE)
		assert(not game.moving)
		assert(s.save_game(slot,1)==OK and retry.try_restore(slot)==1)
		assert(retry.exchange.dates==s.exchange.dates)
		if not path:
			assert(retry.exchange.dates[0]==retry.exchange.dates[1])
		elif leg==0:
			assert(ui.BandTrain.offer(retry)==ui.BandTrain.HARMONICA+path)
			case_key(KEY_4)
	assert(game.bend_stop.guests==1<<path and ui.BandTrain.offer(s)==ui.BandTrain.GUEST)
	case_key(KEY_4)
	assert(game.conductor.guests[path])
	# Let the dummy mixer consume the last synchronized start and stop.
	await create_timer(.15).timeout
	if path==1:
		await capture("band-guest")
		case_key(KEY_ESCAPE)
		assert(ui.page=="bend")
	else:
		game.conductor.finish()
		await capture("echo-tour")
		case_key(KEY_3)
		assert(game.driver and game.driver.invite_button and s.exchange.invitation(s)==1)
		game.muted = true
		case_key(KEY_2)
		var song = game.driver.echo
		for section in 2:
			for j in 60: game._process(.06)
			for note in song.phrase: case_key(KEY_1+note)
		assert(song.won and s.exchange.lineup()==3)
		game.muted = false
		case_key(KEY_SPACE)
		case_key(KEY_ESCAPE)
		game._process(40.)
		assert(not game.moving and s.save_game(slot,1)==OK)
		assert(retry.try_restore(slot)==1 and retry.exchange.lineup()==3)
		assert(ui.BandTrain.offer(retry)==ui.BandTrain.GUEST)
		case_key(KEY_4)
		assert(game.conductor and game.conductor.guests[1])
		game.conductor.finish()
		assert(not game.conductor.buttons[2].visible)
		await capture("echo-encore")
		var cash: int = s.funds
		case_key(KEY_2)
		assert(game.works and ui.page=="creek_works" and s.funds==cash)
		await capture("echo-trestle")
		case_key(KEY_ESCAPE)
		assert(not game.works and s.funds==cash)
	await create_timer(.15).timeout

func guest_song(path: int):
	var s = ui.s
	var cab = game.driver
	game._process(.3)
	var at: float = cab.metres
	var cash: int = s.funds
	var day: int = s.day
	if not path: await capture("echo-drive")
	case_key(KEY_2)
	var song = cab.echo
	assert(song and song.calling and song.guest==path)
	game._process(.37)
	assert(cab.metres==at and song.beat==1)
	case_key(KEY_1)
	assert(not song.replies)
	if path:
		await capture("echo-flute")
		case_key(KEY_ESCAPE)
		assert(not cab.echo and not s.exchange.ready(path) and not game.porch_music.stream_paused)
		return
	for i in 2:
		for frame in 100:
			game._process(.05)
			if not song.calling: break
		assert(not song.calling and song.phrase==s.concert.slice(4*i,4*i+3+i))
		if i==0:
			case_key(KEY_3)
			assert(song.missed and not song.replies)
			case_key(KEY_SPACE)
			for frame in 55: game._process(.05)
			assert(not song.calling)
		for j in song.phrase.size():
			var note: int = song.phrase[j]
			if i==0: case_key(KEY_1+note)
			else: song.pads[note].pressed.emit()
			if i==0 and j==1: await capture("guest-echo-answer")
	assert(song.won and s.exchange.ready(path) and cab.metres==at)
	assert(s.day==day and cash==s.funds)
	assert("after your echo" in str(s.register.entries[0].notes))
	game._process(.6)
	assert(song.beat==1 and game.bend_stop.guests==1)
	await capture("echo-won")
	case_key(KEY_SPACE)
	assert(not cab.echo and cab.buttons.visible and not game.porch_music.stream_paused)
