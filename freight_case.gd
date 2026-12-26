extends "res://model.gd"

const Sign = preload("res://loading_sill.gd")
const Stories = preload("res://tour_stories.gd")
const STEP := Vector3(.162,.092,0)
const DEPTH := .31
var frame: Transform3D
var ui
var dock: Control
var strip: PanelContainer
var title: Label
var story: Label
var action: Button
var marker
var selected := 0
var ranks := []
var targets := {}
var target := -1
const Pairs = preload("res://freight_pairs.gd")
var notes := {}
var pair := {}
var unpainted := {}
var lit := -1

# Case slots keep construction order. Translate to the current freight
# queue only when a shared departure is booked or still attainable.
func find_meetings(t):
	var at: Array = t.cursor
	var possible := 0
	for line in t.plan:
		if t.star_at(at,line): possible |= 1<<at[1]
		at = t.advance(at,line)
	var solver = preload("res://reunion_train.gd").new()
	for mask in solver.routes(t,at,{},true): possible |= mask
	for i in 9:
		if possible&(1<<i):
			var call: Array = t.queues[1][i]
			targets[6*call[1]+call[2]] = i

func center(i: int) -> Vector3:
	return STEP*Vector3(i%3-1,1-floori(i/3.),0)

func build(desk):
	ui = desk
	var game = ui.game
	var c = ui.s.council
	notes = Pairs.notes(c)
	if c.tour.meetings and not c.finished(): find_meetings(c.tour)
	frame = game.camera.global_transform
	game.visit_dock = self
	part(Vector3(0,0,-.016),Vector3(.523,.313,.03),"47231c")
	for side in [-1,1]:
		part(Vector3(0,.146*side,.002),Vector3(.523,.021,.014),"944123")
		part(Vector3(.25*side,0,.002),Vector3(.021,.284,.014),"944123")
		part(Vector3(0,.15*side,.01),Vector3(.518,.003,.004),BRASS)
		part(Vector3(.254*side,0,.01),Vector3(.003,.30,.004),BRASS)
		for y in [-.144,.144]:
			part(Vector3(.249*side,y,.011),Vector3(.012,.012,.005),BRASS,Vector3(0,0,PI/4))
	var counts := [0,0,0]
	for i in 9:
		var p := center(i)
		part(p,Vector3(.157,.087,.007),"ad6033")
		part(p+Vector3.BACK*.003,Vector3(.151,.081,.005),"1c3336" if i<c.built.size() else "372923")
		if i>=c.built.size(): continue
		var town: int = c.built[i]
		var rank: int = counts[town]
		ranks.append(rank)
		counts[town] += 1
		p.z = .009
		var first: int = groups[0].size()
		match town:
			0: Sign.iron(self,p,rank)
			1: Sign.produce(self,p,rank)
			2: Sign.theatre(self,p,rank)
		if rank>=c.orders.sent[town].size():
			unpainted[6*town+rank] = range(first,groups[0].size())
			for j in unpainted[6*town+rank]: groups[0][j][1] = linear_paint("546465")
		elif not c.tour.freight_stars: selected = i
		if c.tour.freight_stars&(1<<(6*town+rank)):
			selected = i
			for turn in 2:
				part(p+Vector3(.062,.025,.002*turn),Vector3(.015,.015,.004),BRASS,Vector3(0,0,turn*PI/4))
	finish(true)
	for child in get_children(): child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker = preload("res://model.gd").new()
	add_child(marker)
	for side in [-1,1]:
		marker.part(Vector3(0,side*.042,.008),Vector3(.158,.004,.005),"ffdf82")
		marker.part(Vector3(side*.077,0,.008),Vector3(.004,.085,.005),"ffdf82")
	marker.finish()
	for child in marker.get_children(): child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var depth: float = game.distance*DEPTH
	game.camera.attributes.dof_blur_near_distance = depth*.6
	global_transform = Transform3D(frame.basis.scaled(Vector3.ONE*depth*1.38),frame*Vector3(0,game.camera.v_offset+.002*depth,-depth))
	dock = ui.controls.get_node("StationDock")
	dock.hide()
	strip = ui.panel(ui.controls,"142425f5",9)
	var column := VBoxContainer.new()
	strip.add_child(column)
	var row := HBoxContainer.new()
	column.add_child(row)
	title = ui.label(row,"",18,ui.HONEY,true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"←",step.bind(-1),ui.GREEN)
	ui.button(row,"→",step.bind(1),ui.GREEN)
	action = ui.button(row,"",open_job,ui.RED)
	ui.button(row,"Esc    Ledger",ui.open.bind("works_ledger"),ui.GREEN)
	for b in row.get_children():
		if b is Button: b.focus_mode = Control.FOCUS_NONE
	story = ui.label(column,"",17,ui.CREAM)
	step(0)

