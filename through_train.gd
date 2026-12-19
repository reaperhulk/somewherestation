extends "res://branch.gd"

const West = preload("res://red_bluff.gd")
const East = preload("res://cottonwood_line.gd")
var west: West
var east: East
var second := 0.
var second_stop := 0.

static func eligible(s) -> bool:
	return West.eligible(s) and East.eligible(s)

func build(game):
	# The two branches replace disjoint arcs of the same oval. Share
	# the laid track, keeping all samples around each turnout intact.
	west = game.bluff
	east = game.east
	track.free()
	track = null
	var oval: Curve3D = game.path
	for i in West.START: route.add_point(oval.get_point_position(i))
	for i in west.section.point_count: route.add_point(west.section.get_point_position(i))
	for i in range(West.END+1,east.route.point_count): route.add_point(east.route.get_point_position(i))
	extra = route.get_baked_length()-oval.get_baked_length()
	duration = 2.*DWELL+14.*route.get_baked_length()/oval.get_baked_length()
	add_child(rail)
	rail.build(oval,game.scenery.track,game.PARKED,game.CAR_OFFSETS,west,east)

func start(game):
	west.start(game)
	east.start(game)
	active = true
	stop = west.stop
	arrival = west.arrival
	second_stop = east.stop+west.extra
	second = east.arrival+west.duration-14.

func local_offset(progress: float, parked: float) -> float:
	return west.local_offset(progress,parked) if progress<east.departure+west.extra-parked else east.local_offset(progress-west.extra,parked)

# Keep each platform's camera and animation clock relative to its bell.
func east_time(t: float) -> float:
	return (duration*t-second+east.arrival)/east.duration

func west_time(t: float) -> float:
	return duration*t/west.duration

func mileage(t: float) -> float:
	var at := t*duration
	if at<=arrival+DWELL: return stop*smoothstep(0.,arrival,at)
	if at>=second: return lerpf(second_stop,route.get_baked_length(),smoothstep(second+DWELL,duration,at))
	# Cruise at a steady speed between the towns, with two seconds
	# to accelerate and brake. Integrate the ramps for continuous travel.
	var run := second-arrival-DWELL
	var elapsed := at-arrival-DWELL
	var remaining := run-elapsed
	var distance := elapsed-1.
	if elapsed<2.: distance = elapsed*elapsed*.25
	elif remaining<2.: distance = run-2.-remaining*remaining*.25
	return lerpf(stop,second_stop,distance/(run-2.))

static func page(ui):
	var s = ui.s
	ui.heading("The Valley Limited")
	ui.copy("One day, two stops. Leave the depot for Red Bluff, take the back cut to Cottonwood and come home over the eastern trestle.")
	ui.copy("Book one car for each town. Both stops count toward local deliveries. The fares are the same as on the local.")
	ui.button(ui.sheet,"Red Bluff freight    /    Cottonwood passengers",ui.preview_route.bind(3))
	if s.level>=3:
		ui.button(ui.sheet,"Red Bluff passengers    /    Cottonwood freight",ui.preview_route.bind(1))
	else:
		ui.copy("Open the Copper Hotel to carry passengers to Red Bluff.")
	if s.album.selected>=0: ui.copy("Take the local for the timed photograph.")
	elif eligible(s):
		ui.copy("Red Bluff takes the "+("boxcar" if s.manifest[1]==0 else "coach")+". Cottonwood takes the "+("coach." if s.manifest[1]==0 else "boxcar."))
	else: ui.copy("Check both bookings and fill the tender before departure.")
	ui.button(ui.sheet,"Run through    •    39 seconds"+("    +$%d"%s.quote() if eligible(s) else ""),ui.game.run_through,ui.RED).disabled = not eligible(s)
	ui.button(ui.sheet,"The Little Limited    /    %d of 6 tickets"%s.little.dates.size(),ui.open.bind("little"))
	ui.button(ui.sheet,"Back",ui.close,ui.INK)
