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
		for i in ([1,4,7] if take==0 else [2,5,6]): ui.dedication_ticket.pick(i)
		assert("Three Seats" in ui.dedication_ticket.ride.text)
		await capture("lamps-ticket"+str(take))
		press("Ride the night train")
		var song = game.special.score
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
		assert(ui.page=="finale" and game.band.stream==preload("res://audio/fair.wav"))
		game.silence_train()
		for frame in 3: await process_frame
		game.free()
	print("Lamp score tests passed")
	quit()
