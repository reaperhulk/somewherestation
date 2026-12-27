extends "res://model.gd"

# An independent cable railway on the eastern rim of Silver Bend.
# All dimensions below are relative to the railhead at the village stop.
const START := Vector3(7.19,2.40,-13.27)
const PAINT := ["953425","286044","264f7c"]
const NAMES := ["Iron Gap","Apple Ridge","Players’ Rest"]
const IVORY := "ffe2a8"
const STEP := 4.8
const Car = preload("res://transfer_car.gd")
var stops := []
var cart := Car.new()
var cargo
var local_run
var yard
var trip := -1
var clock := 0.
var duration := 0.
var overlay: CanvasLayer
var caption: Button
var back := ""
var view := []
var loaded := false
var porches: Node3D
var passenger := false
var paused := false
var dwell := 1.5

var postbox

func decorate(c):
	var shifts = c.connections
	if postbox and (not c.cable.best[3] or postbox.letters!=c.cable.letters or postbox.town!=c.cable.post_office(c.built)):
		postbox.free()
		postbox = null
	if not postbox and c.cable.best[3]:
		postbox = preload("res://mesa_post.gd").new()
		add_child(postbox)
		postbox.build(self,c)
	var n := mini(3,shifts.number-1+int(shifts.history.size()==8))
	if n==(porches.count if porches else 0): return
	if porches:
		porches.free()
		porches = null
	if n:
		porches = preload("res://mesa_porches.gd").new()
		add_child(porches)
		porches.build(stops,STEP,n)

func rider(town: int,party: bool):
	cargo.hands(Vector3(.076,0,.036),[0,1,3][town])
	var p := Vector3(.045,0,.236)
	if party:
		for tier in [[.055,.257,"f2c375"],[.113,.27,IVORY],[.16,.182,"cc7a40"],[.213,.194,IVORY]]:
			cargo.part(p+Vector3.UP*tier[0],Vector3(tier[1],.031 if tier[2]==IVORY else .09,tier[1]),tier[2],Vector3.ZERO,1)
		for x in [-.05,0,.05]: cargo.part(p+Vector3(x,.245,0),Vector3.ONE*.052,"b82e20",Vector3.ZERO,2)
	else:
		cargo.part(p+Vector3.UP*.119,Vector3(.385,.238,.132),PAINT[town])
		for x in [-.12,.12]:
			cargo.part(p+Vector3(x,.12,0),Vector3(.036,.25,.142),"dea163")
			cargo.part(p+Vector3(x,.155,.079),Vector3(.058,.044,.013),BRASS)
		cargo.part(p+Vector3.UP*.267,Vector3(.121,.058,.037),WOOD)

static func itinerary(sites: Array) -> Array:
	var seen := [0,0,0]
	var result := []
	for town in sites:
		seen[town] += 1
		if seen[town]==2: result.append(town)
	return result

