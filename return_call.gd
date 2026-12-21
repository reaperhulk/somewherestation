extends "res://site_work.gd"

const Frame = preload("res://bell_frame.gd")
const NAMES := ["G","B","D","High G"]
var rack: Frame
var pattern := []
var cursor := 0
var hint: Label
var preview: AudioStream
var next := 0
var latency := 0.
var voice := AudioStreamPlayer.new()

func begin(g, i: int):
	game = g
	index = i
	var ui = game.desk
	ui.close()
	ui.controls.hide()
	game.porch_music.silence()
	game.mail_view()
	if game.letter_band: game.letter_band.hide()
	rack = Frame.new()
	game.add_child(rack)
	rack.build()
	game.focus = Frame.AT+Vector3.UP*.623
	game.distance = 2.37
	game.pitch = .096
	game.yaw = -.14
	game.update_view()
	ui.add_child(self)
	add_child(voice)
	voice.max_polyphony = 4
	latency = AudioServer.get_output_latency()
	add_theme_stylebox_override("panel",ui.box("142425fa",10,14))
	var stack := VBoxContainer.new()
	add_child(stack)
	stack.add_theme_constant_override("separation",8)
	hint = ui.label(stack,"",18,ui.HONEY,true)
	var row := HBoxContainer.new()
	stack.add_child(row)
	row.add_theme_constant_override("separation",8)
	for i_note in 4: options.append(ui.button(row,"",select.bind(i_note)))
	ui.button(row,"Space    Listen",listen)
	ui.button(row,"Return    Keep",leave.bind(true),ui.RED)
	if ui.s.mailbag.motif: ui.button(row,"R    Original",original)
	ui.button(row,"Esc    Back",leave.bind(false),ui.INK)
	for b in row.get_children():
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 25
	offset_right = -25
	offset_top = -134
	offset_bottom = -18
	pattern = ui.s.mailbag.motif.duplicate()
	if not pattern: pattern = [0,2,1,3]
	refresh()

func refresh():
	hint.text = "Canyon Mail arrival    /    Ring bells 1–4 to write the call.    ← →    Choose a beat."
	if game.muted or not game.porch_music.level: hint.text += "    Sound off"
	for k in 4:
		options[k].text = "Beat %d    %s"%[k+1,NAMES[pattern[k]]]
		options[k].modulate = Color("ffcf77") if cursor==k else Color.WHITE

func select(k: int):
	stop()
	cursor = k
	refresh()

func strike(k: int):
	stop()
	rack.ages[k] = 0.
	if not game.muted and game.porch_music.level:
		voice.stream = game.service.mailbag.bells([k])
		voice.volume_db = -13 if game.porch_music.level==2 else -20
		voice.play()
	pattern[cursor] = k
	cursor = (cursor+1)%4
	refresh()

func stop():
	if preview and game.porch_music.stream==preview: game.porch_music.silence()
	preview = null

func listen():
	if game.porch_music.unavailable(game): return
	stop()
	voice.stop()
	next = 0
	preview = game.service.mailbag.bells(pattern)
	game.porch_music.begin(game,preview)

func _process(delta):
	if preview:
		var music = game.porch_music
		if not music.playing or music.stream!=preview:
			preview = null
			refresh()
		else:
			var now: float = music.get_playback_position()+AudioServer.get_time_since_last_mix()-latency
			while next<4 and now>=next*.5:
				rack.ages[pattern[next]] = 0.
				for i in 4: options[i].modulate = Color("ffcf77") if next==i else Color.WHITE
				next += 1
	rack.swing(delta)

func handle(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for i in 4:
			var center := Frame.AT+Vector3(Frame.WIDTH*(i-1.5),.703,0)
			var pixel: Vector2 = game.camera.unproject_position(center)
			var radius: float = pixel.distance_to(game.camera.unproject_position(center+Vector3.RIGHT*.15))
			if pixel.distance_to(event.position)<radius:
				strike(i)
				return
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_1,KEY_2,KEY_3,KEY_4: strike(event.keycode-KEY_1)
		KEY_LEFT: select((cursor+3)%4)
		KEY_RIGHT: select((cursor+1)%4)
		KEY_SPACE: listen()
		KEY_ENTER,KEY_KP_ENTER: leave(true)
		KEY_R: original()
		KEY_ESCAPE: leave(false)

func original():
	if game.service.mailbag.motif:
		pattern.clear()
		leave(true)

func leave(keep: bool):
	if not game.site_work: return
	stop()
	voice.stop()
	set_process(false)
	var ui = game.desk
	if keep:
		ui.s.mailbag.motif = pattern.duplicate()
		game.store_progress()
	game.site_work = null
	rack.queue_free()
	hide()
	queue_free()
	ui.controls.show()
	game.mail_view()
	ui.s.mailbag.read(ui,index)
