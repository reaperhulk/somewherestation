extends PanelContainer

const NAMES := ["Low","Middle","High"]
var game
var score := AudioStreamSynchronized.new()
var parts := [0,2,1,0,2,1,0,2]
var buttons := []
var caption: Label
var strip: ProgressBar
var light: Button
var square_trip: Button
var view := 0
const SOLO := [1,0,2]
var next := 0
var mixed := -1
var done := false
var guests := [null,null]
var tracks := [-1,-1]
var playing := [true,true]
const GAIN := [-10.,-12.]

func start(station):
	game = station
	var ui = game.desk
	ui.close()
	ui.controls.hide()
	ui.page = "conduct"
	game.reset_view()
	# The locked camera faces north from beyond the main board.
	game.scenery.hide()
	game.bend_stop.lift.hide()
	frame_band()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f5",12,12))
	var column := VBoxContainer.new()
	add_child(column)
	caption = ui.label(column,"",17,ui.HONEY)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	strip = ProgressBar.new()
	strip.show_percentage = false
	strip.custom_minimum_size.y = 5
	strip.add_theme_stylebox_override("fill",ui.box(ui.HONEY,2,0))
	strip.add_theme_stylebox_override("background",ui.box(ui.GREEN,2,0))
	column.add_child(strip)
	var row := HBoxContainer.new()
	column.add_child(row)
	for i in 3:
		var button = ui.button(row,"",choose.bind(i))
		button.custom_minimum_size.x = 124
		buttons.append(button)
	var count := 4
	for i in 2:
		if not game.service.exchange.ready(i): continue
		guests[i] = ui.button(row,"",toggle_guest.bind(i))
		guests[i].custom_minimum_size.x = 181
		tracks[i] = count
		count += 1
	square_trip = ui.button(row,"",visit_square,ui.RED)
	ui.button(row,"View   V",cycle_view)
	light = ui.button(row,"",change_light)
	light.custom_minimum_size.x = 115
	light.text = "Daylight   L" if game.sunset else "Dusk   L"
	ui.button(row,"Leave    Esc",leave,ui.RED)
	custom_minimum_size.x = 744+185*(count-4)
	set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM,PRESET_MODE_MINSIZE,14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	score.stream_count = count
	score.set_sync_stream(0,preload("res://audio/echo_call.ogg"))
	score.set_sync_stream(1,preload("res://audio/echo_0.ogg"))
	score.set_sync_stream(2,preload("res://audio/echo_1.ogg"))
	score.set_sync_stream(3,preload("res://audio/echo_2.ogg"))
	for i in 2:
		if guests[i]:
			score.set_sync_stream(tracks[i],load("res://audio/echo_"+["reeds","flute"][i]+".ogg"))
	play()

func toggle_guest(i: int):
	if not guests[i] or not guests[i].visible: return
	playing[i] = not playing[i]
	mix_guest(i)

func mix_guest(i: int):
	score.set_sync_stream_volume(tracks[i],GAIN[i] if playing[i] else -100.)
	var square = game.bend_stop.town
	square.conduct(square.visitors[i],0. if playing[i] else .95)
	guests[i].text = "%d   %s    %s"%[4+i,game.service.exchange.VOICES[i],"In" if playing[i] else "Out"]

func play():
	if game.service.concert.size()==8: parts = game.service.concert.duplicate()
	done = false
	square_trip.hide()
	for guest in guests:
		if guest: guest.show()
	next = 0
	mixed = -1
	game.bend_stop.town.display_score([])
	for button in buttons: button.show()
	for i in 2:
		if guests[i]: mix_guest(i)
	describe()
	cue(0.)
	game.porch_music.begin(game,score)

func frame_band():
	if view==0:
		game.focus = Vector3(0,3.19,-14.7)
		game.distance = 3.22
		game.pitch = .21
		game.yaw = 0.
	else:
		var i: int = SOLO[view-1]
		game.focus = game.bend_stop.town.players_at[i]+Vector3(0,-.093,.123)
		game.distance = 1.34 if i==1 else 1.20
		game.pitch = .14
		game.yaw = .42 if i==0 else (-.72 if i==1 else -.42)
	game.update_view()
	game.frame_shadows()

func cycle_view():
	view = (view+1)%4
	frame_band()

func change_light():
	game.toggle_dusk()
	light.text = "Daylight   L" if game.sunset else "Dusk   L"

