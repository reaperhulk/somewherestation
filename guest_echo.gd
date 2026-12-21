extends HBoxContainer

# Two short phrases borrow the player's eight bandstand choices.
# The guest calls on harmonica or flute. Answer on the three cornets.
const NOTES := [preload("res://audio/guest_harmonica.wav"),preload("res://audio/guest_flute.wav"),preload("res://audio/guest_cornet.wav")]
const PITCH := [1.,1.25992105,1.49830708]
const NAMES := ["Low","Middle","High"]
const BEAT := .59
var cab
var game
var guest := 0
var round_index := 0
var phrase := []
var pads := []
var replies := 0
var beat := 0
var timer := 0.
var calling := false
var missed := false
var won := false
var lit := -1
var highlight: StyleBoxFlat
var exit_button: Button
var replay: Button
var player := AudioStreamPlayer.new()

func start(engine, voice: int):
	cab = engine
	game = cab.game
	guest = voice
	cab.buttons.hide()
	if cab.dairy: cab.dairy.hide()
	cab.scale_line.hide()
	cab.buttons.get_parent().add_child(self)
	cab.offset_top = -128
	add_theme_constant_override("separation",9)
	for i in 3: pads.append(key("%d    %s"%[i+1,NAMES[i]],answer.bind(i)))
	replay = key("Space    Hear again",listen)
	exit_button = key("Esc    Back to train",leave)
	highlight = game.desk.box("b55122",6,11)
	add_child(player)
	game.porch_music.stream_paused = true
	game.bend_stop.rest()
	game.bend_stop.watch(game,false)
	game.update_view()
	listen()

func key(title: String, callback: Callable) -> Button:
	var b: Button = game.desk.button(self,title,callback)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.focus_mode = FOCUS_NONE
	return b

func listen():
	if won: return
	var score: Array = game.service.concert
	var start_at := 4*(guest^round_index)
	phrase = score.slice(start_at,start_at+3+round_index)
	# A single repeated cornet still gets a melodic turn.
	if phrase.min()==phrase.max(): phrase[1] = (phrase[0]+1+guest)%3
	calling = true
	replies = 0
	beat = 0
	timer = .28
	for b in pads: b.disabled = true
	replay.disabled = true
	cab.label.text = ["Marta’s harmonica","Mrs. Reed’s flute"][guest]+"    /    Watch the notes, then play them back"
	cab.report.text = "Phrase %d of 2"%(round_index+1)
	pose(-1)

func pose(note: int):
	lit = note
	for i in 3:
		for state in ["normal","disabled"]:
			if i==note: pads[i].add_theme_stylebox_override(state,highlight)
			else: pads[i].remove_theme_stylebox_override(state)
		game.bend_stop.town.conduct(i,-.11 if i==note else .31,[60,64,67][i] if i==note else -1)
		pads[i].text = (">    " if i==note else "")+str(i+1)+"    "+NAMES[i]

func play(note: int, instrument: int):
	pose(note)
	if game.muted or not game.porch_music.level: return
	player.stream = NOTES[instrument]
	player.volume_db = -13. if game.porch_music.level==1 else -7.
	player.pitch_scale = PITCH[note]
	player.play()

func advance(delta: float):
	if won:
		timer -= delta
		if timer<=0. and beat<phrase.size():
			play(phrase[beat],guest)
			beat += 1
			timer = .34
		return
	if not calling: return
	timer -= delta
	if timer<.13 and lit>=0: pose(-1)
	if timer>0.: return
	if beat<phrase.size():
		var note: int = phrase[beat]
		play(note,guest)
		beat += 1
		cab.report.text = "%d / %d    •    %d  %s"%[beat,phrase.size(),note+1,NAMES[note]]
		timer = BEAT
		return
	calling = false
	pose(-1)
	for b in pads: b.disabled = false
	replay.disabled = false
	prompt()

func prompt():
	var guide := ""
	if missed: guide = "    /    Next   "+str(phrase[replies]+1)+"  "+NAMES[phrase[replies]]
	cab.label.text = "Your turn    /    1 Low, 2 Middle, 3 High"+guide
	cab.report.text = "Phrase %d of 2    •    %d / %d"%[round_index+1,replies,phrase.size()]

func answer(note: int):
	if won or calling: return
	play(note,2)
	if note!=phrase[replies]:
		missed = true
		prompt()
		cab.label.text = "Try that note again    /    "+str(phrase[replies]+1)+"  "+NAMES[phrase[replies]]
		return
	replies += 1
	if replies<phrase.size():
		prompt()
		return
	if round_index==0:
		round_index = 1
		missed = false
		listen()
		timer = .85
		return
	var s = game.service
	if not s.exchange.join_train(s,guest):
		leave()
		return
	won = true
	game.bend_stop.settle(s,game.evening)
	beat = 0
	timer = .55
	for b in pads: b.hide()
	replay.hide()
	cab.invite_button.hide()
	game.desk.update()
	cab.label.text = ["Marta","Mrs. Reed"][guest]+" is riding back with the band!    /    Both tickets punched"
	cab.report.text = "Guest aboard" if game.store_progress() else "Could not save the guest"
	exit_button.text = "Space    Return to the engine"

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_ESCAPE: leave()
		KEY_SPACE:
			if won: leave()
			elif not calling: listen()
		KEY_1,KEY_2,KEY_3: answer(event.keycode-KEY_1)

func leave():
	if cab.echo!=self: return
	game.bend_stop.town.lower()
	game.porch_music.stream_paused = false
	cab.echo = null
	hide()
	queue_free()
	cab.buttons.show()
	cab.scale_line.show()
	if cab.dairy: cab.dairy.show()
	cab.offset_top = -222 if cab.dairy else -159
	game.engine_view()
	game.update_view()
	cab.instruments()
