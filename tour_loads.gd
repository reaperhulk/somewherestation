extends RefCounted

# Pins refer to the freight strip, whose order changes on the charter.
var solver := preload("res://reunion_train.gd").new()
var start := []
var pins := 0
var most := false
var pick := []
var target := -1
var boarding_steps := {}
const TOWN_KEYS := [KEY_R,KEY_O,KEY_S]
var wanted := 0
var earned := 0
var booked := 0
var crews := []
var coverage := {}

# A guest crew may be from the receiving town. Index by the shared
# stop of the two trains, independently of the order of the freight strip.
func prepare(t):
	wanted = 0
	earned = t.loading_stops(t.freight_stars)
	booked = 0
	crews.clear()
	coverage.clear()
	for call in t.queues[1]:
		var line: int = t.meeting_line(call)
		crews.append(t.calls[call[0]]&t.calls[line] if line>=0 else 0)
	start = t.cursor
	for line in t.plan:
		if t.star_at(start,line): booked |= crews[start[1]]
		start = t.advance(start,line)
	solver.paths = solver.routes(t,start,{},true)
	for mask in solver.paths:
		var stops := earned|booked
		for i in 9:
			if mask&(1<<i): stops |= crews[i]
		coverage[mask] = stops

func route(required: int,towns: int,maximize: bool) -> Array:
	return solver.best(required,maximize,-1,coverage,towns)

func begin(ui,index := -1):
	var t = ui.s.council.tour
	if not t.meetings: return
	prepare(t)
	target = index
	pins = 0
	most = false
	if index>=start[1] and index<9 and solver.best(1<<index,false): pins = 1<<index
	ui.open("tour_loads")

func key(ui,code: int):
	if ui.page!="tour_loads": return
	var t = ui.s.council.tour
	if code==KEY_ESCAPE:
		ui.open("council")
		return
	if code==KEY_D:
		var crew = ui.s.council.dispatcher
		if not boarding_steps.has(target) or crew.blocked(ui.s): return
		var ride: int = boarding_steps[target]
		t.plan.append_array(pick[0])
		ui.game.store_progress()
		ui.open("council")
		crew.start(ui,crew.Duty.TOUR,false,ride)
		return
	if code in [KEY_ENTER,KEY_KP_ENTER]:
		if not pick[0]: return
		t.plan.append_array(pick[0])
		ui.game.store_progress()
		ui.open("council")
		return
	if code==KEY_X:
		wanted = 0
		pins = 0
		target = -1
	elif code==KEY_H: most = not most
	elif code in TOWN_KEYS:
		var town_bit := 1<<TOWN_KEYS.find(code)
		if (earned|booked)&town_bit or not route(pins,wanted^town_bit,most): return
		wanted ^= town_bit
		target = -1
		if wanted&town_bit:
			var match_route := route(pins,wanted,most)
			for i in 9:
				if crews[i]==town_bit and match_route[1]&(1<<i):
					target = i
					break
	elif code-KEY_1 in range(9):
		var bit := 1<<(code-KEY_1)
		if code-KEY_1<start[1]:
			if not boarding_steps.has(code-KEY_1): return
			target = code-KEY_1
		else:
			if not route(pins^bit,wanted,most): return
			pins ^= bit
			target = code-KEY_1 if pins&bit else -1
	else: return
	ui.open("tour_loads")

