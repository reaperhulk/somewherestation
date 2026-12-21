extends TextureRect

const Model = preload("res://model.gd")
const Track = preload("res://table_track.gd")
const SIZE := Vector2(768,416)
const UNIT := 128.
const PITCH := 1.05
const CREAM := Color("fff0c8")
const DARK := Color("193334")
const STOPS := ["cd4930","286c99"]
const INK := ["d14d2b","ecb12f","246591","b46533"]
var ui
var pia
var track: Track
var view := SubViewport.new()
var blocks := []
var train := []
var toys := []
var marks := []
var route := Curve3D.new()
var status: Label
var run: Button
var help: Button
var replay := false
var running := false
var arrived := false
const SPEED := 1.39
const START := .995
const HOP := .46
var elapsed := 0.
var metres := 0.
var picked := 0
var highlight := -1

static func center(i: int) -> Vector3:
	return Vector3(i%3-1,0,i/3-1)

static func port(side: int) -> Vector3:
	return Vector3(0,0,-.5).rotated(Vector3.UP,-side*PI*.5)

static func point(entry: int, exit: int, t: float) -> Vector3:
	var a := port(entry)
	var b := port(exit)
	if (entry+2)%4==exit: return a.lerp(b,t)
	return a+b-b.slerp(a,t)

func rails(m,entry: int,exit: int):
	var n := 12 if (entry+2)%4!=exit else 8
	for j in n:
		var a := point(entry,exit,float(j)/n)
		var b := point(entry,exit,float(j+1)/n)
		var delta := b-a
		var rot := Vector3(0,-atan2(delta.z,delta.x),0)
		var mid := (a+b)*.5
		m.part(mid+Vector3.UP*.001,Vector3(delta.length()*(1.39 if n==12 else 1.01),.01,.31),"855333",rot)
		if n==8 or j%2==0: m.part(mid+Vector3.UP*.015,Vector3(.056,.029,.276),"663827",rot)
		for side in [-1,1]:
			var rail := mid+Vector3(0,.04,side*.083).rotated(Vector3.UP,rot.y)
			m.part(rail,Vector3(delta.length()*(1.28 if n==12 else 1.02),.029,.023),"ffd48a",rot)

