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
var marker := Control.new()
var pressed_stop := -1
var local := false
var next := -1
var tick := -1
var heading: Label
var detail: Label
var platform: Button
var engine: Button
var scenic: Button
var touring := false
var changing := false
var shot := -2
var signing := false
var greeter := ""

func build(ui, gap):
	game = ui.game
	gap.add_child(self)
	position.y = 10
	size = Vector2(324,264)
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
	scenic = ui.button(self,"Scenic ride    /    Shift A",toggle_tour)
	scenic.position = Vector2(12,208)
	scenic.size = Vector2(300,44)
	scenic.tooltip_text = "Follow the engine and watch each stop. H hides the controls."
	# Keep the track drawing cached while only the engine changes position.
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.draw.connect(draw_engine)
	add_child(marker)
	hide()

func stop_tour():
	if changing or not touring: return
	touring = false
	shot = -2
	scenic.text = "Scenic ride    /    Shift A"

func toggle_tour():
	if touring:
		stop_tour()
		return
	if not game.moving: return
	if not visible: open()
	touring = true
	scenic.text = "Stop scenic ride    /    Shift A"
	advance_tour()
	game.update_view()

# Only change cameras on crossing a cue. A long frame or a mid-trip
# start goes straight to the current shot. No timer runs during menus.
func advance_tour():
	var seconds: float = game.journey*times.back()
	var target := -1
	for i in times.size():
		var home := i==times.size()-1
		var lead := 2.7 if home else (.95 if local else 1.45)
		# The platform changes at the stop. Stay with the train until then.
		if (signing or greeter) and not home: lead = 0.
		var tail: float = 1.1 if local else game.Branch.DWELL+.35
		# Keep the trackside view across short gaps. On the Local the
		# gap between the north curve and tunnel is only eight frames.
		var end: float = times[i]+tail
		if not home:
			var start_next: float = times[i+1]-(2.7 if i+2==times.size() else lead)
			if names[i]=="Silver Bend":
				# The lift keeps moving after the locomotive leaves.
				end = minf(start_next,times[i]+game.bend_stop.lift.END)
			if start_next-end<1.25: end = start_next
		if seconds>=times[i]-lead and seconds<end:
			target = i
			break
	if target>=0 and names[target]=="Silver Bend":
		if shot!=target:
			changing = true
			game.reset_view()
			changing = false
			shot = target
		follow_lift(seconds-times[target])
		return
	if shot==target: return
	shot = target
	changing = true
	if shot>=0:
		views[shot].call()
	else:
		game.engine_view()
	changing = false

# Look down past the rock shelf, then level out with the riders. Cut
# across the gantry once the riders clear its overhead beam.
func follow_lift(at: float):
	var rise := smoothstep(2.12,3.46,at)
	var walk := smoothstep(3.49,5.14,at)
	game.focus = Vector3(1.61,1.43+1.42*rise,-8.8-3.18*walk)
	if at<4.36:
		game.yaw = PI-.13
		game.pitch = .99-.46*rise+.22*walk
		game.distance = 5.32
	else:
		game.yaw = -.34
		game.pitch = .84
		game.distance = 6.05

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

func watch_halt():
	if signing and game.bluff.portrait:
		# Look down the platform between the tender and the end post.
		watch(Vector3(-34.92,1.55,-2.92),2.61,.09,3.02)
	elif greeter and game.bluff.picnic_guest>=0:
		var i: int = game.bluff.picnic_guest
		var places: Array = game.service.juniper.places()
		var x: float = game.bluff.Party.SPOTS[places[i]]
		if game.bluff.companion>=0:
			var center: float = (x+game.bluff.Party.SPOTS[places[game.bluff.companion]])*.5
			watch(Vector3(-34.76,1.39,.22-center),PI*.5,.13,.64)
			return
		# Stay between the coach and the guests. Move closer at either
		# end so the next guest's waving arm stays out of the shot.
		var outer := absf(x)>1.5
		var angle := .44 if outer else .345
		watch(Vector3(-34.76,1.37 if outer else 1.32,-x),
			angle if x>0 else PI-angle,.13,1.39 if outer else 1.77)
	elif greeter:
		# Keep the lens on the platform side of the coach wall. The
		# previous wide view looks straight through the parked coach.
		watch(Vector3(-34.66,.77,.06),2.75,.24,1.26)
	else:
		game.halt_view()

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
		loads.append(branch.halt_load if town=="Juniper Halt" else ("Freight" if branch.car==3 else "Passengers"))
	stops.append(project(game.branch_line().route.sample_baked(game.PARKED+distance-game.CAR_OFFSETS[branch.car],true)))

func landmark(title: String, target: Vector3, view: Callable):
	var offset: float = game.path.get_closest_offset(target)
	stops.append(project(game.path.sample_baked(offset,true)))
	names.append(title)
	loads.append("Scenic view")
	views.append(view)
	# The Local eases out of the depot and slows down on return. Invert
	# the same smoothstep used in position_train to time the locomotive.
	var fraction: float = (offset-game.PARKED)/game.path.get_baked_length()
	times.append(14.*(.5-sin(asin(1.-2.*fraction)/3.)))

