extends "res://model.gd"

# A hand-held tinplate teaching model. Only two mesh batches are needed
# for the case and all six cars. Each notch exchanges one pair of cars.
const CREAM := "ffe8af"
const GOLD := "e6a449"
const EDGE := "431e16"
const INK := "192428"
const STEP := 1.16
var town: int
var order: Array
var origin := []
var pieces := []
var elapsed := 0.
var reversed := false
var running := false
var frame: Transform3D
var strip: PanelContainer
var dock: Control
var key: Button
var puzzle
var playing := false
var panel: VBoxContainer
var result: Label
var buttons := []
var prior := []
var studs := 0

func block(p: Vector3,w: float,h: float,d: float,color: String,angle := 0.):
	part(p,Vector3(w,h,d),color,Vector3(0,0,angle),5,2)

func disc(p: Vector3,r: float,color: String):
	part(p,Vector3(r,.013,r),color,Vector3(PI/2,0,0),1,2)

func build(g,source: int):
	town = source
	var c = g.service.council
	order = c.winter.PAIRING[source]
	var paint = g.landmarks[source].TRIM
	block(Vector3(0,0,-.048),1.44,.692,.091,EDGE)
	block(Vector3.ZERO,1.403,.652,.018,"233a38")
	for side in [-1,1]:
		block(Vector3(0,side*.331,.019),1.454,.056,.058,"9a4a24")
		block(Vector3(0,side*.356,.022),1.47,.016,.07,GOLD)
		block(Vector3(.704*side,0,.018),.056,.644,.062,"994420")
		block(Vector3(.671*side,0,.029),.013,.613,.042,GOLD)
		for y in [-.33,.33]:
			disc(Vector3(.702*side,y,.054),.031,GOLD)
			block(Vector3(.702*side,y,.062),.016,.004,.003,EDGE,.56)
	for row in 2:
		var y := .152-row*.298
		block(Vector3(0,y-.116,.029),1.342,.019,.036,GOLD)
		for i in 3:
			var p := Vector3((i-1)*.433,y,.052)
			origin.append(p)
			var first := [groups[5].size(),groups[1].size()]
			var coat: String = paint[source if row==0 else c.home]
			block(p,.375,.153,.055,coat)
			block(p+Vector3(0,.085,0),.406,.029,.074,INK)
			if row==0: block(p+Vector3(0,.084,.038),.346,.015,.008,CREAM)
			block(p+Vector3(0,.098,.001),.395,.008,.077,GOLD)
			block(p+Vector3(0,-.069,.024),.398,.023,.033,INK)
			block(p+Vector3(0,-.057,.033),.389,.006,.018,GOLD)
			for side in [-1,1]:
				block(p+Vector3(side*.17,.006,.03),.012,.127,.012,GOLD)
				block(p+Vector3(side*.117,.006,.03),.01,.15,.01,GOLD,side*.52)
				var wheel := p+Vector3(side*.129,-.074,.034)
				disc(wheel,.068,INK)
				disc(wheel+Vector3.BACK*.01,.045,"ae6124")
				disc(wheel+Vector3.BACK*.02,.022,GOLD)
			block(p+Vector3(0,.006,.032),.13,.103,.012,EDGE)
			for n in i+1:
				block(p+Vector3((n-i*.5)*.039,.006,.041),.025,.025,.008,CREAM,PI/4)
			var car := []
			for k in 2:
				var shape := 5 if not k else 1
				for j in range(first[k],groups[shape].size()):
					car.append([shape,j,groups[shape][j][0]])
			pieces.append(car)
	studs = groups[5].size()
	puzzle = c.winter.tin
	puzzle.prepare(order)
	for i in puzzle.COUNT:
		block(Vector3((i-3)*.073,0,.03),.037,.037,.022,EDGE,PI/4)
	finish(true)
	enamel()
	for child in get_children(): child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame = g.camera.global_transform
	var depth: float = g.distance*.63
	global_transform = Transform3D(frame.basis.scaled(Vector3.ONE*depth*.58),frame*Vector3(0,g.camera.v_offset-.011*depth,-depth))
	# A small fill in the shade of the Cottonwood pantry.
	if town==1:
		var lamp := OmniLight3D.new()
		add_child(lamp)
		lamp.position = Vector3(-.12,.18,.96)
		lamp.omni_range = 1.6*depth*.58
		lamp.light_specular = 0.
		lamp.light_energy = .38*depth*depth
		lamp.light_color = Color("ffe6ca")
	var ui = g.desk
	dock = ui.controls.get_node("StationDock")
	dock.hide()
	strip = ui.panel(ui.controls,"142425f5",9)
	var row := HBoxContainer.new()
	strip.add_child(row)
	var title = ui.label(row,c.NAMES[town]+" to "+c.NAMES[c.home]+"    •    "+c.winter.EXCHANGE[town],18,ui.HONEY,true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key = ui.button(row,"Space    Wind up",wind,ui.RED)
	key.custom_minimum_size.x = 192
	ui.button(row,"Tab    Put away",c.winter.visit.bind(ui,town),ui.GREEN)
	ui.button(row,"Return    Winter freight",ui.open.bind("winter"),ui.GREEN)
	ui.button(row,"P    Puzzles",choose.bind(KEY_P),ui.GREEN)
	for button in row.get_children():
		if button is Button: button.focus_mode = Control.FOCUS_NONE
	set_process(false)

func _exit_tree():
	if is_instance_valid(strip):
		strip.hide()
		strip.queue_free()
	if is_instance_valid(dock): dock.show()

func wind():
	if running: return
	elapsed = 0.
	running = true
	key.disabled = true
	set_process(true)
	get_parent().desk_sound(preload("res://audio/clock.wav"),1.2)

func _process(delta: float):
	if playing:
		slide(delta)
		return
	var old := int(elapsed/STEP)
	elapsed = minf(3.*STEP,elapsed+delta)
	for i in range(old,mini(3,int(elapsed/STEP)+1)):
		var u := clampf(elapsed/STEP-i,0.,1.)
		var mix := smoothstep(.18,.82,u)
		var rise := smoothstep(0.,.18,u)-smoothstep(.82,1.,u)
		var a: int = order[i]
		var b := i+3
		var shift: Vector3 = (origin[b]-origin[a])*(1.-mix if reversed else mix)
		# The carriers pass on separate planes and bow apart at mid-stroke.
		shift += Vector3(.12,.074,0)*sin(PI*mix)
		move_car(a,shift+Vector3.BACK*.116*rise)
		move_car(b,-shift+Vector3.BACK*.224*rise)
	if int(elapsed/STEP)>old: get_parent().desk_sound(preload("res://audio/clack.wav"),.88+.13*old)
	if elapsed>=3.*STEP:
		reversed = not reversed
		running = false
		key.disabled = false
		key.text = "Space    Rewind" if reversed else "Space    Wind up"
		set_process(false)

func move_car(index: int,offset: Vector3):
	for item in pieces[index]:
		batches[item[0]].set_instance_transform(item[1],item[2].translated(offset))

func enamel():
	for i in puzzle.COUNT:
		batches[5].set_instance_color(studs+i,linear_paint([EDGE,"bdcad1","ffbf36"][puzzle.mark(i)]))

func handles(code: int) -> bool:
	return code==KEY_P or (playing and code in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_Z,KEY_R,KEY_H,KEY_N,KEY_SPACE,KEY_ESCAPE])