func build(desk,stage: int):
	ui = desk
	pia = ui.s.birds.pia
	track = Track.new(stage)
	replay = pia.days.size()==4
	if not replay and pia.tables[stage]: track.resume(pia.tables[stage])
	ui.heading("Pia’s model railway    /    "+("Replay " if replay else "Ticket ")+str(stage+1))
	ui.sheet.add_child(self)
	expand_mode = EXPAND_IGNORE_SIZE
	custom_minimum_size = SIZE
	view.size = Vector2i(SIZE)*(1 if ui.game.quality==0 else 2)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	texture = view.get_texture()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 6.
	camera.position = Vector3(0,0,6).rotated(Vector3.RIGHT,-PITCH)
	camera.rotation.x = -PITCH
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = DARK
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("ffecd9")
	camera.environment.ambient_light_energy = .54
	view.add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-.92,-.64,0)
	light.light_energy = 1.14
	light.shadow_enabled = true
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance = 10.
	view.add_child(light)
	var base := Model.new()
	view.add_child(base)
	for layer in [[-.22,5.97,3.25,"743f2a"],[-.14,5.92,3.2,"dda759"],[-.082,5.87,3.16,"18514a"]]:
		base.part(Vector3.UP*layer[0],Vector3(layer[1],.078,layer[2]),layer[3])
	for i in 9:
		var block := Model.new()
		view.add_child(block)
		block.position = center(i)
		block.rotation.y = -track.turns[i]*PI*.5
		block.part(Vector3.DOWN*.032,Vector3(.964,.058,.964),"b57a42" if i%2==0 else "c08a51")
		rails(block,0,1 if track.curve[i] else 2)
		block.finish()
		blocks.append(block)
	for side in [-1,1]:
		var z := end_z(side)
		base.part(Vector3(2.21*side,-.017,z),Vector3(1.42,.043,.31),"6b4830")
		for j in 11:
			base.part(Vector3(side*(1.56+j*.126),.01,z),Vector3(.061,.04,.29),"874f33")
		for dz in [-.083,.083]:
			base.part(Vector3(2.21*side,.04,z+dz),Vector3(1.42,.029,.023),"ffd48a")
		for j in 2:
			var p := Vector3(side*2.76,0,(2*j-1)*1.4)
			base.part(p,Vector3(.102,.078,.102),base.BRASS,Vector3.ZERO,1)
			base.part(p+Vector3.UP*.04,Vector3(.075,.006,.017),base.IRON,Vector3(0,.71,0))
	# The clinic platform sits on the open side of the arrival line.
	var platform := Vector3(2.38,0,end_z(1)+(.46 if end_z(1)<=0 else -.46))
	base.part(platform,Vector3(.83,.13,.51),"ca974c")
	base.part(platform+Vector3.UP*.2,Vector3(.62,.29,.37),"fbdb92")
	for j in 2:
		base.part(platform+Vector3(.16*(2*j-1),.22,0),Vector3(.114,.162,.39),"206064")
		base.part(platform+Vector3(0,.411,.12*(2*j-1)),Vector3(.756,.056,.32),"b53d26",Vector3(.51*(2*j-1),0,0))
	base.part(platform+Vector3(.18,.457,.08),Vector3(.092,.207,.093),"973325")
	base.part(platform+Vector3(.18,.564,.08),Vector3(.122,.032,.123),base.BRASS)
	base.part(platform+Vector3.UP*.49,Vector3(.79,.027,.037),"ffd481")
	for side in [-1,1]:
		for j in 7:
			base.part(platform+Vector3((j-3)*.105,.421,.12*side),Vector3(.013,.061,.315),"8a2b20",Vector3(.51*side,0,0))
	# A carved hedge frames the little stop.
	for j in 3:
		var tree := Vector3(1.72+.115*j,0,platform.z+.145*(j%2))
		base.part(tree+Vector3.UP*.109,Vector3(.117,.366,.112),"446130",Vector3.ZERO,2)
		base.part(tree+Vector3.UP*.285,Vector3(.102,.167,.102),"607539",Vector3.ZERO,2)
	base.finish()
	for i in 3: car(i)
	for i in 2:
		var bird := Model.new()
		view.add_child(bird)
		var k: int = ui.s.birds.order[pia.HOOKS[stage][i]]
		bird.part(Vector3.ZERO,Vector3(.15,.12,.13),INK[k],Vector3.ZERO,2)
		bird.part(Vector3(.059,.056,0),Vector3.ONE*.092,INK[k],Vector3.ZERO,2)
		bird.part(Vector3(.106,.051,0),Vector3(.048,.023,.027),"ffca62")
		bird.part(Vector3(.072,.07,0),Vector3(.018,.018,.089),"221810")
		bird.part(Vector3(-.085,.018,0),Vector3(.092,.035,.065),INK[k],Vector3(0,0,-.4))
		for side in [-1,1]:
			bird.part(Vector3(-.013,.018,side*.048),Vector3(.112,.067,.056),["803920","bd6d14","193659","854325"][k],Vector3(0,0,-.24),2)
		bird.finish()
		toys.append(bird)
	status = ui.label(ui.sheet,"",17,ui.INK)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	run = ui.button(row,"Run train    /    Space",start,ui.RED)
	help = ui.button(row,"Fit one rail    /    H",hint)
	var back = ui.button(row,"Tickets    /    Esc",leave,ui.INK)
	for button in [run,help,back]: button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_train()

func end_z(side: int) -> float:
	return center(track.PATHS[track.stage][0 if side<0 else -1]).z

