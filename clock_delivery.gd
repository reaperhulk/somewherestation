extends RefCounted

const Early = preload("res://early_services.gd")
var choice := 0

func available(s) -> bool:
	var c = s.council
	return (c.plans.loaded or c.home>=0) and c.plans.partner>=0 and s.level<4 and not s.celebrated and not s.done

func routes(p) -> Array:
	return p.UNLOAD[p.partner] if p.loaded else p.LOAD[p.partner]

func open(ui):
	if not available(ui.s) or ui.page: return
	var s = ui.s
	var c = s.council
	var p = c.plans
	var lines := routes(p)
	choice = 0
	var best := -1
	for i in lines.size():
		var line: int = lines[i]
		var town: int = p.destination(line)
		var rank := 0
		if town>=0 and p.visits[town]: rank += 1
		if town>=0 and town==p.target: rank += 2
		if c.home>=0 and not Early.blocked(s,line): rank += 4
		if c.morning and c.morning.front()==line: rank += 8
		if rank>best:
			best = rank
			choice = i
	ui.open("clock_delivery")

func key(ui,code: int):
	if ui.page!="clock_delivery": return
	if code==KEY_ESCAPE:
		ui.close()
		return
	var s = ui.s
	if not available(s): return
	var c = s.council
	var p = c.plans
	if p.host>=0:
		if code in [KEY_ENTER,KEY_KP_ENTER]: p.visit(ui)
		return
	var lines := routes(p)
	var line: int = lines[choice]
	if code in range(KEY_1,KEY_1+lines.size()):
		choice = code-KEY_1
		ui.open("clock_delivery")
	elif c.home<0 and code in range(KEY_3,KEY_6):
		var base := code-KEY_3
		var guide = ui.chapter.board.guide
		guide.open(ui,base,line)
	elif c.home>=0 and code in [KEY_ENTER,KEY_KP_ENTER]:
		Early.drive(ui,line)

func page(ui):
	var s = ui.s
	var c = s.council
	var p = c.plans
	if p.host>=0:
		letter(ui,c,p)
		return
	if not p.loaded:
		collect(ui,c,p)
		return
	var lines := routes(p)
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading(c.NAMES[p.partner]+"    /    Where to send "+p.GOODS[p.partner]+"?")
	ui.copy("Deliver twice to the same town to win the post clock there. Its crew gets a free wagon pull on each winter job.")
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	for i in 2:
		var town: int = p.destination(lines[i])
		var next := "Win the clock" if p.visits[town] else "First visit"
		if p.reloads(town): next += " + free reload"
		var title := "%d    %s    /    %s\n%s"%[i+1,c.NAMES[town],c.NAMES[lines[i]],next]
		var b = ui.button(row,title,key.bind(ui,KEY_1+i),ui.RED if choice==i else ui.GREEN)
		b.custom_minimum_size.x = 400
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line: int = lines[choice]
	var dest: int = p.destination(line)
	var tour: int = c.orders.corridor(c,p.partner,dest)
	ui.copy("With the clock in "+c.NAMES[dest]+", the closing tour pairs its locals with "+c.NAMES[p.partner]+" on "+c.NAMES[tour]+". Existing orders take priority.")
	if c.home<0:
		ui.label(ui.sheet,"Try this delivery as your first train. Only confirming a home makes it permanent.",17,ui.INK,true)
		for base in 3:
			var guide = preload("res://home_guide.gd").new()
			guide.opening_delivery(s,base,line)
			var after = guide.rehearsal(s)
			var status := "Today" if guide.today else "After night train"
			if not c.eligible(s,base): status += "   •   Preview only"
			var title := "%d    %s    /    %s    •    +%s\n%s"%[base+3,c.NAMES[base],status,c.quantities(after.stock),after.power()]
			var b = ui.button(ui.sheet,title,key.bind(ui,KEY_3+base),ui.GREEN if c.eligible(s,base) else ui.INK)
			b.tooltip_text = c.HOMES[base]
			if not guide.today: b.tooltip_text += "    /    "+Early.platform(s,line,base)
			if not c.eligible(s,base): b.tooltip_text += "    •    Complete two local projects to settle here."
	else:
		var lock := Early.blocked(s,line)
		if lock:
			ui.copy("To run "+c.NAMES[line]+"    /    "+lock)
		else:
			ui.label(ui.sheet,"+"+c.quantities(c.yield_for(line,true)),18,ui.GREEN,true)
			if c.morning and c.morning.front()!=line: ui.copy("This departure clears your remaining Home trains plan.")
			ui.button(ui.sheet,"Return    Drive "+c.NAMES[line]+" to deliver to "+c.NAMES[dest],key.bind(ui,KEY_ENTER),ui.RED)
	ui.button(ui.sheet,"Esc    Back to the station",key.bind(ui,KEY_ESCAPE),ui.INK)


func collect(ui,c,p):
	var lines := routes(p)
	ui.heading(c.NAMES[p.partner]+"    /    Collect "+p.GOODS[p.partner])
	ui.copy("The car is empty. Collect a load, then use Shift 5 to choose where it goes. A second delivery to the same town wins the post clock.")
	for town in 3:
		if p.visits[town]:
			ui.label(ui.sheet,c.NAMES[town]+"    •    One delivery left",17,ui.GREEN,true)
			ui.copy(p.NOTES[p.partner][town])
	for i in lines.size():
		var line: int = lines[i]
		var lock := Early.blocked(ui.s,line)
		var gain: String = lock if lock else "+"+c.quantities(c.yield_for(line,true))
		var b = ui.button(ui.sheet,"%d    %s    /    %s"%[i+1,c.NAMES[line],gain],key.bind(ui,KEY_1+i),ui.RED if i==choice else ui.GREEN)
		b.custom_minimum_size.x = 720
	var run: int = lines[choice]
	if not Early.blocked(ui.s,run):
		if c.morning and c.morning.front()!=run: ui.copy("This departure clears your remaining Home trains plan.")
		ui.button(ui.sheet,"Return    Drive "+c.NAMES[run]+" to collect "+p.GOODS[p.partner],key.bind(ui,KEY_ENTER),ui.RED)
	ui.button(ui.sheet,"Esc    Back to the station",key.bind(ui,KEY_ESCAPE),ui.INK)

func letter(ui,c,p):
	var line: int = c.orders.corridor(c,p.partner,p.host)
	ui.heading(c.NAMES[p.host]+" keeps the clock")
	ui.copy(p.NOTES[p.partner][p.host])
	ui.copy(p.REPLIES[p.partner][p.host])
	ui.copy("The town gets one free wagon pull on every winter job. On the closing tour, "+c.NAMES[line]+" pairs its locals with "+c.NAMES[p.partner]+" unless an order fixes the route.")
	ui.button(ui.sheet,"Return    Visit the post clock in "+c.NAMES[p.host],p.visit.bind(ui),ui.RED)
	ui.button(ui.sheet,"Esc    Back to the station",ui.close,ui.INK)
