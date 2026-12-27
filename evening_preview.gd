extends RefCounted

# Only the preview owns these paths. Never borrow the player's active coach,
# selected fleet, hint cache or timetable to price a future invitation.
var routes := []
var source := -1
var selected := -1
var trip := 0

func open(ui):
	var c = ui.s.council
	if c.built.size()!=9: return
	source = ui.chapter.board.order_town if ui.page=="order_offer" else -1
	selected = -1
	routes.clear()
	var w = c.coach.get_script().new()
	for row in c.orders.Links.routes(c):
		var job: int = w.works.index(c,row.buyer)
		w.begin(c,job)
		row.job = job
		row.path = [w.state]
		row.shared = 0
		row.empty = 0
		for i in w.par:
			var at: Array = row.path.back()
			var step: int = w.solve(c,at)[1]
			var after: Array = w.choices(c,at)[step]
			var n := 0
			for person in range(1,4):
				if after[person]!=at[person]: n += 1
			if n>1: row.shared += 1
			if not n: row.empty += 1
			row.path.append(after)
		routes.append(row)
	ui.open("evening_preview")

func key(ui,code: int):
	if code in [KEY_ESCAPE,KEY_P]:
		if selected>=0:
			var i := selected
			selected = -1
			ui.open("evening_preview")
			ui.sheet.get_node("Sample%d"%i).grab_focus()
		elif source<0: ui.open("freight_links")
		else:
			ui.open("order_offer")
			var buyer: int = ui.chapter.board.order_link
			if buyer>=0: ui.sheet.get_node("Buyer%d"%buyer).grab_focus()
	elif selected<0:
		var i := code-KEY_1
		if i not in range(routes.size()): return
		selected = i
		trip = 0
		ui.open("evening_preview")
	elif code in [KEY_A,KEY_D]:
		jump(ui,trip+(-1 if code==KEY_A else 1))

func jump(ui,i: int):
	trip = clampi(i,0,routes[selected].path.size()-2)
	ui.open("evening_preview")

func condition(c,row: Dictionary) -> String:
	if row.blocked>=0: return "Closed    /    Too few orders in "+c.NAMES[row.blocked]
	if row.next<0: return "Invited    /    Last coach → T after the garden"
	var goods := []
	for slot in row.slots:
		if not slot.done: goods.append(c.orders.shipment(slot.source,slot.rank)+" from "+c.NAMES[slot.source])
	var text := "Send "+" and ".join(goods)
	if source>=0 and row.needed[source]:
		var lost: int = c.orders.Links.closes(c,source,row.buyer)
		if lost>=0: text += "    •    Closes "+c.coach.TITLES[c.coach.works.index(c,lost)]
	return text

func page(ui):
	var c = ui.s.council
	var w = c.coach
	ui.sheet.add_theme_constant_override("separation",6)
	if selected>=0:
		sample(ui,w,routes[selected])
		return
	ui.heading("Evening invitations    /    "+("Freight partners" if source<0 else c.NAMES[source]+" orders"))
	var balanced: bool = c.outings.stage(c)>=0
	ui.copy("Three seats rotate every trip. Each partner line pays $1 extra per through booking, $2 for gold." if balanced else "Pick up the extra coach where you left it. Through bookings on the line pay $2 extra, $4 for gold.").custom_minimum_size.x = 920
	for i in routes.size():
		var row: Dictionary = routes[i]
		var title: String = c.NAMES[row.buyer]+"    /    "+w.TITLES[row.job]
		var best: int = w.works.best[row.job-w.works.FIRST]
		if best: title += "    •    Best %d"%best
		ui.label(ui.sheet,title,21,ui.GREEN,true)
		ui.label(ui.sheet,w.works.REQUEST[row.job-w.works.FIRST],16,ui.INK)
		ui.label(ui.sheet,condition(c,row),16,ui.RED if row.blocked>=0 or (source>=0 and row.needed[source]) else ui.INK)
		var text := "%d    Sample timetable    /    Gold in %d trips    •    %d shared    •    %d empty"%[i+1,row.path.size()-1,row.shared,row.empty]
		ui.button(ui.sheet,text,key.bind(ui,KEY_1+i),ui.GREEN).name = "Sample%d"%i
	ui.button(ui.sheet,"Esc    Back to "+("freight partners" if source<0 else "order"),key.bind(ui,KEY_ESCAPE),ui.INK)

func sample(ui,w,row: Dictionary):
	var path: Array = row.path
	var at: Array = path[trip]
	var after: Array = path[trip+1]
	ui.heading("Sample timetable    /    "+w.TITLES[row.job])
	ui.copy("Choose a ticket to see who boards. Green trips seat three. This preview leaves your orders and trains untouched.").custom_minimum_size.x = 820
	var grid := GridContainer.new()
	grid.columns = 4
	ui.sheet.add_child(grid)
	for i in path.size()-1:
		var before: Array = path[i]
		var to: int = path[i+1][0]
		var extra: bool = w.works.carries(row.job,before[4],before[0],to)
		var b = ui.button(grid,"%d    "%(i+1)+w.STOPS[to],jump.bind(ui,i),ui.RED if i==trip else ui.GREEN if extra else ui.INK)
		b.custom_minimum_size.x = 200
		b.tooltip_text = w.STOPS[before[0]]+" → "+w.STOPS[to]+("    /    3 seats" if extra else "    /    1 seat")
	ui.label(ui.sheet,"Trip %d    /    "%(trip+1)+w.STOPS[at[0]]+" → "+w.STOPS[after[0]],22,ui.RED,true)
	var names := []
	for i in 3:
		if at[i+1]!=after[i+1]: names.append(w.GUESTS[i])
	var three: bool = w.works.carries(row.job,at[4],at[0],after[0])
	ui.label(ui.sheet,("3 seats" if three else "1 seat")+"    /    "+(", ".join(names) if names else "Empty coach"),19,ui.INK)
	var buyer: int = (row.job-w.works.FIRST)/3
	var rule: String = "Extra coach    /    "+w.STOPS[at[4]]+" → "+w.STOPS[after[4]] if three else "Extra coach waits at "+w.STOPS[at[4]]
	if row.job%3==0: rule = "Next three seats    /    "+w.STOPS[buyer]+" ⇄ "+w.STOPS[w.works.spoke(row.job,after[4])]
	ui.label(ui.sheet,rule,17,ui.GREEN,true)
	var bar := HBoxContainer.new()
	ui.sheet.add_child(bar)
	ui.button(bar,"A    Previous",jump.bind(ui,trip-1),ui.GREEN).disabled = trip==0
	ui.button(bar,"D    Next",jump.bind(ui,trip+1),ui.GREEN).disabled = trip==path.size()-2
	ui.button(bar,"Esc    Compare invitations",key.bind(ui,KEY_ESCAPE),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
