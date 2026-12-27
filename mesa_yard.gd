extends CanvasLayer

# The car and platforms are the real High Mesa models. Only the shipping
# labels and the temporary crates belong to this freight session.
var g
var m
var f
var stacks := []
var mail_job := false
var source := -1
var hint := -1
var moving := -1
var timer := 0.
var approach := 0.
var haul := 0.
var from_x := 0.
var origin := Vector3.ZERO
var target := Vector3.ZERO
var box
var dock
var pressed := -1
var status: Label
var actions := []
var undo: Button
var hint_button: Button
var reset: Button
var exit: Button
var finished := false
var title := ""
var reward := ""
var view := []
const COLORS := ["b43721","277253","365eb1"]

func platform(i: int,n: int) -> Vector3:
	return Vector3(i*m.STEP+.224,.19+.301*n,-.866)

func crate(town: int):
	var model := parcel(town,1,f.job==3 and town==f.sponsor)
	m.add_child(model)
	return model

static func parcel(town: int,count := 1,mail := false) -> Node3D:
	var model := preload("res://model.gd").new()
	for i in count: add_box(model,town,i)
	if mail:
		model.part(Vector3(0,.15,.23),Vector3(.273,.182,.014),"ffebbc")
		for side in [-1,1]:
			model.part(Vector3(.065*side,.187,.24),Vector3(.157,.015,.009),"744127",Vector3(0,0,.52*side))
		model.part(Vector3(0,.147,.25),Vector3(.048,.048,.016),"a42818",Vector3(0,0,PI/4))
	model.finish()
	return model

static func add_box(model,town: int,index: int):
	var base := Vector3.UP*.302*index
	model.part(base+Vector3.UP*.145,Vector3(.421,.29,.422),COLORS[town],Vector3.ZERO,0,model.DECKING,4)
	for sign_x in [-1,1]:
		model.part(base+Vector3(.16*sign_x,.15,0),Vector3(.036,.302,.441),model.BRASS)
	for j in town+1:
		model.part(base+Vector3(.083*(j-.5*town),.148,.219),Vector3(.051,.051,.014),"fff1c9",Vector3(0,0,PI/4))

func clear():
	for pile in stacks:
		for node in pile:
			node.hide()
			node.queue_free()
	stacks.clear()

func draw_loads():
	clear()
	for i in f.capacity.size():
		var stack: int = f.stack(f.state,i)
		var pile := []
		for j in f.height(stack):
			var model = crate((stack&3)-1)
			pile.push_front(model)
			stack >>= 2
		for j in pile.size(): pile[j].position = platform(i,j)
		stacks.append(pile)
	m.cart.position.x = 0. if not f.history else m.STEP*(f.history.back()%4)

func build(ui,i: int):
	g = ui.game
	m = g.mesa_line
	f = ui.s.council.cable
	if f.job<0: f.setup(ui.s.council,i)
	mail_job = i==3
	title = f.TITLES[i]
	if i==3: title += " for "+ui.s.council.NAMES[f.sponsor]
	view = [g.focus,g.distance,g.yaw,g.pitch,g.follow]
	ui.close()
	ui.hide()
	g.leave_porch()
	g.reset_view()
	m.yard = self
	g.add_child(self)
	g.focus = m.START+Vector3(m.STEP*m.stops.size()*.5,.09,.17)
	g.distance = 18.7 if m.stops.size()==3 else 13.65
	g.pitch = .73
	g.yaw = -.06
	g.update_view()
	var top := CenterContainer.new()
	add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 14.
	var paper = ui.panel(top,ui.INK,12)
	status = ui.label(paper,"",18,ui.CREAM,true)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lower := CenterContainer.new()
	add_child(lower)
	lower.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	lower.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lower.offset_bottom = -12
	lower.offset_top = -12
	var col := VBoxContainer.new()
	lower.add_child(col)
	col.add_theme_constant_override("separation",6)
	var row := HBoxContainer.new()
	col.add_child(row)
	for j in f.capacity.size():
		var b = ui.button(row,"",choose.bind(j),ui.INK if not j else COLORS[m.stops[j-1]])
		b.custom_minimum_size.x = 270.
		b.focus_mode = Control.FOCUS_NONE
		actions.append(b)
	var tools := HBoxContainer.new()
	col.add_child(tools)
	hint_button = ui.button(tools,"H    Hint",key.bind(KEY_H),ui.INK)
	undo = ui.button(tools,"Z    Undo",key.bind(KEY_Z),ui.INK)
	reset = ui.button(tools,"X    Start over",key.bind(KEY_X),ui.INK)
	exit = ui.button(tools,"Esc    Save & leave",key.bind(KEY_ESCAPE),ui.INK)
	for b in tools.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	# Raise the depot stack to the same deck height as the other stops.
	dock = preload("res://model.gd").new()
	m.add_child(dock)
	dock.part(Vector3(.224,.027,-.866),Vector3(.68,.326,.66),"a26639",Vector3.ZERO,0,dock.DECKING,6)
	dock.finish()
	draw_loads()
	sync()
	g.store_progress()

func goods(stack: int) -> String:
	var words := []
	while stack:
		words.append("Mail" if mail_job and (stack&3)==f.sponsor+1 else f.GOODS[(stack&3)-1])
		stack >>= 2
	return " · ".join(words) if words else "Empty"

func name_of(i: int) -> String:
	return "Depot" if not i else m.NAMES[m.stops[i-1]]

