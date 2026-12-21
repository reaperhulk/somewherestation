extends RefCounted

# The register and the actual deliveries carry this invitation across saves.
# A booking, pledge or plan always has priority over the spare Depart key.
const CORRAL := 5 # Tomás and the sheet music
const ROAD := 6 # Mr. Bell and the survey stakes
const FAMILY := 2 # The Ortegas and sheet music
const DESKS := 7 # Mr. Bell and school desks
const NEIGHBORS := 3 # Tomás and roofing tin
const RETURN := 8
const OPEN_SQUARE := 14
const CONDUCT := 9
const TOUR := 10
const HARMONICA := 11
const FLUTE := 12
const GUEST := 13

static func connection(s) -> Array:
	if s.stamps==[1,0,0] and s.charter.held==[0,2,0]: return [1,2]
	if s.stamps==[0,1,0] and s.charter.held==[1,0,0]: return [2,0]
	return []

static func offer(s) -> int:
	if s.day<2 or s.day>8 or s.done or s.level>1 or s.register.entries.is_empty(): return -1
	if s.reminder()>=0 or s.letters.draft>=0 or s.introductions.invited>=0 or s.district.pledge>=0 or s.album.selected>=0: return -1
	# Three matching loads also reach [1,1,1]. Leave that independent
	# itinerary at the desk unless it started with the split first train.
	var logbook: Array = s.register.entries
	if logbook.size()!=s.day-1 or logbook.back().pair!=[0,1]: return -1
	var neighbors: bool = s.day>=3 and logbook[s.day-3].pair==[1,0]
	if s.day>=3 and not neighbors and logbook[s.day-3].pair not in [[1,2],[2,0]]: return -1
	var trip: Dictionary = logbook[0]
	if trip.day!=s.day-1: return -1
	if trip.get("train")=="bend" and s.concert:
		for i in 2:
			if s.exchange.dates[i*2]==trip.day and not s.exchange.ready(i):
				return HARMONICA+i
			if s.exchange.dates[i*2+1]==trip.day and s.exchange.ready(i): return GUEST
	if trip.get("train")!="local": return -1
	if s.day==2 and trip.pair==[0,1]:
		var pair := connection(s)
		if pair: return pair[0]*3+pair[1]
	if neighbors:
		if s.day==3:
			if s.charter.held[0]==s.charter.GOODS: return FAMILY
			if s.charter.held[1]==s.charter.PEOPLE: return DESKS
			return OPEN_SQUARE
		if s.day==4 and trip.pair in [[0,2],[2,1]]:
			if s.charter.held[2]: return RETURN
			if s.stamps[2]==1: return TOUR if s.concert else CONDUCT
		if s.day in [4,5] and trip.pair==[2,2] and s.stamps[2]==1:
			return TOUR if s.concert else CONDUCT
		return -1
	if s.day==3 and trip.pair in [[1,2],[2,0]]:
		if s.stamps==[1,1,0] and s.charter.held[2]: return RETURN
		if s.stamps==[1,1,1]: return TOUR if s.concert else CONDUCT
	if s.day==4 and trip.pair==[2,2] and s.stamps==[1,1,1]: return TOUR if s.concert else CONDUCT
	return -1

static func hint(s, action: int) -> String:
	match action:
		CORRAL: return "Take Tomás home    /    4   Open the bandstand    •    6   Roof the Ortega house"
		FAMILY: return "4   Bring the Ortegas home and stop for the band"
		DESKS: return "4   Deliver the desks and stop for the sheet music"
		OPEN_SQUARE:
			if s.rain.planted: return "4   Take the band to Silver Bend    •    2 aboard to pack Elena’s peaches"
			return "4   Take the band and its music to Silver Bend"
		ROAD: return "Deliver Marta’s stakes    /    4   Open the bandstand    •    6   Open the school"
		RETURN: return "4   Bring "+("the band" if s.charter.held[2]==s.charter.GOODS else "the sheet music")+" to Silver Bend for rehearsal"
		TOUR: return "4   Invite a guest    /    Take the band on tour"
		HARMONICA: return "Marta heard the band    /    4   Bring her harmonica to Silver Bend"
		FLUTE: return "Mrs. Reed heard the band    /    4   Bring her flute to Silver Bend"
		GUEST: return "A new voice in the square    /    4   Lead the band with your guest"
		CONDUCT: return "Silver Bend is open    /    4   Lead Mr. Bell’s band"
	return ""

static func show_offer(ui):
	var action := offer(ui.s)
	if action<0: return
	var button = ui.actions[3]
	button.disabled = false
	if action in [CORRAL,ROAD]:
		ui.neighbors_button.text = "6   Drive\n"+("Ortega house" if action==CORRAL else "Schoolhouse")
		ui.neighbors_button.show()
	if action==OPEN_SQUARE: button.text = "4   Drive\nBand + music"
	elif action in [CONDUCT,GUEST]:
		button.text = "4   Lead the band"
		if ui.game.porch_music.unavailable(ui.game): button.text = "4   Visit the band"
	elif action==TOUR: button.text = "4   Band tour"
	else:
		button.text = "4   Drive\n"+{FAMILY:"Family + music",DESKS:"Band + desks",CORRAL:"Tomás + music",ROAD:"Band + stakes",RETURN:"Finish rehearsal",HARMONICA:"Bring Marta",FLUTE:"Bring Mrs. Reed"}[action]

static func invite(ui, voice: int):
	if offer(ui.s) not in [TOUR,GUEST] or ui.game.moving: return
	if ui.s.exchange.dates[2*voice]: return
	if ui.game.conductor: ui.game.conductor.leave()
	depart(ui,ui.s.exchange.ROUTES[voice*2])

static func depart(ui, key: int):
	if key==OPEN_SQUARE: key = RETURN
	preload("res://planner.gd").reserve_plan(ui,key,-1,false)
	ui.game.drive(false,false,ui.game.Driving.Lesson.BAND if ui.s.day==2 or key in [FAMILY,DESKS] else ui.game.Driving.Lesson.NONE)
