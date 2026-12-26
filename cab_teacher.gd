extends RefCounted

const Flags = preload("res://flag_stops.gd")
const PEOPLE := ["Marta","Tomás","Mr. Bell"]
const GOALS := ["Brake within ¼ yd","Coast 3 yd, then brake on gold","X twice, then brake on gold"]
const PRIZES := ["15% stronger brakes","15% more pulling power","$3 extra per smooth stop"]
var town := -1
var coast := 0.
var first := false
var called := false
var assisted := false
var earned := false
var whistle_button: Button

func start(cab):
	town = Flags.sponsor(cab.game.service)
	if town==2:
		cab.add_key("X    Whistle",cab.sound_call,cab.game.desk.RED)
		whistle_button = cab.buttons.get_child(-1)
	reset()

func reset():
	coast = 0.
	first = false
	called = false
	assisted = false

func whistle(cab):
	if earned or town!=2 or cab.speed<=0. or assisted: return
	if not first: first = true
	else: called = true

func sample(cab,travel: float):
	if town==1 and cab.lever==cab.Lever.COAST: coast += travel

func passed(gap: float) -> bool:
	if assisted: return false
	return [absf(gap)<=.25,coast>=3.,called][town]

func collect(cab,gap: float):
	if not earned and passed(gap):
		var s = cab.game.service
		s.cab_ticket = cab.flags.transfer
		earned = true
		s.register.entries.front().notes.append(PEOPLE[town]+"’s lesson    •    "+PRIZES[town]+" on trains carrying "+s.TOWNS[town]+" passengers or freight.")
	reset()

func display(cab,aim: float):
	var waiting: bool = cab.flags.calls and not earned
	cab.scale_line.survey = waiting and town==0 and not assisted
	if whistle_button: whistle_button.visible = waiting and not assisted and not called
	if cab.speed==0. and cab.flags.picked and cab.lever==cab.Lever.BRAKE:
		# Keep the road reward after the second pickup. Both prizes are in the log.
		if cab.flags.second_bay and not cab.flags.calls: return
		if earned:
			cab.report.text = cab.game.service.TOWNS[town]+"    •    "+PRIZES[town]+" earned"
		elif not cab.flags.calls:
			cab.report.text = "Try "+PEOPLE[town]+"’s lesson at another flag"
		return
	if not waiting or cab.assist or cab.backing>0. or cab.long_stop() or assisted: return
	cue(cab,aim)

func cue(cab,aim: float):
	match town:
		0:
			cab.report.text = "Marta    •    Brake in blue    /    %.2f yd %s"%[absf(aim),"short" if aim>0 else "long"]
		1:
			cab.report.text = "Tomás    •    → Coast    %.1f / 3 yd"%coast if coast<3. else "Tomás    ✓    Brake on gold"
			if coast>=3. and aim>4. and cab.lever==cab.Lever.COAST: cab.report.text = "Tomás    ✓    ↑ Power again"
		2:
			if called:
				cab.report.text = "Mr. Bell    ✓    Brake on gold"
			else:
				var ready: bool = cab.speed>0. and cab.game.whistle_ready()
				whistle_button.disabled = not ready
				cab.report.text = ("X    Whistle again" if first else "Mr. Bell    •    X to whistle twice") if ready else "Mr. Bell    •    Wait for the whistle"
