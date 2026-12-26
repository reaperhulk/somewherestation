extends PanelContainer

const TUNES := [
	[[0,1,2],[2,1,0,1],[0,2,1,2,0]],
	[[2,0,1],[1,2,2,0],[2,1,0,2,1]]
]
const PAINT := ["af3531","218578","33629b"]
var game
var winter
var dock
var frame: Transform3D
var hint: Label
var train: String
var bells := []
var caps := []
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
	var site = game.landmarks[2]
	for i in 3:
		var bell = preload("res://model.gd").new()
		site.add_child(bell)
		bell.position = Vector3((i-1)*.48,.76,2.09)
		bell.part(Vector3(0,-.45,0),Vector3(.34,.62,.31),"5f3323")
		bell.part(Vector3(0,-.17,0),Vector3(.48,.09,.43),"833e25")
		bell.part(Vector3(0,-.129,0),Vector3(.48,.018,.44),bell.BRASS)
		bell.part(Vector3(0,-.108,0),Vector3(.48,.032,.45),"512e21")
		bell.part(Vector3(0,-.075,0),Vector3(.39,.041,.39),bell.IRON,Vector3.ZERO,1)
		bell.part(Vector3(0,-.044,0),Vector3(.36,.026,.36),bell.BRASS,Vector3.ZERO,1)
		bell.part(Vector3(0,.018,0),Vector3(.345,.104,.345),PAINT[i],Vector3.ZERO,1,2)
		bell.part(Vector3(0,.065,0),Vector3(.36,.031,.36),bell.BRASS,Vector3.ZERO,1)
		bell.part(Vector3(0,.071,0),Vector3(.329,.197,.329),PAINT[i],Vector3.ZERO,2)
		bell.part(Vector3(0,.178,0),Vector3(.036,.087,.036),bell.IRON,Vector3.ZERO,1)
		bell.part(Vector3(0,.218,0),Vector3(.126,.044,.126),bell.BRASS,Vector3.ZERO,2)
		for stud in i+1:
			bell.part(Vector3(.055*(stud-.5*i),-.17,.217),Vector3(.033,.033,.013),"ffda80",Vector3(0,0,PI/4))
		caps.append(bell.groups[2][1][0])
		bell.finish(true)
		bells.append(bell)
	game.focus = site.to_global(Vector3(0,.94,2.09))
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
	player.stream = preload("res://audio/atlas_bell.wav")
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
		buttons.append(ui.button(row,["1    Low","2    Middle","3    High"][i],answer.bind(i),PAINT[i]))
	ui.button(row,"Space    Replay",play,ui.INK)
	ui.button(row,"Return    Freight",back,ui.INK)
	for b in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	play()

func play():
	if winter.verse==3:
		hint.text = train+"    •    "+("Silver Bend passengers now pay $3 extra. Play along!" if winter.supplied.size()==3 else "Refill one gold shunt per run. After winter, +$3 for Silver Bend passengers.")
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
		bells[lit].batches[2].set_instance_transform(1,caps[lit])
		bells[lit].batches[2].set_instance_color(0,Color(PAINT[lit]))
		buttons[lit].text = ["1    Low","2    Middle","3    High"][lit]
	lit = i
	if i<0: return
	glow = .39
	bells[i].batches[2].set_instance_color(0,Color("ffec80"))
	buttons[i].text = "★    %d    ★"%(i+1)
	if not game.muted and game.porch_music.level:
		player.pitch_scale = [.84,1.05,1.26][i]
		player.play()

func advance(delta: float):
	if lit>=0:
		glow -= delta
		if glow<=0.: light(-1)
		else:
			var press := sin(PI*clampf((.39-glow)/.31,0.,1.))
			bells[lit].batches[2].set_instance_transform(1,caps[lit].translated(Vector3.DOWN*.032*press))
	if not showing: return
	beat -= delta
	if beat>0.: return
	if index==phrase.size():
		showing = false
		index = 0
		prompt()
	else:
		light(phrase[index])
		index += 1
		beat = .64

func prompt():
	hint.text = "Your turn    •    Tap the bells in order    •    %d of %d notes    /    Take your time"%[index,phrase.size()]

func answer(i: int):
	if showing: return
	light(i)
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
			KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE: back()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for i in 3:
			var p: Vector2 = game.camera.unproject_position(bells[i].global_position+Vector3.UP*.05)
			if event.position.distance_to(p)<game.get_viewport().get_visible_rect().size.y*.118:
				answer(i)
				return

func back():
	game.desk.open("winter")

func dismiss():
	player.stop()
	song.stop()
	for bell in bells: bell.free()
	hide()
	dock.show()
	queue_free()