func controls():
	var ui = get_parent().desk
	panel = VBoxContainer.new()
	strip.add_child(panel)
	result = ui.label(panel,"",17,ui.HONEY,true)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	panel.add_child(row)
	var actions := [KEY_1,KEY_2,KEY_3,KEY_4,KEY_Z,KEY_R,KEY_H,KEY_N,KEY_P]
	var titles := ["1   Top ←","2   Bottom →","3   Top %d ↔ bottom 1"%(order[0]+1),"4   Trade all","Z   Undo","R   Reset","H   Hint","N   Next","P   Back"]
	for i in actions.size():
		var b = ui.button(row,titles[i],choose.bind(actions[i]),ui.GREEN if i<4 else ui.RED if i==7 else ui.INK)
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.append(b)

func refresh_case():
	var n: int = puzzle.level
	var target: int = puzzle.distances[puzzle.starts[n]]
	var count: int = puzzle.moves.size()
	var score := "Case %d / %d    •    %d moves    /    Par %d"%[n+1,puzzle.COUNT,count,target]
	var won: bool = puzzle.board==puzzle.GOAL
	if won:
		result.text = score+"    •    "+("Gold    •    Perfect run" if count==target else "Silver    •    Reset to try for gold")+"    /    N    Next case"
	else:
		var c = get_parent().service.council
		result.text = score+"    •    "+c.NAMES[town]+" stripes on top    •    Both rows    1   2   3 diamonds"
	for i in 4: buttons[i].disabled = won
	buttons[4].disabled = not count
	buttons[6].disabled = won
	enamel()

