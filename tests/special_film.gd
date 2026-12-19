extends SceneTree

func _init():
	call_deferred("record")

func record():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var s = game.service
	var homeward := "--homeward" in OS.get_cmdline_user_args()
	assert(not game.persist)
	for trip in 9:
		var passenger := (trip+1)%3
		assert(s.book_pair(passenger,(passenger+1)%3) and s.serve(2))
		assert(s.dispatch()>0)
		s.improve()
	assert(s.charter.connections()==9 and s.level==4)
	if homeward:
		# Seed the ticket, then bring the guests in on actual services.
		s.seats.choices.fill(0)
		s.introductions.punched = 7
		assert(s.picnic.begin(s))
		for town in [2,0,1]:
			assert(s.book_pair(town,s.picnic.freight(s,town)))
			if not (s.done&4): assert(s.serve(2))
			assert(s.dispatch()>0 and s.picnic.vote(town,int(town!=0)))
	var page := "picnic" if homeward else "finale"
	var day: int = s.day
	game.build_shop(4)
	game.refresh()
	game.desk.open(page)
	game.record_train = true
	game.night_train(s.picnic.HOMEWARD if homeward else -1)
	assert(game.special and game.special.homeward==homeward)
	if homeward:
		assert(game.coach_panels.places==2 and game.band.stream==game.special.PICNIC_SCORES[1])
	assert(game.rail_sound.valve.playing)
	for frame in 384:
		game.record_train = frame<359
		if frame:
			game._process(1./24.)
		assert(game.special.scene==frame/96 or (frame%96==0 and game.special.scene==frame/96-1))
		await RenderingServer.frame_post_draw
	game._process(0.05)
	assert(game.desk.page==page and s.day==day)
	print("Special film finished")
	quit()
