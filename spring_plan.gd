extends RefCounted

# Only occupied trains advance the sheet. The live queues remain unchanged
# while the player tries schedules, including return-ticket combinations.
var steps := []
var hint := -1
const ROW := ["A","B","C"]

func trace(c,lines: Array) -> Array:
	var o = c.outings
	if o.host<0 or lines.size()>18-o.history.size(): return []
	var path := [o.at]
	for line in lines:
		if not line is int or line not in range(6): return []
		var seats: Array = o.riders(c,path.back(),line)
		if not seats: return []
		path.append(o.step(path.back(),seats))
	return path

func restore(c,data: Variant):
	clear()
	if data is Array and data and trace(c,data): steps = data.duplicate()

func clear():
	steps = []
	hint = -1

func arrive(line: int):
	hint = -1
	if not steps: return
	if steps.front()==line: steps.pop_front()
	else: clear()

func ready(c) -> bool:
	return steps.size()>0 and not c.winter.plan and not trace(c,steps).is_empty()

func revise(ui,n: int):
	if n<0 or n>steps.size(): return
	steps.resize(n)
	hint = -1
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("spring_plan")

func key(ui,code: int):
	var c = ui.s.council
	var o = c.outings
	if o.host<0: return
	match code:
		KEY_M: ui.open("spring_cards")
		KEY_ESCAPE,KEY_P:
			ui.open("excursions")
		KEY_Z: revise(ui,steps.size()-1)
		KEY_X: revise(ui,0)
		KEY_D:
			if ready(c): o.drive(ui,steps.front())
		KEY_C:
			if ready(c): c.dispatcher.start(ui,c.dispatcher.Duty.SPRING)
		_:
			var path := trace(c,steps)
			if not path or path.back()==o.END: return
			var pos: Array = path.back()
			if code==KEY_H:
				var wanted: int = o.cards.wanted&~o.cards.preview(c,path)
				hint = o.cards.solve(c,o,pos,wanted)[1]
				ui.open("spring_plan")
			elif code-KEY_1 in range(6) and o.riders(c,pos,code-KEY_1):
				steps.append(code-KEY_1)
				revise(ui,steps.size())

func tickets(c,path: Array):
	var o = c.outings
	var t = o.tickets.get_script().new()
	t.earned = o.tickets.earned
	t.pending = o.tickets.pending
	t.group = o.tickets.group
	for i in steps.size():
		var line: int = steps[i]
		t.board(c,o,line,o.riders(c,path[i],line),[],path[i])
	return t

func ticket_rows(ui,c,path: Array):
	var o = c.outings
	var row: HBoxContainer
	for i in steps.size():
		if i%6==0:
			row = HBoxContainer.new()
			ui.sheet.add_child(row)
		var line: int = steps[i]
		var seats: Array = o.riders(c,path[i],line)
		var groups := []
		for j in 3: groups.append(ROW[j] if j in seats else "–")
		var title := "%d   %s\n%s"%[i+1,c.tour.ABBR[line],"   ".join(groups)]
		var b = ui.button(row,title,revise.bind(ui,i),ui.GREEN if seats.size()==3 else ui.INK)
		b.add_theme_font_size_override("font_size",14)
		b.custom_minimum_size.x = 138
		for style in ["normal","pressed","hover","focus","disabled"]:
			var box = b.get_theme_stylebox(style)
			box.content_margin_top = 3
			box.content_margin_bottom = 3
		b.tooltip_text = c.NAMES[line]+"    /    "+o.names(path[i],seats)+"\nUndo from here"

func story(c,path: Array) -> String:
	var o = c.outings
	var stories = preload("res://town_stories.gd")
	if not o.is_relief(o.charter) or not stories.available(c): return ""
	var town: int = c.winter.supplied.front()
	for i in steps.size():
		if o.riders(c,path[i],steps[i]).size()!=3: continue
		var home := 0
		for row in 3:
			if o.stops[6*row+path[i][row]]==town: home += 1
		if home==2:
			return "Train %d    •    %s brings two groups home to %s. Open Winter freight and press G for %s."%[i+1,c.NAMES[steps[i]],c.NAMES[town],stories.TITLES[town]]
	return ""

