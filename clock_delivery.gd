extends RefCounted

const Early = preload("res://early_services.gd")
var choice := 0

func available(s) -> bool:
	var c = s.council
	return c.plans.loaded and c.plans.partner>=0 and s.level<4 and not s.celebrated and not s.done and c.plans.host<0

func open(ui):
	if not available(ui.s) or ui.page: return
	var s = ui.s
	var c = s.council
	var p = c.plans
	choice = 0
	for i in 2:
		var line: int = p.UNLOAD[p.partner][i]
		if p.destination(line)==p.target or (c.morning and c.morning.front()==line):
			choice = i
			break
		if c.home>=0 and Early.blocked(s,p.UNLOAD[p.partner][choice]) and not Early.blocked(s,line): choice = i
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
	var line: int = p.UNLOAD[p.partner][choice]
	if code in [KEY_1,KEY_2]:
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
	var lines: Array = p.UNLOAD[p.partner]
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
