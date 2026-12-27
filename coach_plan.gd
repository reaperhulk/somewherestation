extends RefCounted

const LIMIT := 18
var editing := false
var steps := []

func clear():
	editing = false
	steps.clear()

func trace(c,actions: Array) -> Array:
	var w = c.coach
	if w.job<0 or actions.size()>LIMIT: return []
	var path := [w.state]
	for action in actions:
		if not action is int or w.home(path.back()): return []
		var groups: Dictionary = w.choices(c,path.back())
		if not groups.has(action): return []
		path.append(groups[action])
	return path

func restore(c,data: Variant):
	clear()
	if data is Array and data and trace(c,data):
		steps = data.duplicate()
		editing = true

func complete(c) -> bool:
	if not steps: return false
	var path := trace(c,steps)
	return not path.is_empty() and c.coach.home(path.back())

func revise(ui,keep: int):
	if keep<0 or keep>steps.size(): return
	var w = ui.s.council.coach
	if keep<steps.size(): w.orient(steps[keep])
	steps.resize(keep)
	w.hint = -1
	ui.game.store_progress()
	ui.open("last_coach")

func key(ui,code: int):
	var c = ui.s.council
	var w = c.coach
	match code:
		KEY_P:
			if steps: return
			editing = not editing
			w.hint = -1
			ui.open("last_coach")
		KEY_C:
			c.dispatcher.start(ui,c.dispatcher.Duty.COACH)
		KEY_Z:
			if steps: revise(ui,steps.size()-1)
		KEY_X:
			if steps: revise(ui,0)
		KEY_D:
			if steps: w.send(ui,steps.front())
		_:
			var at: Array = trace(c,steps).back()
			if w.home(at) or steps.size()>=LIMIT: return
			if code==KEY_H:
				w.hint = w.solve(c,at)[1]
				w.orient(w.hint)
				ui.open("last_coach")
				return
			var options := {}
			w.add_choices(c,at,w.current,options,w.shuttle.reverse)
			var i := code-KEY_1
			if i not in range(options.size()): return
			steps.append(options.keys()[i])
			revise(ui,steps.size())

func ticket_rows(ui,path: Array):
	var w = ui.s.council.coach
	var row: HBoxContainer
	for i in steps.size():
		if i%6==0:
			row = HBoxContainer.new()
			ui.sheet.add_child(row)
		var relief := bool(steps[i]&16)
		var back := bool(steps[i]&w.REVERSE)
		var origin: int = path[i][4 if relief else 0]
		var to: int = steps[i]%4
		var title := "%d  %s"%[i+1,["Bluff","Cotton","Bend","Depot"][to]]
		var initials := ""
		var bus: int = w.shuttle.boarding(w.ROUTES[w.job],path[i],back) if w.fleet>=3 else 0
		var extra := ""
		for person in 3:
			if bus&(1<<person): extra += w.GUESTS[person].left(1)
			elif path[i][person+1]!=path[i+1][person+1]: initials += w.GUESTS[person].left(1)
		var name := "Relief" if relief else "Main"
		var extra_seats: bool = w.job>=w.works.FIRST and w.works.carries(w.job,path[i][4],origin,to)
		if w.job>=w.works.FIRST: name = "3 seats" if extra_seats else "1 seat"
		title += "\n"+name+"   "+(initials if initials else "—")
		if w.fleet>=3: title = title.get_slice("\n",0)+"\n"+("—" if not initials else initials)+"   /   "+("—" if not extra else extra)
		var b = ui.button(row,title,revise.bind(ui,i),ui.GREEN if relief or extra_seats else ui.INK)
		b.custom_minimum_size = Vector2(112,38)
		for style in ["normal","pressed","hover","focus","disabled"]:
			var box = b.get_theme_stylebox(style)
			box.content_margin_top = 2
			box.content_margin_bottom = 2
		b.add_theme_font_size_override("font_size",14)
		b.tooltip_text = name+"    /    "+w.STOPS[origin]+" → "+w.STOPS[to]+"\n"+w.riders(path[i+1],path[i])+("\n"+w.shuttle.describe(w,path[i],back) if w.fleet>=3 else "")+"\nUndo from here"

func page(ui):
	ui.sheet.add_theme_constant_override("separation",4)
	var c = ui.s.council
	var w = c.coach
	var path := trace(c,steps)
	var at: Array = path.back()
	var left: int = w.solve(c,at)[0]
	var total: int = w.history.size()+steps.size()+left
	var full := steps.size()>=LIMIT
	ui.label(ui.sheet,"%d run    +    %d planned    +    %d to go    /    Best finish %d    •    Gold in %d"%[w.history.size(),steps.size(),left,total,w.par],17,ui.RED if total>w.par else ui.GREEN,true)
	if not left: ui.copy("Everyone gets home. Drive one leg or run the plan at 3×. Esc stops the crew after the current trip.")
	elif full: ui.copy("The sheet is full. Drive a train or click a ticket to undo from there.")
	elif w.job>=w.works.FIRST: ui.copy("Green tickets seat three. Initials show who rides. Click a ticket to undo from there.")
	elif w.fleet>=6: ui.copy("Initials show train / brigade. B switches the brigade’s next stop. Click a ticket to undo.")
	elif w.fleet>=3: ui.copy("Ticket initials show train / shuttle. Each trip reverses the shuttle. Click a ticket to undo from there.")
	else: ui.copy("Choose trips below. Tickets list the coach and riders’ initials. Click a ticket to undo from there.")
	ticket_rows(ui,path)
	w.show_tickets(ui,at,left>0 and not full)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if left and not full: ui.button(row,"H    Hint",key.bind(ui,KEY_H),ui.INK)
	if steps:
		ui.button(row,"Z    Undo",key.bind(ui,KEY_Z),ui.INK)
		ui.button(row,"X    Clear",key.bind(ui,KEY_X),ui.INK)
		var first: int = steps.front()
		var caption := "D    Drive first    /    "+("Relief" if first&16 else "Main")+" → "+str(w.STOPS[first%4])
		var drive = ui.button(row,caption,key.bind(ui,KEY_D),ui.RED)
		drive.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not left or full: drive.name = "CoachHint"
		if not left: ui.button(row,"C    Crew 3×",key.bind(ui,KEY_C),ui.GREEN)
	else:
		ui.button(row,"P    Direct drive",key.bind(ui,KEY_P),ui.GREEN)