func car(i: int):
	var m := Model.new()
	view.add_child(m)
	m.part(Vector3(0,.136,0),Vector3(.301,.052,.196),"593527")
	for j in [-1,1]:
		for side in [-1,1]:
			var wheel := Vector3(.092*j,.101,.092*side)
			m.part(wheel,Vector3(.094,.022,.094),m.IRON,Vector3(PI/2,0,0),1)
			m.part(wheel,Vector3(.045,.026,.045),m.BRASS,Vector3(PI/2,0,0),1)
	if i==0:
		m.part(Vector3(.043,.221,0),Vector3(.139,.212,.139),"23665e",Vector3(0,0,PI/2),1)
		m.part(Vector3(.125,.221,0),Vector3(.15,.03,.15),m.BRASS,Vector3(0,0,PI/2),1)
		m.part(Vector3(.091,.307,0),Vector3(.066,.14,.066),m.IRON,Vector3.ZERO,1)
		m.part(Vector3(.091,.369,0),Vector3(.094,.037,.094),m.BRASS,Vector3.ZERO,1)
		m.part(Vector3(-.089,.244,0),Vector3(.114,.173,.195),"ae3823")
		m.part(Vector3(-.089,.268,0),Vector3(.072,.071,.199),"212728")
		m.part(Vector3(-.089,.345,0),Vector3(.154,.028,.24),"21504a")
	else:
		m.part(Vector3.UP*.184,Vector3(.274,.084,.191),STOPS[i-1])
		m.part(Vector3.UP*.229,Vector3(.284,.019,.202),"ffc367")
		m.part(Vector3.UP*.24,Vector3(.249,.008,.164),STOPS[i-1])
	m.finish()
	train.append(m)

func reset_train():
	route.clear_points()
	route.bake_interval = .02
	var z := end_z(-1)
	route.add_point(Vector3(-2.87,0,z))
	route.add_point(Vector3(-1.5,0,z))
	elapsed = 0.
	metres = START
	picked = 0
	for i in 2:
		toys[i].transform = Transform3D(Basis.IDENTITY,perch(i))
	status.text = "Turn tiles with 1–9 or a click. Pick up the coach bird first, then freight. Finish at the clinic."
	position_cars()
	set_process(false)

func perch(i: int) -> Vector3:
	return center(track.STOPS[track.stage][i])+Vector3(.325,.086,.305)

func position_cars():
	for i in 3:
		var at := metres-.342*i
		var p := route.sample_baked(at)
		var tangent := route.sample_baked(at+.04)-route.sample_baked(at-.04)
		train[i].position = p
		train[i].rotation.y = -atan2(tangent.z,tangent.x)
		if i>0 and i<=picked: toys[i-1].transform = train[i].transform.translated(Vector3.UP*.306)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()

func spin(i: int, fit := false):
	if running or arrived or i not in range(9): return
	if fit: track.turns[i] = track.target[i]
	else: track.turn(i)
	blocks[i].rotation.y = -track.turns[i]*PI*.5
	highlight = i if fit else -1
	reset_train()
	run.grab_focus()
	if not replay:
		pia.tables[track.stage] = track.turns.duplicate()
		ui.game.store_progress()
	ui.game.desk_sound(preload("res://audio/clack.wav"))

func hint():
	if running or arrived: return
	if track.trace():
		run.grab_focus()
		status.text = "The rails connect. Run the train."
	else: spin(track.hint(),true)

func start():
	if arrived:
		leave()
		return
	if running: return
	reset_train()
	track.trace()
	marks.clear()
	highlight = -1
	for leg in track.route:
		for j in range(1,17):
			route.add_point(center(leg[0])+point(leg[1],leg[2],j/16.))
			if j==8 and marks.size()<2 and leg[0]==track.STOPS[track.stage][marks.size()]:
				marks.append(route.get_baked_length())
	if track.fault<0: route.add_point(Vector3(2.78,0,end_z(1)))
	running = true
	status.text = "On the way to the clinic…"
	set_process(true)