func visit_square():
	if not done or not square_trip.visible: return
	leave()
	game.FountainVisit.go(game.desk)

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode in [KEY_4,KEY_5]: toggle_guest(event.keycode-KEY_4)
	if event.keycode==KEY_6: visit_square()
	if event.keycode==KEY_V: cycle_view()
	if event.keycode==KEY_L: change_light()
	if event.keycode==KEY_M: game.toggle_sound()
	if event.keycode in [KEY_ESCAPE,KEY_M]: leave()
	elif event.keycode in [KEY_1,KEY_2,KEY_3]: choose(event.keycode-KEY_1)

func choose(i: int):
	if done:
		if i==0: play()
		elif buttons[i].visible:
			var ui = game.desk
			if ui.BandTrain.offer(game.service)==ui.BandTrain.GUEST:
				if i==1:
					leave()
					if game.Works.available(ui.s): ui.build_trestle()
					else: ui.open("town")
				else: ui.BandTrain.invite(ui,int(game.service.exchange.ready(0)))
			else: ui.BandTrain.invite(ui,i-1)
	elif next<8:
		parts[next] = i
		describe()

func describe():
	for i in 3:
		buttons[i].text = "%d   %s%s"%[i+1,NAMES[i],"   ✓" if next<8 and parts[next]==i else ""]
	if next==8: caption.text = "Echoes at Silver Bend    /    Final reply"
	else: caption.text = "Echoes at Silver Bend    /    Choose reply %d of 8"%(next+1)

func advance():
	if done: return
	var music = game.porch_music
	if not music.playing:
		finish()
		return
	cue(music.get_playback_position()+AudioServer.get_time_since_last_mix())

const Echo = preload("res://echo_cues.gd")

func cue(at: float):
	# Only change gain in the rest before each reply. An early cue
	# during an answer is written into the next exchange.
	var bar := clampi(floori(at/3.),0,7)
	var beat := at-3.*bar
	if beat>=1.5 and mixed!=bar:
		for i in 3:
			score.set_sync_stream_volume(i+1,-3. if parts[bar]==i else -100.)
		for i in range(mixed+1,bar+1): game.bend_stop.town.enamel(i,parts[i])
		mixed = bar
		next = bar+1
		describe()
	strip.value = 100. if next==8 else clampf(at/1.5 if next==0 else (at-3.*next+1.5)/3.,0.,1.)*100.
	var phase := fmod(beat,1.5)
	var player: int = 1 if beat<1.5 else parts[bar]
	var lane: int = 0 if beat<1.5 else player+1
	var pitch := -1
	for event in Echo.NOTES[lane]:
		if event[0]>bar*3.+phase+.035: break
		if event[0]>=bar*3.: pitch = event[1]
	var rise := smoothstep(0.,.12,phase)*(1.-smoothstep(1.17,1.5,phase))
	for i in 3:
		game.bend_stop.town.conduct(i,lerpf(.28,-.105+.024*sin(phase*TAU/.75),rise) if player==i else .28,pitch if player==i else -1)

func finish():
	done = true
	game.bend_stop.town.lower()
	game.service.concert = parts.duplicate()
	game.bend_stop.town.display_score(parts)
	caption.text = "Mr. Bell pencils your eight replies into the score." if game.store_progress() else "Could not save the score. Check free disk space."
	var invitation: String = game.FountainVisit.offer(game.service)
	if invitation:
		for guest in guests:
			if guest: guest.hide()
		square_trip.text = "6   "+invitation
		square_trip.show()
	strip.value = 100.
	buttons[0].text = "1   Play again"
	if game.desk.BandTrain.offer(game.service)==game.desk.BandTrain.TOUR:
		caption.text += "    /    Drive to invite a guest"
		buttons[1].text = "2   Marta · Harmonica"
		buttons[2].text = "3   Mrs. Reed · Flute"
	elif game.desk.BandTrain.offer(game.service)==game.desk.BandTrain.GUEST:
		var s = game.service
		if game.Works.available(s):
			caption.text += "    /    Open Red Bluff for $%d"%game.Works.cost(s)
			buttons[1].text = "2   Raise trestle"
		else:
			caption.text += "    /    "+s.PROJECTS[s.level]+"    $%d"%s.COSTS[s.level]
			buttons[1].text = "2   Main Street"
		var voice := int(s.exchange.ready(0))
		buttons[2].visible = not s.exchange.dates[voice*2]
		buttons[2].text = "3   Invite "+["Marta","Mrs. Reed"][voice]
	else:
		buttons[1].hide()
		buttons[2].hide()

func leave():
	game.porch_music.silence()
	game.bend_stop.town.lower()
	game.bend_stop.town.display_score(game.service.concert)
	game.conductor = null
	game.scenery.show()
	game.bend_stop.lift.show()
	hide()
	queue_free()
	game.desk.controls.show()
	game.bend_view()
	game.frame_shadows()
	game.desk.open("bend")
