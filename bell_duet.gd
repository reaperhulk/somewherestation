extends PanelContainer

const TUNES := [
	[[0,1,2],[2,1,0,1],[0,2,1,2,0]],
	[[2,0,1],[1,2,2,0],[2,1,0,2,1]]
]
const Bells = preload("res://stage_bells.gd")
var game
var winter
var dock
var frame: Transform3D
var hint: Label
var train: String
var site
var bells
var record_button: Button
var leave_button: Button
var recording := false
var draft := []
var buttons := []
var player := AudioStreamPlayer.new()
var song := AudioStreamPlayer.new()
var phrase := []
var showing := false
var index := 0
var beat := 0.
var glow := 0.
var lit := -1

func build(ui):
	game = ui.game
	winter = ui.s.council.winter
	train = ui.s.council.NAMES[winter.fiddle_line]
	game.porch_music.silence()
	site = game.landmarks[2]
	bells = site.chimes
	bells.stop(site)
	game.focus = site.to_global(Bells.CENTER+Vector3.UP*.18)
	game.yaw = -.065
	game.pitch = .23
	game.distance = 2.22
	game.update_view()
	frame = game.camera.global_transform
	game.visit_dock = self
	dock = ui.controls.get_node("StationDock")
	dock.hide()
	ui.controls.add_child(self)
	add_child(player)
	add_child(song)
	player.stream = Bells.SAMPLE
	player.volume_db = -10.
	song.stream = load("res://audio/fiddle_%d_2.ogg"%(winter.fiddle_line-4))
	song.volume_db = -14.
	add_theme_stylebox_override("panel",ui.box("142425f5",9))
	var column := VBoxContainer.new()
	add_child(column)
	hint = ui.label(column,"",17,ui.CREAM,true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	column.add_child(row)
	for i in 3:
		buttons.append(ui.button(row,["1    Low","2    Middle","3    High"][i],answer.bind(i),Bells.PAINT[i]))
	ui.button(row,"Space    Replay",play,ui.INK)
	record_button = ui.button(row,"R    Record",record_call,ui.RED)
	leave_button = ui.button(row,"Return    Freight",back,ui.INK)
	for b in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	play()

func record_call():
	if winter.verse<3: return
	song.stop()
	recording = true
	draft = []
	showing = false
	light(-1)
	record_button.text = "R    Clear"
	leave_button.text = "Esc    Cancel"
	update_draft()

func update_draft():
	var score := []
	for i in 4: score.append(str(draft[i]+1) if i<draft.size() else "—")
	hint.text = train+"    /    Arrival call    •    "+"   ".join(score)+"    •    "+("Return saves. Esc cancels." if draft.size()==4 else "Tap four notes. Space plays them back.")
	leave_button.text = "Return    Save" if draft.size()==4 else "Esc    Cancel"

func play():
	record_button.visible = winter.verse==3
	if recording:
		if draft:
			showing = true
			phrase = draft.duplicate()
			index = 0
			beat = .08
		return
	if winter.verse==3:
		hint.text = train+"    •    "+("Silver Bend passengers now pay $3 extra. Play along!" if winter.supplied.size()==3 else "Refill one gold shunt per run. After winter, +$3 for Silver Bend passengers.")
		hint.text += "    R    Record arrival call"
		if not game.muted and game.porch_music.level: song.play()
		return
	phrase = TUNES[winter.fiddle_line-4][winter.verse]
	showing = true
	index = 0
	beat = .65
	var prize := "$3 concert fares" if winter.supplied.size()==3 else "gold shunts"
	hint.text = "Watch, then echo the bells    •    %d / 3    •    %s earns %s"%[winter.verse+1,train,prize]

func light(i: int):
	if lit>=0:
		buttons[lit].text = ["1    Low","2    Middle","3    High"][lit]
	bells.light(site,i)
	lit = i
	if i<0: return
	glow = .39
	buttons[i].text = "★    %d    ★"%(i+1)
	if not game.muted and game.porch_music.level:
		player.pitch_scale = Bells.PITCH[i]
		player.play()

func advance(delta: float):
	if lit>=0:
		glow -= delta
		if glow<=0.: light(-1)
		else:
			bells.press(site,(.39-glow)/.31)
	if not showing: return
	beat -= delta
	if beat>0.: return
	if index==phrase.size():
		showing = false
		index = 0
		if not recording: prompt()
	else:
		light(phrase[index])
		index += 1
		beat = .43 if recording else .64

func prompt():
	hint.text = "Your turn    •    Tap the bells in order    •    %d of %d notes    /    Take your time"%[index,phrase.size()]

func answer(i: int):
	if showing: return
	light(i)
	if recording:
		if draft.size()<4: draft.append(i)
		update_draft()
		return
	if winter.verse==3: return
	if i!=phrase[index]:
		index = 0
		hint.text = "Try this verse again from the start    •    Space to hear it again"
		return
	index += 1
	if index==phrase.size():
		winter.verse += 1
		game.store_progress()
		play()
	else: prompt()

func handle(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1,KEY_2,KEY_3: answer(event.keycode-KEY_1)
			KEY_SPACE: play()
			KEY_R: record_call()
			KEY_ESCAPE: cancel()
			KEY_ENTER,KEY_KP_ENTER:
				if not recording or draft.size()==4: back()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for i in 3:
			var p: Vector2 = game.camera.unproject_position(site.to_global(bells.anchor(i)+Vector3.UP*.05))
			if event.position.distance_to(p)<game.get_viewport().get_visible_rect().size.y*.118:
				answer(i)
				return

func back():
	if recording and draft.size()==4:
		winter.arrival_call = draft.duplicate()
		game.store_progress()
		winter.visit(game.desk,2)
		return
	cancel()

func cancel():
	if recording:
		recording = false
		showing = false
		record_button.text = "R    Record"
		leave_button.text = "Return    Freight"
		play()
	else:
		game.desk.open("winter")

func dismiss():
	player.stop()
	song.stop()
	if is_instance_valid(site): bells.stop(site)
	hide()
	dock.show()
	queue_free()