func sync():
	var text := "Pick the top crate (listed first). Then choose a platform with space."
	if f.job==3: text = "Keep mail on top. Deliver it to "+name_of(1+m.stops.find(f.sponsor))+". Pick a top crate, then its destination."
	if source>=0: text = "From "+name_of(source)+"    /    Choose a destination or select again to cancel."
	if hint>=0: text = "Hint    /    "+name_of(hint/4)+" → "+name_of(hint%4)
	if moving>=0: text = name_of(moving/4)+" → "+name_of(moving%4)+"    •    Space    Finish move"
	if f.history.size()>=2048: text = "Waybill full. Undo a move or start over."
	if finished: text = reward
	var best: int = f.cost if finished else f.cost+f.distance[f.state]
	status.text = title+"    /    Spans %d    •    Gold %d"%[f.cost,f.target]+("    •    Best finish %d"%best if not finished else "")+"\n"+text
	for i in actions.size():
		var a = actions[i]
		var stack: int = f.stack(f.state,i)
		var marker := "✓ " if stack==f.stack(f.goal,i) else ""
		if i==source: marker = "◆ "
		if hint>=0 and i==hint%4: marker = "→ "
		a.text = marker+str(i+1)+"    "+name_of(i)+"    %d/%d"%[f.height(stack),f.capacity[i]]
		a.text += "\n"+goods(stack)+"\nWant    "+goods(f.stack(f.goal,i))
		a.disabled = finished or moving>=0 or (not stack if source<0 else i!=source and f.move(f.state,source,i)<0)
	hint_button.disabled = moving>=0 or finished
	undo.disabled = moving>=0 or finished or not f.history
	reset.disabled = undo.disabled
	exit.text = "Esc    Back to High Mesa" if finished else "Esc    Save & leave"

func pick(pixel: Vector2) -> int:
	var ray: Vector3 = g.camera.project_ray_normal(pixel)
	var eye: Vector3 = g.camera.project_ray_origin(pixel)
	for i in stacks.size():
		var base: Vector3 = m.global_position+Vector3(i*m.STEP,0,0)
		var area := AABB(base+Vector3(-1.84,-.16,-2.86),Vector3(2.86,2.36,3.28))
		if area.intersects_ray(eye,ray)!=null: return i
	return -1

func click(event: InputEventMouseButton):
	if event.button_index!=MOUSE_BUTTON_LEFT: return
	var i := pick(event.position)
	if event.pressed:
		pressed = i if moving<0 else -1
	else:
		if i>=0 and pressed==i: choose(i)
		pressed = -1

func choose(i: int):
	if f.history.size()>=2048 or moving>=0 or finished or i not in range(stacks.size()): return
	hint = -1
	if source<0 or source==i:
		source = -1 if source==i or not stacks[i] else i
		sync()
		return
	if f.move(f.state,source,i)<0: return
	moving = source*4+i
	box = stacks[source].back()
	origin = box.position
	target = platform(i,stacks[i].size())
	from_x = m.cart.position.x
	approach = .19+.064*absf(from_x-source*m.STEP)
	haul = .31+.26*absi(i-source)
	timer = 0.
	source = -1
	sync()

func advance(delta: float):
	if moving<0: return
	timer += delta
	var a: int = moving/4
	var b: int = moving%4
	var t := timer-approach
	var x: float = lerpf(from_x,a*m.STEP,smoothstep(0.,approach,timer))
	m.cart.position.x = lerpf(x,b*m.STEP,smoothstep(.35,.35+haul,t))
	var deck: Vector3 = m.cart.position+Vector3(.224,.309,0)
	var u := smoothstep(0.,.35,t)
	var v := smoothstep(.35+haul,.70+haul,t)
	box.position = origin.lerp(deck,u).lerp(target,v)+Vector3.UP*.31*(sin(PI*u)+sin(PI*v))
	if t<.70+haul: return
	stacks[b].append(stacks[a].pop_back())
	box.position = target
	f.play(moving)
	moving = -1
	if f.state==f.goal:
		finished = true
		var sponsor: int = f.sponsor
		var story: String = f.STORIES[f.job]
		f.complete()
		reward = ("Gold    •    " if f.cost==f.target else "")+g.service.council.NAMES[sponsor]+" freight +$%d"%f.pay[sponsor]+"\n"+story
		g.desk_sound(preload("res://audio/bell.wav"))
	else:
		g.desk_sound(preload("res://audio/clack.wav"))
	g.store_progress()
	sync()

func key(code: int):
	if code==KEY_ESCAPE:
		if moving>=0: advance(10.)
		close()
		return
	if moving>=0:
		if code==KEY_SPACE: advance(10.)
		return
	if finished: return
	if code-KEY_1 in range(stacks.size()):
		choose(code-KEY_1)
		return
	if code==KEY_H:
		hint = f.hint()
		source = hint/4
	elif code==KEY_Z or code==KEY_X:
		source = -1
		hint = -1
		if code==KEY_Z: f.undo()
		else: f.reset()
		draw_loads()
		g.store_progress()
	sync()

func close():
	dock.queue_free()
	clear()
	m.cart.position.x = 0.
	m.yard = null
	g.focus = view[0]
	g.distance = view[1]
	g.yaw = view[2]
	g.pitch = view[3]
	g.follow = view[4]
	hide()
	queue_free()
	g.desk.show()
	g.refresh()
	g.update_view()
	g.desk.open("mesa_line")
