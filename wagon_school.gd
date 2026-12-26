extends RefCounted

# One seal per founding town. The player can try again on a later pickup.
var crews := 0
var pending := -1

func restore(c,data):
	if c.built.size()<2 or not data is int or data not in range(8): return
	crews = data & ((1<<c.built[0])|(1<<c.built[1]))

func town(c) -> int:
	if c.built.size() not in range(2,9) or c.shift.step or c.shift.ticket<0: return -1
	return c.built[c.shift.ticket]

func open(ui):
	if town(ui.s.council)>=0: ui.open("wagon_school")

func key(ui,code: int):
	if ui.page!="wagon_school": return
	var c = ui.s.council
	var city := town(c)
	if code==KEY_ESCAPE: ui.open("founders_shift")
	elif code==KEY_D and city>=0 and not crews&(1<<city) and not ui.s.done&3:
		pending = city
		ui.chapter.board.choose(ui,city)
		pending = -1

func qualify(s,city: int) -> String:
	var c = s.council
	if c.shift.step!=1 or c.shift.ticket<0 or c.built[c.shift.ticket]!=city or crews&(1<<city): return ""
	crews |= 1<<city
	var note: String = c.NAMES[city]+" crew qualified    •    +1 "+c.Bids.SINGLE[city]+" per founders’ wagon"
	s.register.entries[0].notes.append(note)
	return note

func page(ui):
	var c = ui.s.council
	var city := town(c)
	if city<0: return
	var guild: bool = c.built[0]==c.built[1]
	var passed := bool(crews&(1<<city))
	var test = preload("res://pilot_run.gd")
	ui.heading(c.NAMES[city]+"    /    "+test.TITLES[city])
	ui.copy("Train one crew for both guild wagons." if guild else "Each co-op town trains its own crew. Qualify both and their supplies travel together on every founders’ wagon.")
	ui.label(ui.sheet,"Pickup    /    "+c.NAMES[city]+"    •    Wagon %d"%(c.shift.ticket+1),19,ui.GREEN,true)
	ui.copy(test.RULES[city]+" Brake on gold. The pickup still counts if you miss, and you can try again on a later shift.")
	var supply: String = c.Bids.SINGLE[city]
	var promise: String = "Every founders’ delivery brings +1 "+supply+", starting with the wagon you load today."
	ui.copy(promise)
	var other: int = c.built[1-c.shift.ticket]
	var partner: String = "either other local" if guild else "the "+c.NAMES[other]+" local"
	ui.copy("On tour the "+c.NAMES[city]+" coach can take freight free from "+partner+". In autumn its crew signs at the depot on arrivals from "+partner+".")
	var v = preload("res://works_plan.gd").new().projected(c)
	var normal = v.tour
	var next = normal.get_script().new()
	next.linked = normal.linked.duplicate()
	v.shift.school.crews |= 1<<city
	next.prepare(v)
	var times := []
	for tour in [normal,next]:
		var n: int = tour.remaining([0,0])
		tour.select_schedule(true)
		times.append([n,tour.remaining([0,0])])
	var forecast := "Tour %d → %d trains    •    Charter %d → %d trains"%[times[0][0],times[1][0],times[0][1],times[1][1]]
	ui.label(ui.sheet,("Qualified    /    " if passed else "If qualified    /    ")+forecast,17,ui.GREEN,true)
	ui.copy("Uses your building plan, balancing any unplanned sites. Later orders can change the result.")
	if not passed:
		ui.button(ui.sheet,"D    Drive the pickup trial    •    Earn +1 "+supply+" per wagon",key.bind(ui,KEY_D),ui.RED)
	ui.button(ui.sheet,"Esc    Back to shift",key.bind(ui,KEY_ESCAPE),ui.INK)