func _process(delta):
	if not running or not is_visible_in_tree() or ui.page!="table_track": return
	var end := route.get_baked_length()-.17
	elapsed += delta
	# Deduct one dwell per pickup. Even a long frame crosses each chime once.
	var travel := elapsed
	var hop := -1.
	for i in marks.size():
		var arrival: float = (marks[i]+.342*(i+1)-START)/SPEED
		if travel<arrival: break
		if travel<arrival+HOP:
			hop = (travel-arrival)/HOP
			travel = arrival
			break
		travel -= HOP
		if picked<=i:
			picked += 1
			ui.game.desk_sound(preload("res://audio/atlas_bell.wav"),.87+.19*picked)
	metres = minf(end,START+travel*SPEED)
	position_cars()
	if hop>=0. and metres<end:
		var landing: Transform3D = train[picked+1].transform.translated(Vector3.UP*.306)
		var launch := Transform3D(Basis.IDENTITY,perch(picked))
		toys[picked].transform = launch.interpolate_with(landing,smoothstep(0.,1.,hop)).translated(Vector3.UP*.27*sin(hop*PI))
	if metres<end: return
	running = false
	set_process(false)
	if track.fault>=0:
		highlight = track.fault
		status.text = "Check tile %d. Turn it or a neighboring rail, then try again."%(highlight+1)
		queue_redraw()
		return
	arrived = true
	if not replay:
		pia.tables[track.stage] = track.turns.duplicate()
		pia.days.append(0)
		pia.solved = false
		ui.game.store_progress()
	status.text = "Both birds are at the clinic." if replay else "Both birds arrived. Pia has a letter for you."
	run.text = "Tickets" if replay else "Read letter    /    Space"
	help.disabled = true
	run.grab_focus()

func leave():
	set_process(false)
	ui.open("window_trains")

func handle(event):
	if event.keycode in range(KEY_1,KEY_9+1): spin(event.keycode-KEY_1)
	elif event.keycode==KEY_H: hint()
	elif event.keycode==KEY_SPACE: start()
	elif event.keycode==KEY_ESCAPE: leave()

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var tile := Vector2i(((event.position*SIZE/size-SIZE*.5)/Vector2(UNIT,UNIT*sin(PITCH))+Vector2(1.5,1.5)).floor())
		if Rect2i(0,0,3,3).has_point(tile):
			accept_event()
			spin(tile.x+tile.y*3)

func ink(at: Vector2,value: String):
	draw_string(ThemeDB.fallback_font,at,value,HORIZONTAL_ALIGNMENT_CENTER,154,17,CREAM)

func _draw():
	draw_set_transform(Vector2.ZERO,0.,size/SIZE)
	for i in 9:
		var p := SIZE*.5+Vector2(i%3-1,i/3-1)*Vector2(UNIT,UNIT*sin(PITCH))
		var at := p-Vector2(46,38)
		if i==highlight: draw_rect(Rect2(p-Vector2(62,54),Vector2(124,108)),CREAM,false,4.)
		draw_circle(at,14.,DARK)
		draw_string(ThemeDB.fallback_font,at+Vector2(-5,6),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,16,CREAM)
	for i in 2:
		var k: int = ui.s.birds.order[pia.HOOKS[track.stage][i]]
		var y := 63. if (end_z(-1 if i==0 else 1)>0) else 327.
		var x := 11. if i==0 else 601.
		draw_rect(Rect2(x,y-26,154,63),DARK)
		ink(Vector2(x,y),("Coach" if i==0 else "Freight")+"   •   "+str(track.STOPS[track.stage][i]+1))
		ink(Vector2(x,y+24),ui.s.birds.NAMES[k]+("   ✓" if i<picked else ""))
	ink(Vector2(11.,SIZE.y*.5+end_z(-1)*UNIT*sin(PITCH)-38.),"Start  →")
	ink(Vector2(601.,SIZE.y*.5+end_z(1)*UNIT*sin(PITCH)+(-35. if end_z(1)<=0 else 54.)),"Clinic")
	draw_set_transform(Vector2.ZERO)
