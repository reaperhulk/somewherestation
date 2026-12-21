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
	for trip in 9:
		var town := 2-trip%3
		assert(s.book_pair(town,town) and s.serve(2))
		assert(preload("res://tests/lamp_routes.gd").send(s)>0)
		assert(s.seats.choose(s,s.seats.aboard,trip%2))
		assert(s.tags.choose(s,town*3+trip/3,trip%2))
		s.improve()
	assert(s.level==4 and s.charter.invite(s,6))
	s.shades.hung = 0x26996
	game.build_shop(4)
	game.refresh()
	var money: int = s.funds
	var day: int = s.day
	for row in 3:
		ui.open("finale")
		for town in 3: ui.dedication_ticket.pick(3*town+row)
		press("Ride the night train")
		var ride = game.special
		assert(ride.visits.stops==[6+row,3+row,row])
		for shot in 3:
			game._process(2. if shot==0 else 4.)
			var slot: int = ride.score.order[shot]
			if shot==0:
				var start: Transform3D = game.camera.transform
				var time: float = ride.elapsed
				case_key(KEY_SPACE)
				case_key(KEY_V)
				assert(ride.visiting() and not game.band.playing)
				game._process(6.)
				assert(ride.elapsed==time and not start.is_equal_approx(game.camera.transform))
				ride.visits.button.pressed.emit()
				assert(start.is_equal_approx(game.camera.transform) and ride.letter.text==ride.lines[0][1])
				case_key(KEY_SPACE)
				case_key(KEY_V)
			assert(ride.visiting() and game.band.stream==ride.score.tune and game.band.playing)
			assert(s.letters.WRITERS[slot] in ride.place.text)
			if slot==4: assert("pine" in ride.letter.text)
			else: assert(ride.letter.text==ride.visits.AFTER[slot][s.tags.choices[slot]])
			if slot==6:
				assert(ride.visits.solo)
				for j in 8:
					ride.visits.play(game,ride.visits.TICKS[j]/3.+.07)
					assert(game.bend_stop.town.fingering[1]==preload("res://cornet.gd").fingering(ride.visits.PITCHES[j]))
				ride.visits.play(game,2.)
			else: assert(not ride.visits.solo and game.bend_stop.town.fingering[1]==0)
			# Software Vulkan can spend longer than the entire tune on two frames.
			if render: game.band.stream_paused = true
			await capture("lamplit-"+str(slot))
			if render: game.band.stream_paused = false
			if shot==2:
				case_key(KEY_SPACE)
				assert(ride.history.get_child(2).text==ride.seen[0][1])
				assert(ride.history.get_child(4).text==ride.seen[1][1])
				if row==1: await capture("lamplit-notes")
				case_key(KEY_SPACE)
		game._process(4.)
		assert(not ride.visits.glow.visible)
		assert(ride.scene==3 and not ride.visiting() and not ride.visits.button.visible)
		case_key(KEY_V)
		assert(ride.letter.text==ride.lines[3][1])
		game._process(2.1)
		assert(not game.special and ui.page=="tales" and s.charter.tales.count()==row+1)
		assert(s.day==day and s.funds==money)
	ui.open("finale")
	press("Ride the night train")
	case_key(KEY_V)
	case_key(KEY_ESCAPE)
	assert(not game.special and ui.page=="finale" and s.charter.tales.count()==3)
	ui.night_picks = [-1,-1,-1]
	s.tags.choices.fill(-1)
	s.shades.hung = 0
	game.night_train()
	var legacy = game.special
	assert(not legacy.score)
	case_key(KEY_V)
	for i in 3:
		game._process(2. if i==0 else 4.)
		assert(legacy.visiting() and legacy.letter.text==legacy.lines[i][1])
	case_key(KEY_ESCAPE)
	assert(not game.special and s.charter.tales.count()==3)
	game.free()
	await create_timer(.35).timeout
	print("Night visits tests passed")
	quit()
