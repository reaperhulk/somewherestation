extends "res://departure_map.gd"

# The conductor's pass already records each first departure. Read those
# punches on resume so the invitation needs no separate saved flag.
const LINES := ["west","east","bend"]
const LETTERS := [
	"The store’s first shipment is due. Come west and watch us work the dock.   — Marta",
	"From our new schoolhouse we can hear the whistle twice. Come see why.   — Mrs. Reed",
	"The bandstand is up. Look for the little cable lift below us.   — Mr. Bell"
]
var offers := {}
var tickets := {}

static func available(s) -> bool:
	if s.celebrated or s.album.selected>=0 or s.district.pledge>=0: return false
	return untried(s,2) or untried(s,1) or untried(s,0)

static func untried(s, town: int) -> bool:
	if s.town_lamps and s.lamp_mask() & (1<<town): return false
	if s.register.punches.has(LINES[town]): return false
	match town:
		0: return s.level>=2
		1: return s.stamps[1]>=2
		2: return s.stamps[2]>0
	return false

static func proposal(s, town: int) -> int:
	var best := -1
	var rank := -1
	for key in 9:
		var p := key/3
		var f := key%3
		if s.manifest[0] not in [-1,p] or s.manifest[1] not in [-1,f]: continue
		if s.reminder()>=0 and not (s.done&3) and key!=s.reminder(): continue
		if town!=f and (town!=p or (town==0 and s.level<3)): continue
		var score: int = s.charter.awards(s,p,f).size()*1000+int(p==f)*100+s.pair_quote(p,f)
		if score>rank:
			best = key
			rank = score
	return best

func show_lines(ui):
	var s = ui.s
	var jobs = ui.branch_jobs
	ui.heading("First rides    /    Day %d"%s.day)
	ui.copy("Each stop brings a lamp home for the night train. Local trains carry fares and stamps only." if s.town_lamps else "Pick a stop for a scenic ride. We’ll keep any tickets you’ve already booked.")
	var cargo := {}
	for town in [2,1,0]:
		var train: String = LINES[town]
		if not untried(s,town): continue
		var key := proposal(s,town)
		offers[train] = key
		cargo[train] = key%3 if key>=0 else town
	build(ui,offers,cargo)
	rows.custom_minimum_size.x = 522
	for train in offers:
		var town := LINES.find(train)
		var key: int = offers[train]
		var action := "Compare changes"
		var details: String = "Needs "+s.TOWNS[town]+(" freight" if town==0 and s.level<3 else " passengers or freight")
		if key>=0:
			var pair := [key/3,key%3]
			action = "Book both" if not (s.done&3) else "Book missing fare"
			if s.manifest==pair: action = "Start scenic ride" if s.done==7 else "Fill tender"
			details = "Coach to %s    /    Freight to %s    /    +$%d"%[s.TOWNS[pair[0]],s.TOWNS[pair[1]],s.pair_quote(pair[0],pair[1])]
		else:
			history[train] = "Example stop"
			if s.reminder()>=0 and not (s.done&3): action = "Compare pencil note"
		var choice = ui.button(rows,"%s    •    %s s    /    %s"%[s.TOWNS[town],jobs.TIMES[train],action],take.bind(ui,train))
		add_train(choice,train)
		ui.label(rows,details,16,ui.INK)
		var letter = ui.label(rows,LETTERS[town],16,ui.GREEN,true)
		letter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tickets[train] = s.manifest.duplicate()
	ui.button(ui.sheet,"Back to the station    /    Esc",ui.close,ui.INK)

func take(ui, train: String):
	var s = ui.s
	if not is_visible_in_tree() or ui.page!="first_rides" or ui.game.moving or not available(s): return
	var key: int = offers[train]
	if tickets[train]!=s.manifest or not untried(s,LINES.find(train)) or proposal(s,LINES.find(train))!=key: return
	if key<0:
		ui.first_target = LINES.find(train)
		ui.open("first_change")
		return
	if s.manifest!=[key/3,key%3]:
		preload("res://planner.gd").reserve_plan(ui,key,-1,false)
	elif s.done!=7:
		ui.game.act(2)
	else:
		if train in ui.branch_jobs.stops(s,false):
			ui.branch_jobs.dispatch(ui,train)
			if ui.game.moving: ui.ride_map.toggle_tour()
		return
	ui.first_target = LINES.find(train)
	ui.resume_first()