func build(order: Array):
	stops = order
	position = START
	var length := STEP*stops.size()
	var span := length+1.94
	var base := Vector3(.81+span*.5,0,-1.73)
	for edge in [[-4.51,.35,.4,"452620"],[-4.39,.048,.31,"ca864a"],[-4.32,.09,.12,"a66532"],[-3.9,.8,0.,"ac5735"],[-3.39,.24,0.,"db8d55"]]:
		part(base+Vector3.UP*edge[0],Vector3(span,edge[1],8.+edge[2]),edge[3])
	var rocks := []
	var brush := preload("res://flora.gd").new()
	brush.rng.seed = 1887
	for i in stops.size():
		var x := (i+1)*STEP
		rocks.append([x-.51,-1.36,1.71,2.04,3.16,16])
		rocks.append([x-1.84,-4.08,1.68,1.38,5.27+.4*i,18])
		rocks.append([x-.25,-4.58,1.24,.94,4.26,14])
		for j in 45:
			var size := brush.rng.randf_range(.22,.69)
			brush.plant(Vector3(x-brush.rng.randf_range(-.69,3.93),-3.29,brush.rng.randf_range(-5.4,2.)),size,size,[2,3,4,5][j%4])
		halt(Vector3(x,0,0),stops[i])
	# The terminal stands against the last outcrop. A new extension
	# moves the outcrop beyond the new buffer stop.
	rocks.append([length+1.61,-2.42,1.06,1.18,5.89,16])
	rocks.append([length+1.95,-.79,.69,.9,3.91,14])
	var cliffs := preload("res://mesas.gd").new()
	cliffs.mesh = cliffs.cast(rocks)
	cliffs.position.y = -3.27
	add_child(cliffs)
	add_child(brush)
	brush.upload()
	for side in [-1,1]:
		var mid := Vector3(length*.5,0,.221*side)
		part(mid+Vector3.DOWN*.187,Vector3(length+1.4,.175,.115),WOOD)
		part(mid+Vector3.DOWN*.028,Vector3(length+1.4,.056,.046),"989693",Vector3.ZERO,0,2)
		part(Vector3(length*.5,.09,0)+Vector3.RIGHT*side*(length*.5+.78),Vector3(.117,.18,.71),WOOD)
	part(Vector3(length*.5,-.027,0),Vector3(length+1.32,.023,.023),"514540",Vector3.ZERO,5,2)
	for i in range(-2,4+20*stops.size()):
		part(Vector3(.24*i,-.08,0),Vector3(.108,.054,.79),"895033",Vector3.ZERO,5)
	for i in 4*stops.size():
		var p := Vector3(1.19+1.2*i,-.346,0)
		part(p,Vector3(.18,.16,1.04),"895033")
		for side in [-1,1]:
			var head: Vector3 = p+Vector3.BACK*.38*side
			var foot := p+Vector3(0,-2.96,.69*side)
			strut(head,foot,.122,WOOD,0)
			if i>0: strut(head,foot+Vector3.LEFT*1.2,.074,"9a582e",0)
		part(p+Vector3.DOWN*1.64,Vector3(.17,.093,1.25),WOOD)
	finish()
	for batch in get_children():
		if batch is MultiMeshInstance3D and not batch.cast_shadow: batch.visibility_range_end = 24.
	add_child(cart)
	cart.part(Vector3(0,.242,0),Vector3(1.29,.102,.722),WOOD,Vector3.ZERO,0,DECKING,9)
	for side in [-1,1]:
		for axle in [-.437,.437]:
			var hub := Vector3(axle,.12,.221*side)
			cart.part(hub,Vector3(.24,.081,.24),IRON,Vector3(PI/2,0,0),1)
			cart.part(hub,Vector3(.083,.131,.083),BRASS,Vector3(PI/2,0,0),1)
		cart.part(Vector3(0,.244,.36*side),Vector3(1.31,.134,.033),PAINT[stops[0]])
		cart.part(Vector3(0,.304,.36*side),Vector3(1.31,.021,.045),IVORY)
		cart.part(Vector3(.622*side,.417,0),Vector3(.049,.25,.75),PAINT[stops[0]])
	for i in 4:
		cart.part(Vector3(-.408+i*.272,.237,.387),Vector3(.028,.028,.015),BRASS)
	cart.part(Vector3(0,.248,.39),Vector3(.21,.174,.021),BRASS)
	cart.part(Vector3(0,.248,.404),Vector3(.107,.107,.012),PAINT[stops[0]],Vector3(0,0,PI/4))
	cart.hands(Vector3(-.374,.296,0),4)
	cart.finish(true)

