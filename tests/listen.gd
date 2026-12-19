extends SceneTree

# Record identical loops twice, once from the trestle and once across the
# valley. The final seconds exercise the dusk transition and master mute.
func _init():
	call_deferred("listen")

func listen():
	assert("--integration" in OS.get_cmdline_user_args())
	var ear := Camera3D.new()
	root.add_child(ear)
	var valley := preload("res://ambience.gd").new()
	root.add_child(valley)
	valley.level = 2
	for source in valley.get_children():
		assert(source.stream.loop)
	for frame in 240:
		if frame==0 or frame==72:
			valley.mix_at(0,false)
			ear.position = Vector3(-11.36,2.27,10.37) if frame==0 else Vector3(30,20,30)
			valley.mix_at(0,true)
		if frame>=144 and frame<=192:
			valley.mix_at((frame-144)/48.0,true)
		if frame==168:
			assert(valley.birds.playing and valley.crickets.playing)
		if frame==192:
			assert(not valley.birds.playing and valley.crickets.playing)
		if frame==216:
			valley.mix_at(1,false)
		await process_frame
	# Isolate the same 16 axles over one bridge splice twice, moving
	# the listener across it. Mute in the middle of a third crossing.
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hide()
	game.desk.hide()
	ear.make_current()
	var joints = game.rail_sound
	var bridge: Vector3 = joints.positions[joints.timber.find(1)]
	var hits := []
	for i in joints.positions.size():
		if joints.positions[i]==bridge: hits.append(i)
	assert(hits.size()==16)
	for pass_index in 3:
		ear.position = bridge+Vector3(-7 if pass_index==1 else 7,1,3)
		for frame in 72:
			if frame==24 and pass_index==2:
				game.toggle_sound()
				assert(game.muted)
			if frame>=4 and frame<52 and frame%3==1 and not game.muted:
				var at: float = joints.distances[hits[(frame-4)/3]]
				joints.advance(at-0.001,at)
			await process_frame
		assert(joints.voices.size()==joints.VOICES)
	# Listen from both sides of the gong, then cut a sequence short.
	game.muted = false
	for pass_index in 3:
		ear.position = game.chime.position+Vector3(-0.8 if pass_index==1 else 0.8,0,0.6)
		for frame in 72:
			if frame==4:
				game.chime.strike(3,1 if pass_index==1 else 2)
			elif frame==12 and pass_index==2:
				game.toggle_sound()
				assert(not game.chime.playing and game.chime.remaining==0)
			elif game.chime.remaining:
				game.chime.advance(1.0/24)
			await process_frame
		assert(game.chime.remaining==0)
	# The integration scene has no ambient bed or automatic wheel audio.
	# Capture each score through the real ride player, skipping seconds 2–3.
	game.service.introductions.dates = [1,2,3,4,5,6,7,8,9]
	game.service.seats.choices.fill(0)
	game.muted = false
	game.desk.open("finale")
	game.desk.open("specials")
	for ride in 5:
		if ride<3:
			game.night_train(ride)
			assert(game.band.stream==game.special.SCORES[ride])
		else:
			var trip = game.service.picnic
			trip.visits = [0,0,1]
			trip.dates = [10,11,12]
			trip.votes = [0,1,ride-3]
			game.desk.open("picnic")
			game.night_train(trip.HOMEWARD)
			assert(game.band.stream==game.special.PICNIC_SCORES[ride-3])
		assert(not game.band.stream.loop and is_equal_approx(game.band.stream.get_length(),16.))
		for frame in 144:
			if frame in [48,72]:
				game.toggle_sound()
				assert(game.band.playing==(frame==72))
			game._process(1./24)
			await process_frame
		assert(game.band.get_playback_position()>5.7)
		game.special.finish()
		assert(not game.band.playing and game.band.stream==preload("res://audio/fair.wav"))
		for frame in 12:
			await process_frame
	# Unmuting during the last two seconds must not replay the opening.
	game.desk.open("finale")
	game.night_train()
	game.toggle_sound()
	game._process(14.1)
	game.toggle_sound()
	assert(not game.band.playing)
	game.special.finish()
	# Alternate sides for two greetings, then compare a full departure
	# with a fourth call cut short before the reflected sound arrives.
	game.desk.close()
	game.record_train = true
	var key := InputEventKey.new()
	key.keycode = KEY_X
	key.pressed = true
	var source: Vector3 = joints.valve.global_position
	for take in 4:
		ear.position = source+Vector3(-6 if take==1 else 6,0,3)
		for frame in 72:
			if frame==3:
				if take==2: game.whistle()
				else: game._unhandled_input(key)
				assert(joints.valve.playing and joints.wall.playing)
				assert(joints.valve.stream.get_length()>1.9 if take==2 else joints.valve.stream.get_length()<1.)
			if take==3 and frame==10:
				game.toggle_sound()
				assert(game.muted and not joints.valve.playing and not joints.wall.playing)
			if take==3 and frame==20:
				game.toggle_sound()
				assert(not game.muted and not joints.wall.playing)
			await process_frame
	# Hold the train for a second after two bars, including a mute cycle.
	game.record_train = false
	game.desk.open("specials")
	game.night_train(0)
	for frame in 144:
		if frame in [48,72]: game.special.toggle_reading()
		if frame in [55,64]: game.toggle_sound()
		game._process(1./24)
		if frame in range(48,72):
			assert(not game.band.playing and is_equal_approx(game.special.elapsed,2.))
		await process_frame
	assert(game.band.playing and is_equal_approx(game.special.elapsed,5.))
	game.special.finish()
	# The nine tiles open a separate relief crew ride. Hold the dulcimer
	# phrase for a second, then check that the flute enters on cue.
	game.service.charter.tiles = 511
	game.refresh()
	game.desk.open("finale")
	game.night_train(game.service.charter.DAY_OFF)
	for frame in 144:
		if frame in [48,72]: game.special.toggle_reading()
		game._process(1./24)
		await process_frame
	game.special.finish()
	for frame in 12:
		await process_frame
	# Hear the short pull on the left, the full departure on the right,
	# then mute between reversals and unmute after the last contact.
	game.desk.close()
	game.record_train = true
	key.shift_pressed = true
	var bell = game.engine_bell
	for take in 3:
		ear.position = bell.global_position+Vector3(-5 if take==1 else 5,0,3)
		for frame in 96:
			if frame==0:
				if take==1: bell.pull(true)
				else: game._unhandled_input(key)
			if take==2 and frame in [12,26]: game.toggle_sound()
			bell.advance(1./24,not game.muted)
			await process_frame
		assert(bell.strokes==0 and bell.hits==(4 if take==1 else 2))
	# Hear the coach from one side, the boxcar from the other, then
	# mute halfway up the steps. The scene is hidden to isolate the mix.
	for take in 3:
		var kind := take%2
		var car = game.cars[kind+2]
		var load = game.loading[kind]
		ear.position = car.transform*load.doorway+Vector3(-3 if kind else 3,1,2)
		if take==2:
			load.sync(false,false,false)
		game.desk.reserve(kind,2)
		ear.make_current()
		assert(load.elapsed==0 and game.record_train and not game.muted)
		for frame in 84:
			if take==2 and frame==25: game.toggle_sound()
			game._process(1./24)
			await process_frame
		assert(load.finished and joints.voices.size()==joints.VOICES)
	# Open the ticket while muted, then turn, punch and open a letter.
	# A rapid third tap leaves the first two voices intact.
	game.desk.open("finale")
	var ticket = game.desk.dedication_ticket
	assert(game.muted and game.desk_voices.is_empty())
	ticket.flip()
	assert(game.desk_voices.is_empty())
	game.toggle_sound()
	for frame in 72:
		match frame:
			0: ticket.flip()
			12: ticket.pick(0)
			24: game.desk.read_letter(0)
			36:
				game.desk.read_tale(0)
				game.desk_sound(game.PUNCH)
				game.desk_sound(game.UNFOLD)
				assert(game.desk_voices.size()==2)
				assert(game.desk_voices[0].stream==game.LEAF and game.desk_voices[1].stream==game.PUNCH)
			48: game.desk.read_letter(0)
			51:
				game.toggle_sound()
				for voice in game.desk_voices: assert(not voice.playing)
			60: game.desk.read_tale(0)
		await process_frame
	# Leave a beat between actions so the recording can isolate each
	# wheel contact. The first pickup and final return happen under mute.
	var desk = game.desk
	desk.open_yard()
	for frame in 84:
		match frame:
			0:
				desk.pick_siding(0)
				desk.pick_siding(0)
			12:
				game.toggle_sound()
				desk.pick_siding(0)
			24: desk.pick_siding(1)
			36: desk.yard_undo()
			48: desk.pick_siding(1)
			54: desk.pick_siding(1)
			60: desk.pick_siding(2)
			72:
				game.toggle_sound()
				desk.pick_siding(0)
				desk.yard_undo()
		await process_frame
	assert(game.service.yard.moves==0 and game.desk_voices.size()==2)
	# Inés starts with the apple game. Space the attacks half a second
	# apart to isolate the bass, then cut both parts during the last note.
	game.service.picnic.songs = 3<<10
	desk.open("songbook")
	desk.song_slot = 10
	desk.open("mandolin")
	var lute = desk.mandolin
	lute.set_process(false)
	lute.toggle_duet()
	assert(game.muted and lute.melody=="324211232421")
	for frame in 168:
		if frame==12: game.muted = false
		if frame>=12 and frame<=144 and frame%12==0:
			lute.strike(int(lute.melody[lute.cursor])-1)
		if frame==148:
			assert(lute.cursor==12 and lute.voices[5].playing)
			game.toggle_sound()
			assert(lute.voices.all(func(voice): return not voice.playing))
		if frame==156: lute.strike(2)
		await process_frame
	# Isolate both pencil rhythms, then mark a tag while it is still moving.
	game.service.stamps.fill(3)
	for frame in 84:
		match frame:
			0: desk.read_tag(0)
			12:
				game.muted = false
				desk.read_tag(0)
			24: desk.mark_tag(0)
			36: desk.read_tag(1)
			48: desk.mark_tag(1)
			60:
				desk.read_tag(2)
				desk.mark_tag(1)
				assert(game.desk_voices.all(func(voice): return voice.playing))
			63: game.toggle_sound()
			72: desk.read_tag(0)
		await process_frame
	print("Valley recording finished")
	quit()
