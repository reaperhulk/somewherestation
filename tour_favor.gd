extends RefCounted

# Earn one banked winter move on the current approach. The relay or
# meeting itself is already recorded when the train leaves the station.
const TITLE := ["Brake in blue","Coast 3 yd then gold","Whistle then gold"]
const RULE := [
	"Stop within a quarter yard of the mark.",
	"Coast three yards without powering up again, then stop on gold.",
	"Whistle with X when the diamond is 4–10 yards short, then stop on gold."
]
var town: int
var coast := 0.
var called := false
var whistle: Button

static func offer(cab) -> int:
	var c = cab.game.service.council
	if c.winter.credit or c.winter.supplied.size()>=3 or cab.favor: return -1
	if cab.automatic or cab.assist or cab.crew_braking or cab.waiting>0. or cab.second_leg: return -1
	if cab.pilot or cab.order or cab.trial or cab.express or cab.school or cab.flags.calls: return -1
	if cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=10.: return -1
	var stop: int = c.tour.loading_crew()
	return stop if stop>=0 else c.tour.relay_aboard()

func begin(cab,stop: int):
	town = stop
	if town==2:
		cab.add_key("X    Whistle",cab.sound_call,cab.game.desk.RED)
		whistle = cab.buttons.get_child(-1)
	cab.instruments()

func sample(cab,travel: float):
	if town!=1: return
	if cab.lever==cab.Lever.POWER: coast = 0.
	elif cab.lever==cab.Lever.COAST: coast += travel

func signal_at(cab) -> bool:
	var gap: float = cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)
	return cab.speed>0. and gap>=4. and gap<=10.

func signal_crew(cab):
	if town==2 and signal_at(cab):
		called = true
		whistle.hide()
		cab.instruments()

func display(cab,aim: float):
	if town==0: cab.scale_line.survey = true
	if whistle and not called: whistle.disabled = not signal_at(cab) or not cab.game.whistle_ready()
	if cab.watching_wagon or cab.crew_braking: return
	# Keep the hook instructions visible while the mailbag is in reach.
	if cab.crane and not cab.crane.crossed and aim>cab.TOLERANCE:
		var cue: String = TITLE[town]
		if town==2:
			if called: cue = "Brake on gold"
			elif signal_at(cab): cue = "X    Whistle now"
			elif aim<4.: cue = "Missed call"
		elif town==1 and coast>=3.: cue = "Brake on gold"
		cab.report.text = cue+"    /    %.1f yd short"%aim
		return
	if town==0:
		if absf(aim)<=.25:
			cab.label.text = "Winter shunt    /    "+("Hold brake" if cab.lever==cab.Lever.BRAKE else "Brake now")
		elif aim>.25: cab.label.text = "Red Bluff    /    Brake in blue for a winter shunt"
		return
	if aim<=cab.TOLERANCE: return
	if town==1 and coast<3.:
		cab.label.text = "Cottonwood    /    → Coast %.1f yd more for a shunt"%maxf(.1,3.-coast)
	elif town==2 and not called:
		if signal_at(cab): cab.label.text = "Silver Bend    /    X    Whistle now"
		elif aim>10.: cab.label.text = "Silver Bend    /    Whistle at 4–10 yd short"
		else: cab.label.text = "Missed call    /    Brake for the fare"
		cab.report.text = "Diamond %.1f yd short"%aim
	else: cab.label.text = "Brake on gold for a winter shunt"

func settle(s,gap: float) -> String:
	var w = s.council.winter
	if w.credit or w.supplied.size()>=3: return ""
	if not [absf(gap)<=.25,coast>=3.,called][town]:
		return ["Outside blue","Short coast","Missed whistle"][town]+"    •    Gold fare kept"
	w.credit = true
	var note: String = s.TOWNS[town]+" crew    •    Free winter shunt earned"
	s.register.entries[0].notes.append(note)
	s.register.entries[0].notes.append([
		"Marta laid her rule beside the wheel. “A quarter yard? You could build a bridge with us.”",
		"Inés opened the top crate. “Every pear still in its little paper cup.”",
		"Mr. Bell leaned out to listen. “There’s the echo. Right on cue.”"
	][town])
	return note