func halt(p: Vector3,town: int):
	var paint: String = PAINT[town]
	var q := p+Vector3(-.49,.19,-1.65)
	part(q+Vector3.DOWN*.089,Vector3(2.47,.178,2.31),"ad6c38",Vector3.ZERO,0,DECKING,18)
	for x in [-1.1,1.1]:
		for z in [-.98,.98]:
			part(q+Vector3(x,-1.84,z),Vector3(.155,3.43,.155),WOOD)
			if z>0: part(q+Vector3(x,.78,z),Vector3(.092,1.56,.092),paint)
	part(q+Vector3(0,.756,-.332),Vector3(2.24,1.51,1.38),paint,Vector3.ZERO,0,DECKING,16)
	for side in [-1,1]:
		part(q+Vector3(0,1.635,.59*side),Vector3(2.57,.094,1.239),ROOF,Vector3(.255*side,0,0))
		part(q+Vector3(0,1.569,1.155*side),Vector3(2.58,.102,.08),IVORY)
		part(q+Vector3(.779*side,.788,.37),Vector3(.54,.672,.067),IVORY)
		for row in [-1,1]:
			for col in [-1,1]:
				part(q+Vector3(.779*side+.118*col,.788+.148*row,.408),Vector3(.201,.257,.026),"304852",Vector3.ZERO,5,15)
	part(q+Vector3(0,.612,.384),Vector3(.681,1.224,.07),WOOD,Vector3.ZERO,0,DECKING,6)
	# Door pull, hinges and diagonal braces below the porch.
	part(q+Vector3(.232,.61,.435),Vector3(.038,.148,.03),BRASS,Vector3.ZERO,5)
	for y in [.24,.97]:
		part(q+Vector3(-.246,y,.425),Vector3(.194,.055,.021),IRON,Vector3.ZERO,5)
	for side in [-1,1]:
		part(q+Vector3(.885*side,1.021,.978),Vector3(.052,.493,.049),WOOD,Vector3(0,0,-.79*side),5)
		part(q+Vector3(1.099*side,.109,.98),Vector3(.145,.224,.145),IVORY)
	part(q+Vector3(0,1.352,1.011),Vector3(2.29,.339,.072),paint)
	var sign := Label3D.new()
	sign.text = NAMES[town].to_upper()
	sign.position = q+Vector3(0,1.355,1.052)
	sign.font_size = 58
	sign.pixel_size = .0034
	sign.modulate = Color(IVORY)
	sign.outline_size = 0
	sign.double_sided = false
	sign.visibility_range_end = 16.
	add_child(sign)
	if town==0:
		part(q+Vector3(-.75,1.94,-.47),Vector3(.316,1.51,.317),"854634")
		part(q+Vector3(-.75,2.65,-.47),Vector3(.397,.143,.397),IVORY)
	elif town==1:
		for i in 7:
			part(q+Vector3((i-3)*.32,1.16,.755),Vector3(.32,.04,.807),IVORY if i%2 else paint,Vector3(.22,0,0),5)
	else:
		for i in 5: part(q+Vector3((i-2)*.343,1.674,1.16),Vector3(.115,.115,.05),BRASS,Vector3(0,0,PI/4),5)

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("High Mesa    /    Silver Bend")
	if c.built.size()<9: ui.copy("A town’s second work adds a stop at the end of this line. Collect one supply at the first stop, two at the second or three at the third. Choose one run between openings.").custom_minimum_size.x = 655
	var free: bool = c.built.size()<9 and not c.peddler.collected
	if free: ui.label(ui.sheet,c.name_for(c.goal())+" needs    /    "+c.quantities(c.missing(c.goal())),17,ui.INK,true)
	elif c.built.size()<9:
		if c.report.begins_with("Return local    •"):
			var missing: Array = c.missing(c.goal())
			ui.label(ui.sheet,c.report,17,ui.GREEN,true)
			ui.copy(c.name_for(c.goal())+(" still needs "+c.quantities(missing) if missing.max() else " has all its supplies")+". Sightseeing is free.")
		else: ui.copy("Load delivered. Sightseeing is free until the next work opens.")
	for i in stops.size():
		var town: int = stops[i]
		var gain := [0,0,0]
		gain[town] = i+1
		var title: String = "%d    "%(i+1)+NAMES[town]+"    /    "+c.NAMES[town]+"    •    "+("+"+c.quantities(gain) if free else "Ride")
		if c.connections.fee(town):
			title += "    •    Passengers +$%d"%c.connections.fee(town)
		ui.button(ui.sheet,title,take_car.bind(ui,i),ui.GREEN).name = "MesaStop%d"%i
	if free and stops.size()>1:
		var terms := []
		for i in range(stops.size()-2,-1,-1):
			terms.append(NAMES[stops[i]]+" ×"+str(2 if c.built.count(stops[i])>=3 else 1))
		ui.button(ui.sheet,"R    Return local    /    Load at "+NAMES[stops.back()]+"\nTrade on the way back    •    "+"    →    ".join(terms),local_train.bind(ui),ui.RED)
		ui.copy("At each stop you can swap one lot for local supplies. A town’s third work doubles its offer. This ride uses your one collection.")
	if c.built.size()==9:
		var f = c.cable
		ui.copy("Free rides above. Freight costs one span per loaded crossing. Four works add a space. Sponsor pays +$1, plus $1 for gold.").custom_minimum_size.x = 655
		var bonuses := []
		for town in 3: bonuses.append(c.NAMES[town]+" +$%d"%f.pay[town])
		ui.label(ui.sheet,"Freight    /    "+"    •    ".join(bonuses),16,ui.GREEN,true)
		for i in 3:
			var name: String = ["F","G","T"][i]+"    "+f.TITLES[i]+"    /    "+c.NAMES[stops[i%stops.size()]]
			if f.best[i]: name += "    •    Best %d spans"%f.best[i]
			if f.job==i: name += "    •    Resume"
			ui.button(ui.sheet,name,freight.bind(ui,i),ui.RED if f.job==i or (f.job<0 and f.best.find(0)==i) else ui.INK).disabled = f.job>=0 and f.job!=i
		if f.mail_open():
			var town: int = f.post_office(c.built)
			var where: String = NAMES[town] if town in stops else "Depot coach"
			var note := "Resume" if f.job==3 else "Best %d spans"%f.best[3] if f.best[3] else "Mail stays on top"
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			if postbox: ui.button(row,"O    Post office    %d/3"%f.letters.size(),postbox.visit.bind(ui),ui.GREEN)
			ui.button(row,"N    Last mail    /    "+c.NAMES[town]+" at "+where+"    •    "+note,freight.bind(ui,3),ui.RED if f.job==3 or not f.best[3] else ui.INK).disabled = f.job not in [-1,3]
		var accessible: bool = c.connections.ready(c)
		var hint := "P    Mesa connections    /    Shift %d"%c.connections.number if accessible else "Passenger shifts need the closing tour and one freight job"
		ui.button(ui.sheet,hint,ui.open.bind("mesa_connections"),ui.GREEN).disabled = not accessible
		if f.job>=0: ui.button(ui.sheet,"X    Discard unfinished load",release_job.bind(ui),ui.INK)
	var title := "Railway map" if back=="atlas" else "Peddler trains" if back=="peddler" else "Works ledger" if back else "Back to the railway"
	ui.button(ui.sheet,"Esc    "+title,leave.bind(ui),ui.INK)