func page(ui):
	var c = ui.s.council
	var t = c.tour
	pick = route(pins,wanted,most)
	var trains: Array = t.plan+pick[0]
	boarding_steps.clear()
	var boarding := {}
	var post: int = t.post
	var pos: Array = t.cursor
	for step in trains.size():
		var line: int = trains[step]
		if t.meeting(pos) and t.next(pos,0)==line:
			boarding_steps[pos[1]] = t.runs.size()+step
			boarding[pos[1]] = "#%d    •    %s"%[t.runs.size()+step+1,t.load_name(0,pos[0])]
		post |= t.connection(pos,line)
		pos = t.advance(pos,line)
	if not boarding.has(target):
		target = -1
		for i in boarding:
			if target<0: target = i
			if pins&(1<<i):
				target = i
				break
	var total: int = t.runs.size()+trains.size()
	var fastest: int = t.runs.size()+t.plan.size()+t.remaining(start)
	var seats: int = t.reunions.earned|t.reunions.matches(t,t.cursor,trains)
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Loading crews    /    "+("Charter" if t.charter else "Closing tour"))
	ui.copy("Pin a shipment or choose where you want winter help. D sends the crew ahead until you board. Esc stops after the current trip.").custom_minimum_size.x = 924
	var towns := HBoxContainer.new()
	ui.sheet.add_child(towns)
	ui.label(towns,"One winter pull    ",17,ui.INK,true)
	for town in 3:
		var bit := 1<<town
		var offer := route(pins,wanted|bit,most)
		var text: String = ["R","O","S"][town]+"    "+c.NAMES[town]+"    /    "
		if earned&bit: text += "Earned"
		elif booked&bit: text += "Booked"
		elif wanted&bit: text += "Pinned"
		elif not offer: text += "Conflict" if route(0,bit,false) else "Unavailable"
		elif coverage[pick[1]]&bit: text += "On route"
		else:
			var delta: int = offer[0].size()-pick[0].size()
			text += "Same length" if not delta else "%+d train"%delta if absi(delta)==1 else "%+d trains"%delta
		var btn = ui.button(towns,text,key.bind(ui,TOWN_KEYS[town]),ui.RED if wanted&bit else ui.GREEN if coverage[pick[1]]&bit else ui.INK)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.disabled = bool((earned|booked)&bit) or not offer
		btn.tooltip_text = "One free wagon pull per delivery, shared across the towns you unlock. Pin several towns to keep your options open."
	var grid := GridContainer.new()
	grid.columns = 3
	ui.sheet.add_child(grid)
	for i in 9:
		var call: Array = t.queues[1][i]
		var line: int = t.meeting_line(call)
		var bit := 1<<i
		var title := "%d    %s    /    %s"%[i+1,c.NAMES[call[1]],t.load_name(1,i)]
		var route: String = "Meet "+c.NAMES[line] if line>=0 else c.NAMES[call[0]]
		if t.freight_stars&(1<<(6*call[1]+call[2])): route = "★  "+route
		var note := "Regular freight"
		var possible := false
		if i<t.cursor[1]: note = "Delivered"
		elif i<start[1]:
			note = boarding.get(i,"In plan")
			possible = boarding.has(i)
		elif line>=0:
			var offer := route(pins|bit,wanted,most)
			possible = not offer.is_empty()
			if boarding.has(i): note = boarding[i]
			elif not possible: note = "Conflicts with pins" if solver.best(bit,false) else "Out of reach"
			else:
				var cost: int = offer[0].size()-t.remaining(start)
				note = "Pin    •    "+("No extra trains" if not cost else "+1 train" if cost==1 else "+%d trains"%cost)
		if pins&bit: route += "    ✓"
		if i==target: note = "Ride    "+note
		var b = ui.button(grid,title+"\n"+route+"\n"+note,key.bind(ui,KEY_1+i),ui.RED if pins&bit else ui.GREEN if boarding.has(i) else ui.INK)
		b.custom_minimum_size.x = 306
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not possible
	var extra := total-fastest
	var fare: int = maxi(18-total,t.premium() if t.charter else t.bonus())
	var cost := "Shortest route" if not extra else "+1 train" if extra==1 else "+%d trains"%extra
	if not pick[0]: cost = "Schedule set"
	elif t.plan and not extra: cost = "Shortest finish"
	ui.label(ui.sheet,"%d trains    •    %s    •    +$%d per %s booking    •    Crew meetings ahead  %d"%[total,cost,fare,c.NAMES[t.route(c)] if t.charter else "regular",boarding.size()],18,ui.GREEN,true)
	var perks := "Spring seats  %d of 9    •    Mail  %s"%[solver.count(seats),t.post_names(post) if post else "none"]
	if coverage[pick[1]]: perks += "    •    ★ Winter crew at "+c.winter.stop_names(c,coverage[pick[1]])
	ui.label(ui.sheet,perks,16,ui.INK)
	if boarding.has(target):
		var crew = c.dispatcher
		var label := "D    Ride #%d    /    %s    •    %s"%[boarding_steps[target]+1,t.load_name(1,target),c.NAMES[t.meeting_line(t.queues[1][target])]]
		var drive = ui.button(ui.sheet,"Finish your booking to ride" if crew.blocked(ui.s) else label,key.bind(ui,KEY_D),ui.RED)
		drive.disabled = crew.blocked(ui.s)
	elif not pick[0]: ui.copy("The timetable is full. Undo tickets on the tour board to change it.")
	elif not boarding: ui.copy("No meetings on this route. Try H for more or undo earlier tickets on the tour board.")
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	for entry in [[KEY_H,"H    "+("Fewest trains" if most else "Most meetings")],[KEY_X,"X    Clear pins"],[KEY_ESCAPE,"Esc    Back"],[KEY_ENTER,"Return    Pencil in route"]]:
		var b = ui.button(row,entry[1],key.bind(ui,entry[0]),ui.RED if entry[0]==KEY_ENTER else ui.GREEN)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not pick[0] and entry[0]!=KEY_ESCAPE