func page(ui):
	var c = ui.s.council
	var o = c.outings
	var path := trace(c,steps)
	if not path: return
	var pos: Array = path.back()
	var left: int = o.distance(c,pos)
	var marks: int = o.cards.preview(c,path) if o.cards.wanted else 0
	var requests: int = o.cards.wanted&~marks
	var budget: int = o.cards.solve(c,o,pos,requests)[0] if requests else left
	var finish: int = o.history.size()+steps.size()+left
	ui.sheet.add_theme_constant_override("separation",4)
	ui.heading(o.EVENTS[o.host]+"    /    Passenger timetable")
	ui.label(ui.sheet,"%d run    +    %d planned    +    %d to go    /    Best finish %d    •    Gold in %d"%[o.history.size(),steps.size(),left,finish,o.target],17,ui.GREEN if finish==o.target else ui.RED,true)
	var homecoming := story(c,path)
	if c.winter.plan: ui.copy("Winter freight has the line. Finish or clear that plan before driving this one. A different passenger departure clears this draft.")
	elif homecoming: ui.copy(homecoming)
	elif not left: ui.copy("All nine groups arrive. During crew service press D to drive the next train or Esc to stop at the depot.")
	elif requests: ui.copy("H keeps your cards on schedule. A plus sign shows extra trips with the cards. Click a ticket to undo from there. M changes the requests.")
	else: ui.copy("Match the groups at the front of A, B and C. On pace keeps the best finish. Click a ticket to undo from there or let the crew run the draft.")
	if o.cards.wanted: o.cards.status(ui,path,marks)
	ticket_rows(ui,c,path)
	var t = tickets(c,path)
	var gains := []
	for i in 3:
		if t.earned & ~o.tickets.earned & (1<<i): gains.append(c.tour.ABBR[i+3])
	var bonus := "New brakes    •    "+", ".join(gains) if gains else ""
	if t.pending>=0:
		if bonus: bonus += "    /    "
		bonus += "Repeat "+c.NAMES[t.pending]+" for +10% braking    •    "+t.group
	if bonus: ui.label(ui.sheet,bonus,16,ui.GREEN,true)
	# One timetable can introduce both schools. Keep the summary on one
	# line and count only the first appearance of each new exchange.
	var seen: int = c.markets.school_routes
	var schools := []
	var first := ""
	for i in steps.size():
		var seats: Array = o.riders(c,path[i],steps[i])
		var bit: int = o.road_bit(c,path[i],steps[i],seats)
		if not bit or seen&bit: continue
		seen |= bit
		if not first: first = "Train %d    •    "%(i+1)+o.road_reward(c,bit)
		if o.charter!=o.PIONEER: break
		for index in 9:
			if bit==(1<<index):
				schools.append("%d   %s   /   %s"%[i+1,c.NAMES[index/3],c.markets.GOODS[index%3]])
				break
	if schools.size()>1:
		ui.label(ui.sheet,"Schools    •    "+"       ".join(schools),16,ui.GREEN,true)
	elif first: ui.label(ui.sheet,first,16,ui.GREEN,true)
	if left:
		for j in 3:
			var text := "Arrived"
			if pos[j]<6:
				var index: int = j*6+pos[j]
				text = o.names(pos,[j])
				if o.charter==o.Bay.ID and c.built[index/2]==c.plans.loan_from: text = "★ "+text
				if o.charter>=o.Reunion.BASE and o.charter&(1<<(index/2)): text = "★ "+text
				if o.charter in [o.Pass.ID,o.Special.ID]: text += " ("+c.NAMES[c.built[index/2]]+")"
				text += "    →    "+c.NAMES[o.stops[index]]
				text += "    →    "+c.NAMES[o.stops[index+1]] if not pos[j]%2 else "    •    Last stop"
				if pos[j]<4: text += "    /    Next    "+o.parties[3*j+pos[j]/2+1]
			ui.label(ui.sheet,ROW[j]+"    /    "+text,16,ui.INK,true)
		for group in 2:
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			for i in 3:
				var line := 3*group+i
				var seats: Array = o.riders(c,pos,line)
				var caption := "No riders"
				if seats:
					var riders := []
					for j in seats: riders.append(ROW[j])
					var extra: int = 1+o.distance(c,o.step(pos,seats))-left
					caption = " + ".join(riders)+("    •    +%d trip"%extra if extra else "    •    On pace")
					if o.charter==o.Pass.ID and o.Pass.pair(c,pos,seats):
						caption = " + ".join(riders)+"    •    "+o.Pass.title(c)+("  +%d"%extra if extra else "")
					if line==t.pending: caption = " + ".join(riders)+"    •    Brakes"+("  +%d"%extra if extra else "")
					if requests and budget>=0:
						var sent: int = requests&o.cards.stamp(c,o,pos,line,seats)
						var tail: int = o.cards.solve(c,o,o.step(pos,seats),requests&~sent)[0]
						var effect := "Mail card" if sent else "On pace"
						if tail<0: effect = "Miss card"
						elif tail+1>budget:
							var delay := tail+1-budget
							effect = ("Mail  " if sent else "")+"+%d trip"%delay+("s" if delay>1 else "")
						caption = " + ".join(riders)+"    •    "+effect
				var change: int = o.transfer(pos,line,seats)
				var label: String = o.return_label(c,pos,line,seats)
				if not label: label = c.NAMES[line]
				if o.breakfast_seat(pos,line,seats)>=0: label = c.NAMES[line]+"    •    Breakfast car"
				if change>=0: label += (" → " if line==o.express_line or o.charter==o.OVERLAND else " + stage to ")+c.NAMES[change]
				var b = ui.button(row,"%d    %s\n%s"%[line+1,label,caption],key.bind(ui,KEY_1+line),ui.RED if line==hint else ui.GREEN if seats.size()>1 else ui.INK)
				var reward: String = o.road_reward(c,o.road_bit(c,pos,line,seats))
				b.custom_minimum_size.x = 278
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.disabled = not seats
				if seats: b.tooltip_text = o.names(pos,seats)+("\n"+reward if reward else "")
				if line==hint: b.name = "SpringFocus"
	elif steps.size()<=10:
		for i in steps.size():
			var seats: Array = o.riders(c,path[i],steps[i])
			ui.label(ui.sheet,"%02d    %s    /    %s"%[i+1,c.NAMES[steps[i]],o.names(path[i],seats)],16,ui.GREEN if seats.size()==3 else ui.INK,true)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	ui.button(tools,"M    Postcards",key.bind(ui,KEY_M),ui.INK)
	if left: ui.button(tools,"H    Hint",key.bind(ui,KEY_H),ui.INK)
	if steps:
		var undo = ui.button(tools,"Z    Undo",key.bind(ui,KEY_Z),ui.INK)
		ui.button(tools,"X    Clear",key.bind(ui,KEY_X),ui.INK)
		if c.winter.plan: ui.button(tools,"Winter freight",ui.open.bind("winter"),ui.RED)
		else:
			var drive = ui.button(tools,"D    Drive "+c.tour.ABBR[steps.front()],key.bind(ui,KEY_D),ui.RED)
			drive.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ui.button(tools,"C    Crew 3×",key.bind(ui,KEY_C),ui.GREEN)
			if not left: drive.name = "SpringFocus"
		if hint<0 and (left or c.winter.plan): undo.name = "SpringFocus"
	ui.button(tools,"Esc    Passengers",ui.open.bind("excursions"),ui.INK)
