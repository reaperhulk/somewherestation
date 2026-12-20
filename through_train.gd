extends "res://branch.gd"

const West = preload("res://red_bluff.gd")
const East = preload("res://cottonwood_line.gd")
var west: West
var east: East
const Bend = preload("res://silver_bend.gd")
var bend: Bend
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
	route = alignment(oval,west.section,east.route)
	extra = route.get_baked_length()-oval.get_baked_length()
	duration = 2.*DWELL+14.*route.get_baked_length()/oval.get_baked_length()
	add_child(rail)
	rail.build(oval,game.scenery.track,game.PARKED,game.CAR_OFFSETS,west,east)

# The departure preview needs only the rails, without instantiating
# a train or allocating the pool of wheel sounds.
static func alignment(oval: Curve3D, western: Curve3D, eastern: Curve3D) -> Curve3D:
	var path := Curve3D.new()
	for i in West.START: path.add_point(oval.get_point_position(i))
	for i in western.point_count: path.add_point(western.get_point_position(i))
	for i in range(West.END+1,eastern.point_count): path.add_point(eastern.get_point_position(i))
	return path

# Silver Bend sits on the return arc of the western route. Borrow
# both the baked curve and its existing pool of wheel sounds.
static func mail_ready(s) -> bool:
	return West.eligible(s) and s.stamps[2]>0 and 2 in s.manifest

func build_mail(game):
	west = game.bluff
	bend = game.bend_stop
	track.free()
	track = null
	rail.free()
	rail = west.rail
	route = west.route
	extra = west.extra
	duration = west.duration+DWELL

# The lift is upstream of the eastern turnout. Share the school
# train's rail mesh, wheel sounds and mileages across both stops.
func build_flyer(game):
	east = game.east
	bend = game.bend_stop
	track.free()
	track = null
	rail.free()
	rail = east.rail
	route = east.route
	extra = east.extra
	duration = east.duration+DWELL

func start(game):
	if not west:
		bend.start(game)
		east.start(game)
		active = true
		stop = bend.stop
		arrival = bend.arrival
		second_stop = east.stop
		second = east.arrival+DWELL
		return
	west.start(game)
	active = true
	stop = west.stop
	arrival = west.arrival
	if bend:
		bend.start(game)
		second_stop = bend.stop+west.extra
		second = bend.arrival+west.duration-14.
	else:
		east.start(game)
		second_stop = east.stop+west.extra
		second = east.arrival+west.duration-14.

func local_offset(progress: float, parked: float) -> float:
	if not west: return east.local_offset(progress,parked)
	return west.local_offset(progress,parked) if bend or progress<east.departure+west.extra-parked else east.local_offset(progress-west.extra,parked)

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

const SHEETS := ["brass_wire","limited","two_tickets"]
const TITLES := ["Brass Wire","The Valley Limited","Two Tickets"]
const PARTS := ["Red Bluff    /    Hammered strings","Cottonwood    /    Harmonica and flute","Duet    /    Six tickets"]

static func score(index: int) -> AudioStream:
	return load("res://audio/"+SHEETS[index]+".ogg")

static func collected(dates: Array, index: int) -> bool:
	if index==2: return dates.size()==6
	return dates.any(func(day): return (day>0)==(index==1))

static func perform(game, index: int):
	game.porch_music.begin(game,score(index))

static func music_page(ui):
	var game = ui.game
	var music = game.porch_music
	var dates: Array = ui.s.little.dates
	ui.heading("Music of the Limited")
	if dates.size()==6:
		ui.copy("Ramón threads brass wire over an empty apple crate. When the pupils play the school tune, he taps out the boxcar rhythm with two pencils.")
	else:
		ui.copy("Each passenger town brings its own tune. Keep one paid ticket for each town to hear both solos here. Collect all six to play them together.")
	for i in 3:
		var ready := collected(dates,i)
		var title: String = TITLES[i] if ready else "Waiting"
		ui.button(ui.sheet,title+"    •    "+PARTS[i],perform.bind(game,i),ui.GREEN if ready else ui.INK).disabled = not ready or music.unavailable(game)
	if game.muted or not music.level: ui.copy("Turn on Sound and Station music in Settings to listen.")
	elif game.band.playing: ui.copy("Come back when the band finishes playing.")
	ui.button(ui.sheet,"Stop music",music.silence)
	ui.button(ui.sheet,"Valley Limited",ui.open.bind("limited"),ui.INK)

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
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"Music of the Limited",ui.open.bind("limited_music")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"The Little Limited    /    %d of 6 tickets"%s.little.dates.size(),ui.open.bind("little")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Back",ui.close,ui.INK)

static func play_mail(game):
	game.porch_music.begin(game,load("res://audio/postmarks.ogg"))

static func mail_page(ui):
	var s = ui.s
	ui.heading("The Canyon Mail")
	ui.copy("Cross the creek to Red Bluff, then stop below Silver Bend. The other car opens on the far side for the cable lift. The trip earns both fares in one day.")
	ui.button(ui.sheet,"Red Bluff freight    /    Silver Bend passengers",ui.preview_route.bind(6))
	if s.level>=3:
		ui.button(ui.sheet,"Red Bluff passengers    /    Silver Bend freight",ui.preview_route.bind(2))
	else:
		ui.copy("Build the Copper Hotel to take Red Bluff passengers.")
	if s.album.selected>=0: ui.copy("Take the local for the timed photograph.")
	elif mail_ready(s):
		var cargo: bool = s.manifest[1]==0
		ui.copy("First the "+("boxcar" if cargo else "coach")+" at the dock. Then "+("passengers" if cargo else "freight")+" ride the lift into the square.")
	else: ui.copy("Choose a pair in the planner, book both fares and fill the tender.")
	var label := "Run the Mail    •    29½ seconds"
	if mail_ready(s): label += "    +$%d"%s.quote()
	ui.button(ui.sheet,label,ui.game.run_mail,ui.RED).disabled = not mail_ready(s)
	var bag = s.mailbag
	if s.celebrated:
		ui.button(ui.sheet,"Hill post office    /    %d of 4"%bag.post.dates.size(),ui.open.bind("hill_post"))
	var caption := "Mailbag    /    %d of 12 letters"%bag.total()
	if bag.selected>=0:
		caption = "Mailbag    /    "+bag.address(s,bag.selected,bag.dates[bag.selected].size())
		if mail_ready(s) and s.district.pledge<0:
			caption += "    •    On board" if bag.matches(s) else "    •    Waiting"
	ui.button(ui.sheet,caption,ui.open.bind("canyon_bag"))
	var music = ui.game.porch_music
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	var song = ui.button(row,"Listen to Two Postmarks",play_mail.bind(ui.game))
	song.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	song.disabled = music.unavailable(ui.game)
	ui.button(row,"Stop music",music.silence)
	ui.button(ui.sheet,"Back to the station",ui.close,ui.INK)
