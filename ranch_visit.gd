extends "res://site_work.gd"

var caption: Label
var progress: ProgressBar
var held := -1
var trust := 0.
var wary := false
var settled := false
var rest := 0.
var elapsed := 0.
var turn := 0.
var done := false
var note: Button

func begin(g, i: int):
	game = g
	index = i
	var ui = game.desk
	ui.controls.hide()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f8",10,14))
	var stack := VBoxContainer.new()
	add_child(stack)
	stack.add_theme_constant_override("separation",6)
	caption = ui.label(stack,"Ben wants to make friends. Hold either choice. Let go if she turns away.",18,ui.CREAM,true)
	progress = ProgressBar.new()
	progress.show_percentage = false
	progress.custom_minimum_size.y = 7
	progress.add_theme_stylebox_override("fill",ui.box(ui.HONEY,3,0))
	stack.add_child(progress)
	var row := HBoxContainer.new()
	stack.add_child(row)
	row.add_theme_constant_override("separation",9)
	for n in 2:
		var b = ui.button(row,["Hold 1    Offer oats","Hold 2    Whisper"][n],func(): pass)
		b.button_down.connect(reach.bind(n))
		b.button_up.connect(release.bind(n))
		options.append(b)
	note = ui.button(row,"Return    Read Tomás’s note",leave.bind(true),ui.RED)
	note.hide()
	ui.button(row,"Esc    Back to the train",leave.bind(false),ui.INK)
	for b in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 25
	offset_right = -25
	offset_bottom = -18
	offset_top = -134
	game.reset_view()
	game.focus = Vector3(19.81,.68,1.16)
	game.distance = 3.45
	game.pitch = .27
	game.yaw = -.49
	game.update_view()
	var oats := Model.new()
	oats.position = game.cottonwood.plots.get_node("FreightTag").get_meta("palm")
	for j in 10:
		var grain := Vector3(.024 if j<7 else .009,.032 if j<7 else .042,0).rotated(Vector3.UP,j*2.7)
		oats.part(grain,Vector3(.011,.014,.026),"ffcc60",Vector3(0,j*1.1,0),2)
	oats.finish()
	sample = oats
	game.add_child(sample)
	sample.hide()

func reach(n: int):
	if done or held>=0: return
	if wary:
		rest = 0.
		held = n
		caption.text = "A little more space. Let go until she looks back."
		return
	held = n
	if pick!=n: trust = 0.
	pick = n
	sample.visible = pick==0
	options[n].modulate = Color("ffcc76")
	caption.text = "She’s coming closer. Keep holding while she looks at Ben."

func release(n: int):
	if held!=n: return
	held = -1
	options[n].modulate = Color.WHITE
	if wary: caption.text = "Give her a moment…"
	elif not done: invite()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and held>=0: release(held)

func invite():
	caption.text = "She’s listening. Hold %d again to %s."%[pick+1,"offer the oats" if pick==0 else "whisper to her"]

func _process(delta):
	if not game or not game.site_work: return
	elapsed += delta
	if wary:
		if held<0:
			rest += delta
			if rest>=.65:
				wary = false
				settled = true
				invite()
	elif held>=0 and not done:
		trust = minf(1.,trust+delta*.53)
		if not settled and trust>=.43:
			trust = .43
			wary = true
			caption.text = "She turned away. Let go and give her a moment."
		elif trust>=1.:
			befriend()
		progress.value = trust*100
	turn = move_toward(turn,.95 if wary else 0.,delta*3.6)
	var pen = game.cottonwood.plots
	var bow := lerpf(-.29,.143 if pick==0 else -.04,trust)+.03*sin(elapsed*(9. if done and pick==0 else 3.))
	pen.calf.pose(pen,bow,turn-.12+(sin(elapsed*4.)*.07 if done and pick==1 else 0.),.5*sin(elapsed*6.))

func befriend():
	var ui = game.desk
	if not ui.s.seats.choose(ui.s,index,pick): return
	done = true
	sample.hide()
	release(pick)
	game.store_progress()
	game.desk_sound(game.CHECK_MARK)
	for b in options: b.hide()
	note.show()
	caption.text = "Ben laughs. “She licked my thumb clean!”" if pick==0 else "Ben whispers his name. She leans in to hear it again."

func handle(event):
	if not event is InputEventKey or event.echo: return
	if event.keycode in [KEY_1,KEY_2]:
		var n: int = event.keycode-KEY_1
		if event.pressed: reach(n)
		else: release(n)
	elif event.pressed and event.keycode==KEY_ESCAPE: leave(false)
	elif event.pressed and done and event.keycode in [KEY_ENTER,KEY_KP_ENTER]: leave(true)

func leave(read: bool):
	if not game.site_work: return
	var pen = game.cottonwood.plots
	pen.calf.pose(pen,0.,0.,0.)
	sample.free()
	game.site_work = null
	set_process(false)
	hide()
	queue_free()
	var ui = game.desk
	ui.controls.show()
	game.show_first_site(1)
	ui.update()
	game.update_view()
	if read and done:
		ui.tag_index = index
		ui.open("home_note")