func open():
	if not game.moving: return
	var line = game.branch_line()
	local = line==null
	signing = not local and line==game.bluff and line.juniper and line.signing
	greeter = ""
	if not local and line==game.bluff and line.juniper and not signing:
		var book = game.service.juniper
		if line.picnic_guest>=0:
			greeter = book.GUESTS[line.picnic_guest]
			if line.companion>=0: greeter += " and "+book.GUESTS[line.companion]
		elif book.pieces(): greeter = book.NAMES[book.namesake()]
	pressed_stop = -1
	points.clear()
	stops.clear()
	names.clear()
	views.clear()
	times.clear()
	loads.clear()
	var path: Curve3D = game.path if local else line.route
	var road := path.get_baked_points()
	bounds = Rect2(Vector2(road[0].x,road[0].z),Vector2.ZERO)
	for p in road: bounds = bounds.expand(Vector2(p.x,p.z))
	var projected := PackedVector2Array()
	for p in road: projected.append(project(p))
	points.append(projected[0])
	preload("res://map_trace.gd").trace(projected,0,projected.size()-1,points)
	if local:
		landmark("Trestle",game.TRESTLE,game.bridge_view)
		landmark("North curve",game.Bend.STOP,watch.bind(game.Bend.STOP+Vector3.UP,.69,.34,6.))
		landmark("Tunnel",Vector3(12,0,0),game.tunnel_view)
	elif line==game.flyer:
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
	elif line.juniper:
		add_stop(line,"Juniper Halt",watch_halt,line.arrival,line.stop)
	else: add_stop(line,"Red Bluff",watch.bind(WEST,PI-.39,.43,7.3),line.arrival,line.stop)
	stops.append(project(path.sample_baked(game.PARKED,true)))
	names.append("Somewhere")
	views.append(watch.bind(HOME,-.39,.31,13.))
	times.append(14. if local else line.duration)
	loads.append("Homeward")
	tick = -1
	next = -1
	show()
	sync()

func sync():
	var line = game.branch_line()
	if not game.moving or local!=(line==null):
		hide()
		return
	var seconds: float = game.journey*(14. if local else line.duration)
	var current := int(seconds*12.)
	if current==tick: return
	tick = current
	pin = project(game.cars[0].position)
	marker.position = pin
	var last := next
	# Keep the landmark selected briefly as the train rolls through.
	var hold: float = .65 if local else line.DWELL
	next = 0
	while next<times.size()-1 and seconds>=times[next]+hold: next += 1
	var remaining: float = times[next]-seconds
	var passing := remaining<=.00001 and next<times.size()-1
	if last!=next:
		platform.text = "Watch "+(greeter if greeter and next==0 else names[next])
		queue_redraw()
	if local and next<times.size()-1:
		heading.text = ("Passing " if passing else "Next   •   ")+names[next]
		detail.text = "Local    •    Rolling through" if passing else "Local    •    Pass in %d s"%ceili(remaining)
	else:
		heading.text = ("At " if passing else "Next   •   ")+names[next]
		var count := ceili(remaining+hold if passing else remaining)
		if passing and greeter:
			if " and " in greeter: detail.text = "%s wave    •    %d s"%[greeter,count]
			else: detail.text = "%s waves    •    %s    •    %d s"%[greeter,loads[next],count]
			return
		if next==0 and " and " in greeter:
			detail.text = "%s    •    %d s"%[loads[next],count]
			return
		detail.text = loads[next]+("    •    Depart in " if passing else "    •    Arrive in ")+"%d s"%count

func stop_at(at: Vector2) -> int:
	for i in stops.size():
		if at.distance_squared_to(stops[i])<=14.*14.: return i
	return -1

func _get_tooltip(at: Vector2) -> String:
	var i := stop_at(at)
	return "Watch "+(greeter if greeter and i==0 else names[i]) if i>=0 else ""

func _gui_input(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var i := stop_at(event.position)
		if event.pressed: pressed_stop = i
		else:
			if i>=0 and i==pressed_stop:
				views[i].call()
				game.update_view()
			pressed_stop = -1
		accept_event()

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("142a2bf5"))
	draw_rect(Rect2(Vector2(4,4),size-Vector2(8,8)),Color("ad8959"),false,1.)
	draw_polyline(points,PAPER,4.,true)
	draw_polyline(points,INK,1.,true)
	for i in stops.size():
		draw_circle(stops[i],7.,INK)
		draw_circle(stops[i],5.,GOLD if i==next else PAPER)
		draw_circle(stops[i],2.,INK)

func draw_engine():
	marker.draw_circle(Vector2.ZERO,8.,INK)
	marker.draw_circle(Vector2.ZERO,6.,GOLD)
	marker.draw_circle(Vector2.ZERO,3.,Color("983820"))