func place(at: Array):
	for i in 6:
		move_car(at[i],origin[i]-origin[at[i]])

func choose(code: int):
	if running: return
	if code in [KEY_P,KEY_ESCAPE]:
		if not panel: controls()
		playing = not playing
		strip.get_child(0).visible = not playing
		panel.visible = playing
		reversed = false
		key.text = "Space    Wind up"
		place(puzzle.board if playing else puzzle.GOAL)
		if playing: refresh_case()
		return
	if not playing or code==KEY_SPACE: return
	if code==KEY_H:
		if puzzle.board!=puzzle.GOAL:
			var action: int = puzzle.hints[puzzle.board]
			result.text = "Try "+buttons[action].text+"    •    %d moves left on the shortest route    /    H    Hint"%puzzle.distances[puzzle.board]
		return
	prior = puzzle.board
	if code in [KEY_N,KEY_R]:
		if code==KEY_N: puzzle.level = (puzzle.level+1)%puzzle.COUNT
		puzzle.moves = []
		puzzle.board = puzzle.starts[puzzle.level]
		place(puzzle.board)
		refresh_case()
	else:
		if code==KEY_Z:
			if not puzzle.moves: return
			puzzle.moves.pop_back()
			puzzle.board = puzzle.replay(puzzle.level,puzzle.moves)
		else:
			if puzzle.board==puzzle.GOAL: return
			puzzle.play(code-KEY_1)
		for b in buttons: b.disabled = true
		running = true
		elapsed = 0.
		set_process(true)
	get_parent().store_progress()

func slide(delta: float):
	elapsed += delta
	var full: bool = puzzle.board.find(prior[0])>=3 and puzzle.board.find(prior[1])>=3
	var duration := .32 if full else .48
	for i in 6:
		var car: int = prior[i]
		var dest: int = puzzle.board.find(car)
		if dest==i: continue
		var delay := duration*(maxi(i,dest)-3) if full else 0.
		var t := clampf((elapsed-delay)/duration,0.,1.)
		var mix := smoothstep(.17,.83,t)
		var lift := smoothstep(0.,.17,t)-smoothstep(.83,1.,t)
		var offset: Vector3 = origin[i].lerp(origin[dest],mix)-origin[car]
		# The returning car lifts clear of its neighbours on the ratchet.
		var height := .23 if dest<i else .115
		if i/3==dest/3: height = .23 if absi(dest-i)==2 else .115
		move_car(car,offset+Vector3.BACK*height*lift)
	if elapsed<duration*(3 if full else 1): return
	set_process(false)
	running = false
	for b in buttons: b.disabled = false
	refresh_case()
	get_parent().desk_sound(preload("res://audio/atlas_bell.wav") if puzzle.board==puzzle.GOAL else preload("res://audio/clack.wav"),1.1)
