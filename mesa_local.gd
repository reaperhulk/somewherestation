extends Node3D

# One original lot per station. Slot i can only be exchanged at stop i.
# The last lot always comes home from the end of the line.
const Yard = preload("res://mesa_yard.gd")
const TALES := [
	"Marta needs the next shipment to finish the bridge.",
	"Inés has fruit packed for the valley kitchens.",
	"Mr. Bell has work tickets for the returning crew."
]
enum Phase { OUT, LOAD, RUN, OFFER, SWAP }
var game
var line
var phase := Phase.OUT
var clock := 0.
var span := 0.
var stop := -1
var loads := []
var waiting := []
var porters := []
var gain := [0,0,0]
var status: Label
var prompt: Label
var choices: HBoxContainer
var keep: Button
var trade: Button
var skip: Button

static func exchange(c,stops: Array,index: int,goods: Array) -> Array:
	var result := goods.duplicate()
	result[stops.back()] -= 1
	result[stops[index]] += 2 if c.built.count(stops[index])>=3 else 1
	return result

func start(g,m):
	game = g
	line = m
	stop = m.trip
	span = m.duration
	gain[m.stops.back()] = m.stops.size()
	var ui = g.desk
	var top := CenterContainer.new()
	m.overlay.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 16
	status = ui.label(ui.panel(top,ui.INK),"",18,ui.CREAM,true)
	var bottom := CenterContainer.new()
	m.overlay.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_top = -16
	bottom.offset_bottom = -16
	var box := VBoxContainer.new()
	ui.panel(bottom,"142925f7",12).add_child(box)
	prompt = ui.label(box,"",16,ui.HONEY)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	choices = HBoxContainer.new()
	box.add_child(choices)
	keep = ui.button(choices,"",decide.bind(false))
	trade = ui.button(choices,"",decide.bind(true),ui.RED)
	skip = ui.button(choices,"Space    Next stop",key.bind(KEY_SPACE))
	ui.button(choices,"Esc    Finish ride",m.arrive.bind(g),ui.INK)
	for b in choices.get_children():
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in m.stops.size():
		var porter := preload("res://transfer_car.gd").new()
		add_child(porter)
		porter.position = dock(i,-1.13)+Vector3.BACK*.09
		porter.hands(Vector3.ZERO,[1,2,0][m.stops[i]])
		porter.finish(true)
		porters.append(porter)
		loads.append(parcel(m.stops.back(),1,dock(stop,slot(i)-.09)))
		if i<stop:
			var town: int = m.stops[i]
			waiting.append(parcel(town,2 if ui.s.council.built.count(town)>=3 else 1,dock(i,-.07)))
	g.desk_sound(preload("res://audio/bell.wav"))
	sync()
	advance(0.)

func parcel(town: int,count: int,at: Vector3):
	var node := Yard.parcel(town,count)
	add_child(node)
	node.scale = Vector3.ONE*.55
	node.position = at
	return node

func slot(i: int) -> float:
	return .20+.257*(i-.5*line.trip)

func deck(i: int) -> Vector3:
	return line.cart.position+Vector3(slot(i),.294,0)

func dock(i: int,x: float) -> Vector3:
	return Vector3((i+1)*line.STEP+x,.19,-.876)

func quote(c,units: Array) -> String:
	var needs: Array = c.missing(c.goal())
	for i in 3: needs[i] = maxi(0,needs[i]-units[i])
	return "+"+c.quantities(units)+"\n"+("Still need "+c.quantities(needs) if needs.max() else "Supplies ready")

func sync():
	var c = game.service.council
	var place: String = line.NAMES[line.stops[stop]] if stop>=0 else "Silver Bend"
	status.text = "High Mesa    /    "+place+"    •    "+c.name_for(c.goal())
	keep.visible = phase==Phase.OFFER
	trade.visible = keep.visible
	skip.visible = not keep.visible
	if keep.visible:
		var town: int = line.stops[stop]
		prompt.text = TALES[town]
		keep.text = "1    Keep    "+quote(c,gain)
		trade.text = "2    Trade    "+quote(c,exchange(c,line.stops,stop,gain))
	else:
		prompt.text = ("Collecting    " if phase in [Phase.OUT,Phase.LOAD] else "Returning    ")+c.quantities(gain)
		skip.text = "Space    Next stop" if stop>=0 else "Space    Arrive"

func key(code: int):
	if phase==Phase.OFFER:
		if code in [KEY_1,KEY_2]: decide(code==KEY_2)
	elif code==KEY_SPACE:
		# Skip animation only. Never make an exchange for the player.
		if phase in [Phase.OUT,Phase.SWAP,Phase.LOAD]: advance(span)
		if phase==Phase.LOAD: advance(span)
		if phase==Phase.RUN: advance(span)

func decide(swap: bool):
	if phase!=Phase.OFFER: return
	if swap:
		gain = exchange(game.service.council,line.stops,stop,gain)
		phase = Phase.SWAP
		span = 1.1
		clock = 0.
		sync()
	else: depart()

func depart():
	stop -= 1
	clock = 0.
	span = 1.95
	phase = Phase.RUN
	sync()

func lift(a: Vector3,b: Vector3,t: float) -> Vector3:
	# Move across the platform above the outgoing lot before crossing
	# the rail. Keep the load clear of the driver's seat.
	var p := a.lerp(b,t)+Vector3.UP*.46*sin(PI*t)
	if b.z==0.: p.x = lerpf(a.x,b.x,smoothstep(.08,.48,t))
	return p

func advance(delta: float):
	if phase==Phase.OFFER: return
	clock = minf(span,clock+delta)
	var progress := smoothstep(0.,span,clock)
	match phase:
		Phase.OUT:
			line.cart.position.x = line.STEP*(stop+1)*progress
		Phase.LOAD:
			for i in loads.size():
				loads[i].position = lift(dock(stop,slot(i)-.09),deck(i),smoothstep(.15*(stop-i),.65+.15*(stop-i),clock))
		Phase.RUN:
			line.cart.position.x = line.STEP*(stop+2-progress)
			for i in loads.size(): loads[i].position = deck(i)
		Phase.SWAP:
			loads[stop].position = lift(deck(stop),dock(stop,.32),smoothstep(0.,.55,clock))
			waiting[stop].position = lift(dock(stop,-.07),deck(stop),smoothstep(.55,span,clock))
	for i in porters.size():
		var gap := absf(line.STEP*(i+1)-line.cart.position.x)
		porters[i].greet(4.5-2.*gap,line.cart.position)
	game.focus = line.cart.global_position+Vector3(-.41,.76,-.14)
	game.yaw = .19
	game.pitch = .43
	game.distance = 4.9
	game.update_view()
	if clock<span: return
	clock = 0.
	match phase:
		Phase.OUT:
			phase = Phase.LOAD
			span = 1.1
			game.desk_sound(preload("res://audio/clack.wav"))
		Phase.LOAD: depart()
		Phase.RUN:
			if stop<0:
				line.arrive(game)
				return
			phase = Phase.OFFER
			game.desk_sound(preload("res://audio/bell.wav"))
			sync()
		Phase.SWAP:
			loads[stop] = waiting[stop]
			game.desk_sound(preload("res://audio/clack.wav"))
			depart()
