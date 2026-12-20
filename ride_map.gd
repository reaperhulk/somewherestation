extends Control

# Draw the same baked path the wheels follow. Only project the roadbed
# once when the passenger opens the map, even on the longest route.
const PAPER := Color("ffedbf")
const GOLD := Color("ffbf60")
const INK := Color("142a2b")
var game
var points := PackedVector2Array()
var stops := PackedVector2Array()
var times := []
var names := []
var loads := []
var views := []
var bounds := Rect2()
var pin := Vector2.ZERO
var next := -1
var tick := -1
var heading: Label
var detail: Label
var platform: Button
var engine: Button

func build(ui, gap):
	game = ui.game
	gap.add_child(self)
	position.y = 10
	size = Vector2(324,212)
	heading = ui.label(self,"",21,ui.CREAM,true)
	heading.position = Vector2(14,10)
	detail = ui.label(self,"",16,ui.HONEY)
	detail.position = Vector2(14,38)
	platform = ui.button(self,"Platform",visit)
	platform.position = Vector2(12,156)
	platform.size = Vector2(172,44)
	engine = ui.button(self,"Ride engine",ride,ui.RED)
	engine.position = Vector2(192,156)
	engine.size = Vector2(120,44)
	hide()

# Fixed trackside views look back at the doors from the unloading side.
# The map occupies the upper left, so keep the activity near the center.
const WEST := Vector3(-24.75,.96,4.43)
const EAST := Vector3(22.68,.99,4.29)
const LIFT := Vector3(1.55,1.84,-8.89)
const HOME := Vector3(.65,1.4,6.96)

static func near_dock(at: Vector3, target: Vector3) -> bool:
	return absf(at.x-target.x)<2.9 and absf(at.z-target.z)<1.35 and at.y<2.5

func watch(target: Vector3, bearing: float, elevation: float, distance: float):
	game.reset_view()
	game.focus = target
	game.yaw = bearing
	game.pitch = elevation
	game.distance = distance

func visit():
	if visible and next>=0:
		views[next].call()
		game.update_view()

func ride():
	if not visible: return
	game.engine_view()
	game.update_view()

func project(p: Vector3) -> Vector2:
	return Vector2(18,76)+(Vector2(p.x,p.z)-bounds.position)/bounds.size*Vector2(288,62)

func add_stop(branch, town: String, view: Callable, seconds: float, distance: float):
	names.append(town)
	views.append(view)
	times.append(seconds)
	var packet: int = game.cargo.packet
	if branch.car==3 and game.cargo.seed_job>=0 and game.branch_line()==game.flyer:
		loads.append(preload("res://seed_tray.gd").LOADS[game.cargo.seed_job])
	elif branch.car==2 and game.party.seed_job>=0 and game.branch_line()==game.flyer:
		loads.append(game.party.Garden.RIDERS[game.party.seed_job])
	elif branch.car==3 and packet>=0 and game.branch_line()==game.canyon:
		loads.append(preload("res://canyon_letters.gd").PACKETS[packet/4][packet%4])
	else:
		loads.append("Picnic" if town=="Juniper Halt" else ("Freight" if branch.car==3 else "Passengers"))
	stops.append(project(game.branch_line().route.sample_baked(game.PARKED+distance-game.CAR_OFFSETS[branch.car],true)))

func open():
	var line = game.branch_line()
	if not line: return
	points.clear()
	stops.clear()
	names.clear()
	views.clear()
	times.clear()
	loads.clear()
	var road: PackedVector3Array = line.route.get_baked_points()
	bounds = Rect2(Vector2(road[0].x,road[0].z),Vector2.ZERO)
	for p in road: bounds = bounds.expand(Vector2(p.x,p.z))
	for p in road: points.append(project(p))
	if line==game.flyer:
		add_stop(game.bend_stop,"Silver Bend",watch.bind(LIFT,PI-.32,.9,6.8),line.arrival,line.stop)
		add_stop(game.east,"Cottonwood",watch.bind(EAST,-PI+.39,.47,6.6),line.second,line.second_stop)
	elif line==game.through or line==game.canyon:
		add_stop(game.bluff,"Red Bluff",watch.bind(WEST,PI-.39,.43,7.3),line.arrival,line.stop)
		if line==game.canyon: add_stop(game.bend_stop,"Silver Bend",watch.bind(LIFT,PI-.32,.9,6.8),line.second,line.second_stop)
		else: add_stop(game.east,"Cottonwood",watch.bind(EAST,-PI+.39,.47,6.6),line.second,line.second_stop)
	elif line==game.bend_stop: add_stop(line,"Silver Bend",watch.bind(LIFT,PI-.32,.9,6.8),line.arrival,line.stop)
	elif line==game.flats:
		names.append("Cider Flats")
		views.append(watch.bind(line.FOCUS,PI-.39,.38,8.35))
		times.append(line.refill)
		loads.append("Water stop")
		stops.append(project(line.WATER))
		add_stop(game.east,"Cottonwood",watch.bind(EAST,-PI+.39,.47,6.6),line.arrival,line.stop)
	elif line==game.east: add_stop(line,"Cottonwood",watch.bind(EAST,-PI+.39,.47,6.6),line.arrival,line.stop)
	elif line.juniper: add_stop(line,"Juniper Halt",game.halt_view,line.arrival,line.stop)
	else: add_stop(line,"Red Bluff",watch.bind(WEST,PI-.39,.43,7.3),line.arrival,line.stop)
	stops.append(project(line.route.sample_baked(game.PARKED,true)))
	names.append("Somewhere")
	views.append(watch.bind(HOME,-.39,.31,13.))
	times.append(line.duration)
	loads.append("Homeward")
	tick = -1
	show()
	sync()

func sync():
	var line = game.branch_line()
	if not line:
		hide()
		return
	var seconds: float = game.journey*line.duration
	var current := int(seconds*12.)
	if current==tick: return
	tick = current
	next = 0
	while next<times.size()-1 and seconds>=times[next]+line.DWELL: next += 1
	var remaining: float = times[next]-seconds
	var stopped := remaining<=0. and next<times.size()-1
	heading.text = ("At " if stopped else "Next   •   ")+names[next]
	var count := ceili(remaining+line.DWELL if stopped else remaining)
	detail.text = loads[next]+("    •    Depart in " if stopped else "    •    Arrive in ")+"%d s"%count
	platform.text = "Watch "+names[next]
	pin = project(game.cars[0].position)
	queue_redraw()

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("142a2bf5"))
	draw_rect(Rect2(Vector2(4,4),size-Vector2(8,8)),Color("ad8959"),false,1.)
	draw_polyline(points,PAPER,4.,true)
	draw_polyline(points,INK,1.,true)
	for i in stops.size():
		draw_circle(stops[i],7.,INK)
		draw_circle(stops[i],5.,GOLD if i==next else PAPER)
		draw_circle(stops[i],2.,INK)
	draw_circle(pin,8.,INK)
	draw_circle(pin,6.,GOLD)
	draw_circle(pin,3.,Color("983820"))
