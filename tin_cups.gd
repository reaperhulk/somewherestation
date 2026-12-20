extends PanelContainer

const CALLS := ["1231","33212","13231"]
const DANCE := "123100332120132310321100"
const BEAT := .45
var ui
var m
var spoon
var previous := preload("res://view_book.gd").new()
var caption: Label
var keys := []
var voices := []
var song := AudioStreamPlayer.new()
var lesson := 0
var answer := 0
var sequence := ""
var elapsed := 0.
var cursor := 0
var last := -1
var flash := 0.
var latency := 0.

func start(desk):
	ui = desk
	var g = ui.game
	previous.slots[0] = previous.snapshot(g)
	g.porch_music.silence()
	m = g.flats.counter
	spoon = g.flats.spoon
	lesson = ui.s.packing.verses
	ui.close()
	ui.page = "cups"
	ui.controls.hide()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f5",9,14))
	var stack := VBoxContainer.new()
	add_child(stack)
	caption = ui.label(stack,"",19,ui.HONEY,true)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	stack.add_child(row)
	for i in 3:
		var voice := AudioStreamPlayer.new()
		voice.stream = load("res://audio/cup_%d.wav"%i)
		voice.volume_db = -10.
		add_child(voice)
		voices.append(voice)
		keys.append(ui.button(row,["1   Low","2   Middle","3   High"][i],strike.bind(i)))
	song.stream = preload("res://audio/cup_dance.ogg")
	song.volume_db = -9. if g.porch_music.level==2 else -15.
	latency = AudioServer.get_output_latency()
	add_child(song)
	ui.button(row,"L   Listen",listen,ui.RED)
	ui.button(row,"M   Sound",mute,ui.INK)
	ui.button(row,"Esc   Back",leave,ui.INK)
	for key in row.get_children():
		key.focus_mode = Control.FOCUS_NONE
		key.custom_minimum_size.x = 103
	listen()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM,Control.PRESET_MODE_MINSIZE)
	offset_top -= 18.
	offset_bottom -= 18.
	g.counter_view_flats()
	g.focus = m.position+Vector3(.16,.87,.18)
	g.distance = 2.78
	g.pitch = .46 if g.flats.lunch else .24
	g.yaw = -.085
	g.update_view()

func prompt(text: String):
	caption.text = text+("    ·    Muted" if ui.game.muted else "")

func listen():
	answer = 0
	elapsed = 0.
	cursor = 0
	sequence = DANCE if lesson==3 else CALLS[lesson]
	song.stop()
	if lesson==3 and not ui.game.muted and ui.game.porch_music.level: song.play()
	prompt("Three Tin Cups    /    Dance" if lesson==3 else "Listen    /    Phrase %d of 3"%(lesson+1))

func mute():
	ui.game.toggle_sound()
	if ui.game.muted:
		song.stop()
		for voice in voices: voice.stop()
	prompt(caption.text.get_slice("    ·    Muted",0))

func light(i: int, sound: bool):
	if last>=0: dim()
	last = i
	flash = .24
	m.batches[1].set_instance_color(spoon.rims[i],Color(3.,1.,.1))
	keys[i].add_theme_stylebox_override("normal",ui.box(ui.RED,6,11))
	if sound and not ui.game.muted: voices[i].play()

func dim():
	keys[last].add_theme_stylebox_override("normal",ui.box(ui.GREEN,6,11))
	m.batches[1].set_instance_color(spoon.rims[last],spoon.paint)
	last = -1

func advance(delta: float):
	if last>=0:
		flash -= delta
		if flash<=0.: dim()
	if sequence.is_empty(): return
	if song.playing:
		elapsed = maxf(elapsed,song.get_playback_position()+AudioServer.get_time_since_last_mix()-latency)
	else: elapsed += delta
	while cursor<sequence.length() and elapsed>=(cursor+1)*BEAT:
		var i := int(sequence[cursor])-1
		cursor += 1
		if i>=0 and elapsed-cursor*BEAT<.29:
			light(i,not song.playing)
			if lesson<3: prompt("Listen    /    "+sequence.left(cursor))
	if cursor==sequence.length() and elapsed>=cursor*BEAT+.45:
		sequence = ""
		spoon.clear(m)
		prompt("Free play    /    L to hear the dance again" if lesson==3 else "Your turn    /    "+CALLS[lesson])
		return
	var start := int(sequence[maxi(0,cursor-1)])-1 if cursor else 1
	var end := int(sequence[cursor])-1 if cursor<sequence.length() else -1
	var t := clampf(elapsed/BEAT-cursor,0.,1.)
	var height := lerpf(float(start<0 or cursor==0),float(end<0),t)
	spoon.reach(m,lerpf(1 if start<0 else start,1 if end<0 else end,smoothstep(0.,1.,t)),maxf(height,sin(PI*t)))

func strike(i: int):
	if not sequence.is_empty(): return
	light(i,true)
	if lesson==3: return
	var phrase: String = CALLS[lesson]
	if i+1!=int(phrase[answer]):
		prompt("Try %s again    /    %s"%[phrase[answer],phrase])
		return
	answer += 1
	if answer<phrase.length():
		prompt("Your turn    /    "+phrase.left(answer)+"   •   "+phrase.substr(answer))
		return
	lesson += 1
	ui.s.packing.verses = lesson
	ui.game.store_progress()
	listen()

func handle(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		# Project in viewport coordinates to match window resizing and Retina scaling.
		var camera = ui.game.camera
		var nearest := -1
		var best := INF
		for i in 3:
			var p: Vector3 = m.global_position+Vector3(.02+i*.27,.754,.4)
			var center: Vector2 = camera.unproject_position(p)
			var radius: float = center.distance_to(camera.unproject_position(p+Vector3.UP*.128))
			var d: float = center.distance_to(event.position)
			if d<=radius and d<best:
				nearest = i
				best = d
		if nearest>=0: strike(nearest)
		return
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_1,KEY_2,KEY_3: strike(event.keycode-KEY_1)
		KEY_L: listen()
		KEY_M: mute()
		KEY_ESCAPE: leave()

func leave():
	spoon.clear(m)
	song.stop()
	for voice in voices: voice.stop()
	ui.cups = null
	ui.controls.show()
	ui.close()
	previous.recall(0,ui.game)
	ui.open("packing")
	queue_free()
