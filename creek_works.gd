extends PanelContainer

# Three timber bays between the actual bents at ties 12, 16, 20 and 24.
# Each equalizer works two hoists. No clock or charge for experimenting.
const Model = preload("res://model.gd")
const PAIRS := [[0,1],[1,2],[0,2]]
const LETTERS := ["A + B","B + C","A + C"]
const COLORS := ["","ab301e","24614f"]
const START := [-2,3,-1]
const STEP := .173
const CENTER := Vector3(-11.06,.34,5.38)
var game
var site := Node3D.new()
var bays := []
var cables := Model.new()
var anchors := []
var labels := []
var levels := START.duplicate()
var selected := 0
var caption: Label
var winches := []
var up: Button
var down: Button
var tools := HBoxContainer.new()
var finish := HBoxContainer.new()
var price := 0
var solved := false

static func cost(s) -> int:
	return s.COSTS[1]+(s.COSTS[0] if not s.level else 0)

static func available(s) -> bool:
	return s.level<2 and s.funds>=cost(s) and s.remaining(1,s.stamps)==0

static func first_crossing(s) -> bool:
	if not s.trestle_paint or s.level!=2 or s.done or s.lamp_mask()&1: return false
	return s.reminder()<0 and s.letters.draft<0 and s.introductions.invited<0 and s.album.selected<0 and s.district.pledge<0

static func frame(line: Curve3D, tie: float) -> Transform3D:
	var length := line.get_baked_length()
	return line.sample_baked_with_rotation(tie*length/roundi(length/.262))

# Bolt painted outriggers to the working bridge in its existing batches.
static func rails(model, line: Curve3D, paint: int):
	for i in range(8,25,2):
		var t := frame(line,i)
		var rot := t.basis.get_euler()
		for side in [-1,1]:
			# The two tracks share ties through the frog. Give the local
			# train a full yard to clear the first inside upright.
			if side==1 and i<20: continue
			var edge := Vector3(.975*side,0,0)
			model.part(t*Vector3(.72*side,-.075,0),Vector3(.67,.107,.094),"633320",rot)
			model.part(t*(edge+Vector3.UP*.173),Vector3(.082,.59,.079),COLORS[paint],rot)
			model.part(t*(edge+Vector3.UP*.48),Vector3(.099,.048,.103),model.BRASS,rot)
			if i<24:
				var q := frame(line,i+2)
				model.strut(t*(edge+Vector3.UP*.408),q*(edge+Vector3.UP*.408),.068,COLORS[paint],0)
				model.strut(t*(edge+Vector3.UP*.105),q*(edge+Vector3.UP*.105),.043,COLORS[paint],0)

func build_site(line: Curve3D):
	var base := Model.new()
	site.add_child(base)
	site.add_child(cables)
	for i in range(12,25,4):
		var t := frame(line,i)
		base.trestle_bent(game.scenery.valley,t,frame(line,i-4) if i>12 else Transform3D.IDENTITY,t.basis.get_euler())
	for i in range(24,28):
		var t := frame(line,i)
		var rot := t.basis.get_euler()
		base.part(t*Vector3(0,.074,0),Vector3(1.15,.08,.13),base.WOOD,rot)
		for side in [-1,1]:
			base.part(t*Vector3(.38*side,.146,0),Vector3(.06,.075,.26),"99948a",rot,0,2)
	for i in 3:
		var bay := Model.new()
		bays.append(bay)
		site.add_child(bay)
		var tie := 12+i*4
		var center := frame(line,tie+1.5)
		anchors.append(center)
		for j in 4:
			var t := frame(line,tie+j)
			var rot := t.basis.get_euler()
			bay.part(t*Vector3(0,.074,0),Vector3(1.15,.08,.13),bay.WOOD,rot)
			for side in [-1,1]:
				bay.part(t*Vector3(.38*side,.146,0),Vector3(.06,.075,.26),"98968f",rot,0,2)
				bay.part(t*Vector3(.467*side,.131,0),Vector3(.046,.041,.058),bay.IRON,rot)
		for side in [-1,1]:
			var x: float = .48*side
			var edge := Vector3(x,-.06,0)
			bay.strut(frame(line,tie-.44)*edge,frame(line,tie+3.44)*edge,.155,"7e4825",0)
			var r := center.basis.get_euler()
			# Keep the front legs entirely outside the two running lines.
			var x_post: float = 3.16 if side==1 else -.92
			var post := Vector3(x_post,0,0)
			base.part(center*post,Vector3(.114,3.03,.114),"94512b",r)
			base.part(center*(post+Vector3.UP*1.52),Vector3(.157,.096,.157),base.IRON,r)
			base.part(center*(post+Vector3.UP*.52),Vector3(.153,.072,.148),"ffbd34",r)
			base.strut(center*(post+Vector3.UP*.89),center*(post+Vector3(-.5*side,1.39,0)),.065,"5c3525",0)
			bay.part(center*Vector3(.64*side,-.065,0),Vector3(.348,.104,.133),bay.IRON,r)
			bay.part(center*Vector3(.789*side,-.053,0),Vector3(.176,.164,.183),"bc7d2e",r)
			var pulley := Vector3(.698*side,1.32,0)
			base.part(center*pulley,Vector3(.188,.195,.139),base.IRON,r)
			for face in [-1,1]:
				base.part(center*(pulley+Vector3(0,0,.079*face)),Vector3(.097,.097,.026),base.BRASS,r)
			cables.part(center*Vector3(.698*side,.65,0),Vector3(.024,1.34,.024),base.IRON,r)
		base.part(center*Vector3(1.12,1.41,0),Vector3(4.34,.14,.165),"81472a",center.basis.get_euler())
		var tag := Label3D.new()
		tag.text = ["A","B","C"][i]
		tag.font_size = 46
		tag.outline_size = 10
		tag.pixel_size = .0065
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = center.origin+Vector3.UP*1.96
		site.add_child(tag)
		labels.append(tag)
		bay.finish()
	base.finish()
	cables.finish(true)