func leave(ui):
	if back: ui.open(back)
	else: ui.close()

func freight(ui,i: int):
	var c = ui.s.council
	if c.built.size()!=9 or ui.page!="mesa_line" or i not in range(4) or (i==3 and not c.cable.mail_open()) or c.cable.job not in [-1,i] or yard: return
	preload("res://mesa_yard.gd").new().build(ui,i)

func release_job(ui):
	var f = ui.s.council.cable
	if ui.page!="mesa_line" or f.job<0: return
	f.job = -1
	f.reset()
	f.distance.clear()
	ui.game.store_progress()
	ui.open("mesa_line")

func open(ui):
	back = ui.page
	ui.open("mesa_line")

func local_train(ui):
	var c = ui.s.council
	if stops.size()<2 or c.built.size()>=9 or c.peddler.collected or yard: return
	take_car(ui,stops.size()-1,true)

func take_car(ui,i: int,local := false):
	if trip>=0 or i not in range(stops.size()) or ui.page!="mesa_line": return
	var g = ui.game
	var town: int = stops[i]
	view = [g.focus,g.distance,g.yaw,g.pitch,g.follow]
	ui.close()
	g.leave_porch()
	g.reset_view()
	ui.hide()
	trip = i
	clock = 0.
	duration = 2.+1.36*(trip+1)
	overlay = CanvasLayer.new()
	g.add_child(overlay)
	if local:
		local_run = preload("res://mesa_local.gd").new()
		add_child(local_run)
		local_run.start(g,self)
		return
	caption = ui.button(overlay,"",arrive.bind(g),ui.INK)
	caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	caption.offset_left = -285
	caption.offset_right = 285
	caption.offset_top = -75
	caption.offset_bottom = -24
	cargo = Car.new()
	cart.add_child(cargo)
	var premium: int = ui.s.council.connections.fee(town)
	passenger = premium>0
	dwell = 3.6 if passenger else 1.5
	if passenger: rider(town,premium==2)
	else:
		match town:
			0: cargo.billet(Vector3.ZERO)
			1: cargo.harvest(Vector3.ZERO,i)
			2: cargo.hands(Vector3.ZERO,2)
	cargo.scale = Vector3.ONE*.83
	cargo.position = Vector3(.236,.303,0)
	cargo.finish(true)

	g.desk_sound(preload("res://audio/bell.wav"))
	advance(g,0.)