# Retint just the unearned relief in the existing box batch. Paint the
# actual sign only after the order is delivered.
func point_to(key: int):
	if lit==key: return
	if unpainted.has(lit):
		for part_id in unpainted[lit]: batches[0].set_instance_color(part_id,linear_paint("546465"))
	lit = key
	if unpainted.has(lit):
		for part_id in unpainted[lit]: batches[0].set_instance_color(part_id,linear_paint("53ddcc"))

func step(delta: int):
	selected = posmod(selected+delta,ranks.size())
	marker.position = center(selected)
	var c = ui.s.council
	var town: int = c.built[selected]
	var rank: int = ranks[selected]
	pair = {}
	point_to(-1)
	target = -1
	var sent: Array = c.orders.sent[town]
	title.text = "%d / %d    •    "%[selected+1,ranks.size()]+c.NAMES[town]+"    /    "+c.orders.shipment(town,rank)
	if rank>=sent.size():
		action.text = "Return    Take order"
		story.text = "Deliver this order to paint the sign." if rank==sent.size() else "First deliver "+c.orders.shipment(town,sent.size())+" from "+c.NAMES[town]+"."
		return
	title.text += "  →  "+c.NAMES[sent[rank]]
	action.text = "Return    Work orders"
	story.text = Stories.LOAD[town][rank]
	var key := town*6+rank
	var loader: int = sent[rank] if c.orders.returns[town]&(1<<rank) else town
	if c.tour.freight_stars&(1<<key):
		var exchange: Array = Stories.MEETING[town][rank]
		story.text = "★ "+c.NAMES[loader]+" crew    “"+exchange[0]+"”    “"+exchange[2 if c.orders.returns[town]&(1<<rank) else 1]+"”"
	elif notes.has(key):
		if notes[key].has("met"):
			story.text = "On track    /    "+notes[key].met+"    •    Pin this shipment on the loading board after opening nine works."
		else:
			pair = notes[key]
			if pair.ready: point_to(6*pair.source+pair.rank)
			story.text = Pairs.cue(pair)+"    /    "+pair.reward
			action.text = "Return    Review order" if pair.ready else "Return    Building plan"
	elif key in targets:
		target = targets[key]
		action.text = "Return    Plan meeting"
		story.text += "    •    ★ Unlock a winter pull at "+c.NAMES[loader]+"."

func open_job():
	var c = ui.s.council
	var town: int = c.built[selected]
	var rank: int = ranks[selected]
	if rank>=c.orders.sent[town].size():
		c.orders.offer(ui,town)
	elif pair: Pairs.follow(ui,pair)
	elif target>=0:
		ui.chapter.board.loads.begin(ui,target)
	else: ui.open("work_orders")

func handle(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var camera = ui.game.camera
		var p := to_local(camera.project_position(event.position,ui.game.distance*DEPTH))
		for i in ranks.size():
			var diff := (p-center(i)).abs()
			if diff.x<STEP.x*.5 and diff.y<STEP.y*.5: step(i-selected)
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_LEFT: step(-1)
		KEY_RIGHT: step(1)
		KEY_ENTER,KEY_KP_ENTER: open_job()
		KEY_ESCAPE: ui.open("works_ledger")
		_:
			var i: int = event.keycode-KEY_1
			if i in range(ranks.size()): step(i-selected)

func advance(_delta):
	pass

func dismiss():
	ui.game.camera.attributes.dof_blur_near_distance = ui.game.distance*.74
	hide()
	strip.hide()
	strip.queue_free()
	dock.show()
	queue_free()
