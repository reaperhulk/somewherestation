extends "res://tests/desk.gd"

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for take in 2:
		game = preload("res://station.tscn").instantiate()
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		var s = game.service
		for trip in 9:
			var town := trip%3 if take==0 else 2-trip%3
			assert(s.book_pair(town,town) and s.serve(2))
			assert(preload("res://tests/lamp_routes.gd").send(s)>0)
			assert(s.seats.choose(s,s.seats.aboard,trip%2))
			s.improve()
		assert(s.level==4 and s.charter.invite(s,0 if take==0 else 6))
		game.build_shop(4)
		game.refresh()
		ui.open("finale")
		var paper = ui.dedication_ticket
		var music = game.porch_music
		if take==0:
			await capture("listen-stamps")
			music.level = 0
			paper.pick(1)
			assert(not paper.phrase and ui.night_picks[0]==1)
			assert("Cottonwood and Silver Bend" in paper.playbill.text)
			paper.pick(1)
			music.level = 1
			paper.pick(5)
			assert(paper.phrase and music.playing)
			paper.pick(5)
			assert(not music.playing)
		for i in ([1,4,7] if take==0 else [2,5,6]):
			paper.pick(i)
			assert(music.playing and paper.phrase==music.stream and music.stream.get_length()==4.)
		assert(("Flute   →   Piano   →   Reed   →   Guitar" if take==0 else "Cornet   →   Guitar   →   Piano   →   Cornet") in paper.playbill.text)
		var sample: PackedByteArray = paper.phrase.data
		assert("Three Seats" in ui.dedication_ticket.ride.text)
		await capture("lamps-ticket"+str(take))
		press("Ride the night train")
		var song = game.special.score
		assert(not music.playing)
		var offset: int = song.order.find(ui.night_picks[2])*sample.size()
		assert(song.tune.data.slice(offset,offset+sample.size())==sample)
		assert(song.order==([1,4,7,9] if take==0 else [6,5,2,11]))
		assert(game.band.stream==song.tune and song.tune.get_length()==16.)
		for i in 4:
			game._process(2. if i==0 else 4.)
			assert(game.special.scene==i)
			await capture("lamps-"+str(take)+"-"+str(i))
			game.special.toggle_reading()
			assert(game.special.history.get_child(0).text.ends_with(song.credit(i)))
			await capture("lamps-pause"+str(take)+"-"+str(i))
			game.special.toggle_reading()
		game._process(2.)
		assert(ui.page=="tales" and game.band.stream==preload("res://audio/fair.wav"))
		var tales = s.charter.tales
		var first: int = ui.tale_index
		var writer: int = tales.TALES[first][2]
		var seats: Array = ui.night_picks.duplicate()
		assert(first==tales.number(seats) and tales.count()==1)
		await capture("fresh-paper"+str(take))
		press("Match the music")
		case_key(KEY_A)
		assert(ui.gazette_score.phrase.get_length()==4.)
		assert(ui.gazette_score.rolls[0].is_processing())
		await capture("music-clues"+str(take))
		case_key(KEY_ESCAPE)
		assert(ui.page=="tales" and not music.playing and ui.tale_index==first)
		for j in 2:
			music.level = 1-j
			press("Match the music")
			var board = ui.gazette_score
			assert(board.showing==(j==1) and board.rolls[0].concealed==(j==0))
			if not j: case_key(KEY_H)
			var issue: int = board.issue
			assert(tales.TALES[issue][2]==writer)
			case_key(KEY_P)
			assert(ui.page=="gazette_score")
			for town in 3: case_key(KEY_1+town*3+(board.answer[town]+1)%3)
			case_key(KEY_P)
			assert(tales.count()==1+j and ui.page=="gazette_score")
			for town in 3:
				case_key(KEY_1+board.answer[town])
				if town==1 and not j: await capture("missing-names"+str(take))
			press("Check & print")
			assert(ui.page=="tales" and ui.tale_index==issue and tales.count()==2+j)
			assert(ui.night_picks==seats and not music.playing)
		assert(tales.postscript(s,writer)!="" and tales.related(ui.tale_index)==-1)
		var slot := "user://gazette-score-%d.cfg"%OS.get_process_id()
		var restored = preload("res://service.gd").new()
		assert(s.save_game(slot,1)==OK and restored.restore(slot)==1)
		assert(restored.charter.tales.postscript(restored,writer)==tales.postscript(s,writer))
		assert(restored.charter.tales.printed==tales.printed)
		DirAccess.remove_absolute(slot)
		press("Read the letter")
		assert(ui.page=="postscripts")
		if not take:
			assert(not s.celebrated and writer==1)
			press("Mend the tile")
			for step in 6: case_key(KEY_H)
			assert(s.charter.tiles==3 and s.charter.lamp_guest==0)
			press("Back to the dedication ticket")
		else:
			case_key(KEY_ESCAPE)
			case_key(KEY_ESCAPE)
		assert(ui.page=="finale" and ui.night_picks==seats)
		press("Ride the night train")
		game._process(16.1)
		assert(ui.page=="finale" and tales.count()==3)
		game.silence_train()
		for frame in 3: await process_frame
		game.free()
	print("Lamp score tests passed")
	quit()