# A blocked invitation has two filled destinations, except when the
# freight-only west line conflicts with a lone freight ticket.
static func alternatives(s,town: int) -> Array:
	if not available(s) or not untried(s,town) or proposal(s,town)>=0: return []
	var pair: Array = s.manifest.duplicate()
	var pencil: int = s.reminder()
	if pencil>=0 and not (s.done&3): pair = [pencil/3,pencil%3]
	var result := []
	if town!=0 or s.level>=3: result.append(town*3+pair[1])
	result.append((town if pair[0]<0 else pair[0])*3+town)
	return result

var changes := []
var original := []
var note := []
var times := []
var highlighted := -1

func summary(s,key: int) -> String:
	var awards: Array = s.charter.awards(s,key/3,key%3)
	var text := "No new stamps"
	if awards: text = "Stamp for "+" and ".join(awards)
	return "+$%d    •    "%s.pair_quote(key/3,key%3)+text

func compare(ui,town: int):
	var s = ui.s
	var train: String = LINES[town]
	changes = alternatives(s,town)
	original = s.manifest.duplicate()
	note = s.penciled.duplicate()
	var pair := original
	var pencil: int = s.reminder()
	var penciled: bool = pencil>=0 and not (s.done&3)
	if penciled: pair = [pencil/3,pencil%3]
	ui.heading("First ride    /    "+s.TOWNS[town])
	var west: bool = town==0 and s.level<3
	ui.copy("The Red Bluff dock takes freight until the hotel opens." if west else "Either car can call here. Compare one change at a time before you book.")
	var current: String = "Penciled" if penciled else "Booked"
	if pair[0]<0: current += "    /    Freight to "+s.TOWNS[pair[1]]
	else: current += "    /    %s coach, %s freight    •    "%[s.TOWNS[pair[0]],s.TOWNS[pair[1]]]+summary(s,pair[0]*3+pair[1])
	ui.label(ui.sheet,current,17,ui.GREEN,true)
	# Start with the boxcar at the stop. The coach reaches the same
	# platform earlier by the distance between the two car centers.
	build(ui,{train:true},{train:town})
	selected = train
	var game = ui.game
	var freight_time: float = schedule[train][0][3]
	var gap: float = (game.CAR_OFFSETS[3]-game.CAR_OFFSETS[2])*14./game.path.get_baked_length()
	for i in changes.size():
		var key: int = changes[i]
		var cargo := key%3==town
		times.append(freight_time if cargo else freight_time-gap)
		var title: String = "Change "+("freight" if cargo else "coach")+"    •    "+s.request(int(cargo),town)
		if pair[0]<0: title = "Book both for Red Bluff"
		var button: Button = ui.button(rows,title,exchange.bind(ui,town,i),ui.GREEN)
		links.append(button)
		button.focus_entered.connect(show_change.bind(i))
		button.gui_input.connect(point.bind(button))
		ui.label(rows,"%s coach    /    %s freight"%[s.TOWNS[key/3],s.TOWNS[key%3]],17,ui.INK,true)
		ui.label(rows,summary(s,key),16,ui.GREEN)
	var action := "Choose a change to book it. You’ll return to First rides before departure."
	if pencil>=0: action = "Choosing a change replaces today’s pencil note and books both fares."
	elif s.reminder(1)>=0: action = "Changing a ticket clears tomorrow’s pencil note for %s coach and %s freight."%[s.TOWNS[s.reminder(1)/3],s.TOWNS[s.reminder(1)%3]]
	ui.copy(action)
	ui.button(ui.sheet,"Keep "+("pencil note" if penciled else "tickets")+"    /    Esc",ui.resume_first,ui.INK)

func show_change(i: int):
	if highlighted==i: return
	if highlighted>=0: links[highlighted].get_theme_stylebox("normal").bg_color = Color("1c423c")
	highlighted = i
	links[i].get_theme_stylebox("normal").bg_color = Color("963e27")
	var cargo: bool = changes[i]%3==LINES.find(selected)
	history[selected] = "Proposed stop"
	schedule[selected][0][2] = "Freight" if cargo else "Coach"
	schedule[selected][0][3] = times[i]
	chart.queue_redraw()

func exchange(ui,town: int,i: int):
	var s = ui.s
	if not is_visible_in_tree() or ui.page!="first_change" or ui.game.moving: return
	if original!=s.manifest or note!=s.penciled or changes!=alternatives(s,town): return
	if s.reminder()>=0: s.penciled.clear()
	preload("res://planner.gd").reserve_plan(ui,changes[i],-1,false)
	ui.resume_first()