func start(g):
	game = g
	price = cost(g.service)
	var ui = g.desk
	ui.close()
	ui.page = "creek_works"
	ui.controls.hide()
	g.reset_view()
	if g.survey: g.survey.hide()
	g.add_child(site)
	build_site(g.Bluff.west_curve(g.path))
	g.focus = CENTER
	g.distance = 7.55
	g.pitch = .29
	g.yaw = PI-.31
	g.update_view()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f8",10,12))
	var stack := VBoxContainer.new()
	add_child(stack)
	caption = ui.label(stack,"",18,ui.HONEY)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(tools)
	stack.add_child(finish)
	finish.hide()
	for row in [tools,finish]:
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation",8)
	for i in 3:
		var b = ui.button(tools,str(i+1)+"   "+LETTERS[i],select.bind(i))
		winches.append(b)
	up = ui.button(tools,"↑   Raise",shift.bind(1))
	down = ui.button(tools,"↓   Lower",shift.bind(-1))
	ui.button(tools,"H   Hint",hint)
	ui.button(tools,"R   Reset",reset)
	for i in 2:
		ui.button(finish,["1   Barn red","2   Pine green"][i],commit.bind(i+1),COLORS[i+1])
	for row in [tools,finish]:
		ui.button(row,"Esc   Leave",leave,ui.INK)
		for b in row.get_children(): b.focus_mode = Control.FOCUS_NONE
	custom_minimum_size.x = 853
	set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM,PRESET_MODE_MINSIZE,16)
	for i in 3: sync_bay(i,(3+levels[i])*STEP)
	select(0)

func select(i: int):
	selected = i
	for j in 3:
		var active: bool = j in PAIRS[i]
		winches[j].modulate = Color("ffca79") if i==j else Color.WHITE
		labels[j].text = ["A","B","C"][j]+("  ✓" if levels[j]==0 else "  %+d"%levels[j])
		labels[j].modulate = Color("ffce65") if active else Color.WHITE
	up.disabled = not can_shift(1)
	down.disabled = not can_shift(-1)
	caption.text = "Red Bluff    /    Bring all three spans to zero. Each winch moves two together."

func sync_bay(i: int, y: float):
	bays[i].position.y = y
	var center: Transform3D = anchors[i]
	for j in 2:
		var t := Transform3D(Basis.IDENTITY.scaled(Vector3(.024,1.34-y,.024)),Vector3(.698*(j*2-1),.65+y*.5,0))
		cables.batches[0].set_instance_transform(2*i+j,center*t)

func advance(delta: float):
	for i in 3:
		var y: float = bays[i].position.y
		var goal: float = (3+levels[i])*STEP
		if y!=goal: sync_bay(i,move_toward(y,goal,delta*.96))

func can_shift(by: int) -> bool:
	for j in PAIRS[selected]:
		if absi(levels[j]+by)>3: return false
	return true

func shift(by: int):
	if solved or not can_shift(by): return
	for j in PAIRS[selected]: levels[j] += by
	game.desk_sound(preload("res://audio/clack.wav"),1.13 if by>0 else .89)
	select(selected)
	if levels==[0,0,0]:
		solved = true
		tools.hide()
		finish.show()
		caption.text = "Level!    /    Choose a railing to build "+("office, " if not game.service.level else "")+"store and trestle for $%d"%price

func reset():
	levels = START.duplicate()
	select(0)

# Inverting the three pair moves gives the remaining turns for each
# winch. At a travel limit another pair must move first.
static func next_move(state: Array) -> Vector2i:
	for i in 3:
		var a: int = PAIRS[i][0]
		var b: int = PAIRS[i][1]
		var turns: int = (state[3-a-b]-state[a]-state[b])/2
		var by := signi(turns)
		if by and absi(state[a]+by)<=3 and absi(state[b]+by)<=3: return Vector2i(i,by)
	return Vector2i.ZERO

func hint():
	var move := next_move(levels)
	select(move.x)
	caption.text = "Try "+("raising " if move.y>0 else "lowering ")+LETTERS[move.x]+" one notch."

func leave():
	if game.works!=self: return
	if game.survey: game.survey.show()
	game.works = null
	site.queue_free()
	queue_free()
	game.reset_view()
	game.update_view()
	game.desk.controls.show()
	game.desk.close()

func commit(paint: int):
	var s = game.service
	if game.works!=self or not solved or not available(s) or cost(s)!=price: return
	leave()
	if s.level==0: s.improve()
	s.trestle_paint = paint
	var saved = game.act(4)
	game.focus = CENTER
	game.distance = 8.6
	game.pitch = .46
	game.yaw = .13
	game.update_view()
	if saved and first_crossing(s): game.desk.instruction.text = "Red Bluff open    /    4   Test the bridge    •    2   At the switch, head west"

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	var key: int = event.keycode
	if key==KEY_ESCAPE: leave()
	elif solved:
		if key in [KEY_1,KEY_2]: commit(key-KEY_1+1)
	elif key in [KEY_1,KEY_2,KEY_3]: select(key-KEY_1)
	elif key==KEY_UP: shift(1)
	elif key==KEY_DOWN: shift(-1)
	elif key==KEY_H: hint()
	elif key==KEY_R: reset()
