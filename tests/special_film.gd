extends SceneTree

func _init():
	call_deferred("record")

func prepare_film(ride, clip: String):
	# Keep captions and hide controls only in the Movie Maker scene.
	for control in ride.find_children("*","Button",true,false):
		control.hide()
	var chapters := FileAccess.open("res://build/"+clip+".ffmeta",FileAccess.WRITE)
	assert(chapters and ride.lines.size()==4)
	chapters.store_line(";FFMETADATA1")
	for i in 4:
		var title: String = ride.lines[i][0].replace("    /    "," / ")
		for ch in ["\\","=",";","#","\n"]:
			title = title.replace(ch,"\\"+ch)
		chapters.store_line("[CHAPTER]\nTIMEBASE=1/1000\nSTART=%d\nEND=%d\ntitle=%s"%[4000*i,4000*(i+1),title])
	chapters.close()

func record():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var s = game.service
	var homeward := "--homeward" in OS.get_cmdline_user_args()
	var trio := "--three-seats" in OS.get_cmdline_user_args()
	var day_off := "--day-off" in OS.get_cmdline_user_args()
	assert(not game.persist and [homeward,day_off,trio].count(true)<=1)
	for trip in 9:
		var passenger := trip%3 if trio else (trip+1)%3
		assert(s.book_pair(passenger,passenger if trio else (passenger+1)%3) and s.serve(2))
		assert(preload("res://tests/lamp_routes.gd").send(s)>0)
		if day_off:
			var guest: int = s.seats.aboard
			assert(guest>=0 and s.seats.choose(s,guest,guest%2))
		elif not homeward and s.seats.aboard==0:
			assert(s.seats.choose(s,0,0))
		s.improve()
	assert(s.charter.connections()==(0 if trio else 9) and s.level==4)
	if day_off:
		s.celebrated = true
		for guest in 9:
			assert(s.charter.invite(s,guest) and s.charter.set_tile())
	elif homeward:
		# Seed the ticket, then bring the guests in on actual services.
		s.seats.choices.fill(0)
		s.introductions.punched = 7
		assert(s.picnic.begin(s))
		for town in [2,0,1]:
			assert(s.book_pair(town,s.picnic.freight(s,town)))
			if not (s.done&4): assert(s.serve(2))
			assert(s.dispatch()>0 and s.picnic.vote(town,int(town!=0)))
	else:
		assert(s.charter.invite(s,0))
	var page := "picnic" if homeward else "finale"
	var day: int = s.day
	game.build_shop(4)
	game.refresh()
	game.desk.open(page)
	if trio:
		for i in [1,4,7]: game.desk.dedication_ticket.pick(i)
	game.record_train = true
	var ride: int = s.picnic.HOMEWARD if homeward else -1
	game.night_train(s.charter.DAY_OFF if day_off else ride)
	assert(game.special and game.special.homeward==homeward)
	if day_off:
		assert(game.special.day_off and game.scenery.tiles.mask==511)
		assert(game.special.lines==s.charter.day_off(s) and not game.desk.guide.visible)
		assert(game.band.stream==preload("res://audio/day_off.ogg"))
	elif homeward:
		assert(game.coach_panels.places==2 and game.band.stream==game.special.PICNIC_SCORES[1])
	else:
		assert(game.special.first_light and game.special.lines[3][1]==s.charter.FIRST_LIGHT[0][0])
		if trio: assert(game.special.score.order==[1,4,7,9] and game.band.stream==game.special.score.tune)
		else: assert(game.band.stream==preload("res://audio/fair.wav"))
	prepare_film(game.special,"three-seats" if trio else "day-off" if day_off else ("homeward" if homeward else "special"))
	assert(game.band.playing and game.rail_sound.valve.playing)
	for frame in 384:
		game.record_train = frame<359
		if frame:
			game._process(1./24.)
		assert(game.special.scene==frame/96 or (frame%96==0 and game.special.scene==frame/96-1))
		if day_off and frame in [48,144,240,336]:
			assert(game.follow==(frame in [144,240]))
			assert(game.special.letter.text==game.special.lines[frame/96][1])
			assert(absf(game.evening-smoothstep(1.,14.,frame/24.))<0.001)
		if game.special.first_light and frame in [288,312,360]:
			assert((game.lamps[0].light_energy>1)==(frame>=312))
			assert((game.lamps[1].light_energy>1)==(frame>=360))
			if frame==312: assert(game.special.letter.text==s.charter.FIRST_LIGHT[0][0])
		await RenderingServer.frame_post_draw
	game._process(0.05)
	assert(game.desk.page==page and s.day==day)
	print("Special film finished")
	quit()
