extends RefCounted

# Pins refer to the freight strip, whose order changes on the charter.
var solver := preload("res://reunion_train.gd").new()
var start := []
var pins := 0
var most := false
var pick := []

func begin(ui,index := -1):
	var t = ui.s.council.tour
	if not t.meetings: return
	start = t.replay(t.runs+t.plan)
	pins = 0
	most = false
	solver.paths = solver.routes(t,start,{},true)
	if index>=start[1] and index<9 and solver.best(1<<index,false): pins = 1<<index
	ui.open("tour_loads")

func key(ui,code: int):
	if ui.page!="tour_loads": return
	var t = ui.s.council.tour
	if code==KEY_ESCAPE:
		ui.open("council")
		return
	if code in [KEY_ENTER,KEY_KP_ENTER]:
		if not pick[0]: return
		t.plan.append_array(pick[0])
		ui.game.store_progress()
		ui.open("council")
		return
	if code==KEY_X: pins = 0
	elif code==KEY_H: most = not most
	elif code-KEY_1 in range(9):
		var bit := 1<<(code-KEY_1)
		if not solver.best(pins^bit,false): return
		pins ^= bit
	else: return
	ui.open("tour_loads")

func page(ui):
	var c = ui.s.council
	var t = c.tour
	pick = solver.best(pins,most)
	var trains: Array = t.plan+pick[0]
	var boarding := {}
	var post: int = t.post
	var pos: Array = t.cursor
	for step in trains.size():
		var line: int = trains[step]
		if t.meeting(pos) and t.next(pos,0)==line:
			boarding[pos[1]] = "#%d    •    %s"%[t.runs.size()+step+1,t.load_name(0,pos[0])]
		post |= t.connection(pos,line)
		pos = t.advance(pos,line)
	var total: int = t.runs.size()+trains.size()
	var fastest: int = t.runs.size()+t.plan.size()+t.remaining(start)
	var seats: int = t.reunions.earned|t.reunions.matches(t,t.cursor,trains)
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Loading crews    /    "+("Charter" if t.charter else "Closing tour"))
	ui.copy("Pin freight to meet a coach. Drive the numbered train and press P to hear the passenger and freight agent. Pencilled departures stay in place.")
	var grid := GridContainer.new()
	grid.columns = 3
	ui.sheet.add_child(grid)
	for i in 9:
		var call: Array = t.queues[1][i]
		var line: int = t.meeting_line(call)
		var bit := 1<<i
		var title := "%d    %s    /    %s"%[i+1,c.NAMES[call[1]],t.load_name(1,i)]
		var route: String = "Meet "+c.NAMES[line] if line>=0 else c.NAMES[call[0]]
		var note := "Regular freight"
		var possible := false
		if i<t.cursor[1]: note = "Delivered"
		elif i<start[1]: note = boarding.get(i,"In plan")
		elif line>=0:
			var offer := solver.best(pins|bit,false)
			possible = not offer.is_empty()
			if boarding.has(i): note = boarding[i]
			elif not possible: note = "Conflicts with pins" if solver.best(bit,false) else "Out of reach"
			else:
				var cost: int = offer[0].size()-t.remaining(start)
				note = "Pin    •    "+("No extra trains" if not cost else "+1 train" if cost==1 else "+%d trains"%cost)
		if pins&bit: route += "    ✓"
		var b = ui.button(grid,title+"\n"+route+"\n"+note,key.bind(ui,KEY_1+i),ui.RED if pins&bit else ui.GREEN if boarding.has(i) else ui.INK)
		b.custom_minimum_size.x = 306
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not possible
	var extra := total-fastest
	var fare: int = maxi(18-total,t.premium() if t.charter else t.bonus())
	var cost := "Shortest route" if not extra else "+1 train" if extra==1 else "+%d trains"%extra
	ui.label(ui.sheet,"%d trains    •    %s    •    +$%d per %s booking    •    Crew meetings ahead  %d"%[total,cost,fare,c.NAMES[t.route(c)] if t.charter else "regular",boarding.size()],18,ui.GREEN,true)
	ui.label(ui.sheet,"Spring seats  %d of 9    •    Mail ↔ %s"%[solver.count(seats),t.post_names(post) if post else "none"],16,ui.INK)
	if not pick[0]: ui.copy("The timetable is full. Undo tickets on the tour board to change it.")
	elif not boarding: ui.copy("No meetings on this route. Try H for more or undo earlier tickets on the tour board.")
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	for entry in [[KEY_H,"H    "+("Fewest trains" if most else "Most meetings")],[KEY_X,"X    Clear pins"],[KEY_ESCAPE,"Esc    Back"],[KEY_ENTER,"Return    Pencil in route"]]:
		var b = ui.button(row,entry[1],key.bind(ui,entry[0]),ui.RED if entry[0]==KEY_ENTER else ui.GREEN)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not pick[0] and entry[0]!=KEY_ESCAPE