func advance(g,delta: float):
	if local_run:
		local_run.advance(delta)
		return
	if not paused: clock += delta
	if clock>=duration*2.+dwell:
		arrive(g)
		return
	if not loaded and clock>=duration+.6:
		loaded = true

		g.desk_sound(preload("res://audio/clack.wav"))
	var t := smoothstep(0.,duration,clock)-smoothstep(duration+dwell,duration*2.+dwell,clock)
	cart.position.x = STEP*(trip+1)*t
	# Wait on the platform, move over the rail while parked, then
	# ride the deck. Express the waiting position in the car's frame.
	var u := smoothstep(duration+.19,duration+.77,clock)
	cargo.position = Vector3(.236+STEP*(trip+1)*(1.-t)*(1.-u),.19+.113*u+.117*sin(PI*u),-.906*(1.-u))
	caption.text = ("Silver Bend" if loaded else NAMES[stops[trip]])+"    •    "+("Returning" if loaded else "High Mesa")+"    /    Esc    Finish ride"
	g.focus = cart.global_position+Vector3(-.36*t,.83,-.19)
	g.distance = 4.85
	g.pitch = .38
	g.yaw = .16-.49*t
	if passenger:
		var hold := smoothstep(duration-.86,duration+.24,clock)*(1.-smoothstep(duration+dwell-.67,duration+dwell+.41,clock))
		g.focus += Vector3(-.226,.055,-.217)*hold
		g.yaw += .206*hold
		g.pitch -= .122*hold
		g.distance += .17*hold
		porches.wave(trip,minf(clock-duration+.41,duration+dwell-clock+.15))
		caption.text = NAMES[stops[trip]]+"    /    Space    "+("Resume" if paused else "Pause")+"    •    Esc    Finish"
	g.update_view()

func arrive(g):
	if trip<0: return
	var c = g.service.council
	if c.built.size()<9 and not c.peddler.collected:
		c.peddler.collected = true
		var gain := [0,0,0]
		if local_run: gain = local_run.gain
		else: gain[stops[trip]] = trip+1
		for i in 3: c.stock[i] += gain[i]
		c.report = ("Return local" if local_run else NAMES[stops[trip]])+"    •    +"+c.quantities(gain)
		g.store_progress()
	g.focus = view[0]
	g.distance = view[1]
	g.yaw = view[2]
	g.pitch = view[3]
	g.follow = view[4]
	if passenger: porches.wave(trip,0.)
	paused = false
	passenger = false
	trip = -1
	loaded = false
	cart.position.x = 0.
	if local_run:
		local_run.hide()
		local_run.queue_free()
		local_run = null
	else: cargo.queue_free()
	overlay.hide()
	overlay.queue_free()
	g.desk.show()
	g.refresh()
	g.update_view()
	g.desk.open("mesa_line")
