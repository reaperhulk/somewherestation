extends RefCounted

# A trained crew stays behind while the player surveys the other two
# platforms. The first successful meeting replaces only this crew's link.
const STOPS := [[2,1],[0,2],[0,1]]
var origin := -1
var called := false
var delivered := false
var button: Button

static func trained(s,i: int) -> bool:
	return i in range(3) and i!=s.cab_teacher() and (s.cab_grades&(1<<i))!=0 and s.council.built.count(i)>=2

static func available(s) -> bool:
	for i in 3:
		if trained(s,i): return true
	return false

static func restore(s,data):
	s.council.feeders = valid_links(s,data)

static func valid_links(s,data) -> Array:
	var links := [-1,-1,-1]
	if data is Array and data.size()==3:
		for i in 3:
			if trained(s,i) and data[i] is int and data[i] in STOPS[i]: links[i] = data[i]
	return links

static func estimate(v,source: int,stop: int) -> Array:
	var t = v.tour.get_script().new()
	t.linked = v.tour.linked.duplicate()
	t.feeders = v.feeders.duplicate()
	t.feeders[source] = stop
	t.prepare(v)
	var count: int = t.remaining([0,0])
	t.select_schedule(true)
	return [count,t.remaining([0,0])]

static func benefit(c,i: int) -> String:
	var n: int = c.feeder_load(i)
	return "+$%d"%(2*n) if c.built.size()==9 else "+%d %s"%[n,c.GOODS[i]]

static func page(ui):
	var s = ui.s
	var c = s.council
	ui.heading("Feeder trains")
	ui.sheet.add_theme_constant_override("separation",6)
	ui.copy("Your crew sends freight from home. Drive the other two stops to choose which local will collect it.").custom_minimum_size.x = 760
	ui.copy("Whistle with X on the approach, then brake on gold. For the second town, whistle after leaving the first.")
	var forecast = preload("res://works_plan.gd").new().projected(c) if c.built.size()<9 else null
	for i in 3:
		if not trained(s,i): continue
		var link: int = c.feeders[i]
		var stops: Array = STOPS[i]
		var line: int = c.orders.corridor(c,stops[0],stops[1])
		var now: String = "No connection" if link<0 else "Now serving "+c.NAMES[link]
		ui.label(ui.sheet,c.NAMES[i]+"    /    "+benefit(c,i)+" per local    •    "+now,19,ui.RED,true)
		var crew: int = s.CabSchool.active(s,[stops[0],stops[1]])
		ui.copy(c.NAMES[line]+"    •    "+s.CabSchool.PEOPLE[crew]+"    /    "+s.CabSchool.PRIZES[crew])
		if c.built.size()<9:
			var loads := PackedStringArray()
			for stop in stops:
				var goods: Array = c.yield_for(stop)
				if link!=stop: goods[i] += c.feeder_load(i)
				var times := estimate(forecast,i,stop)
				loads.append(c.NAMES[stop]+"    /    "+c.quantities(goods)+"    •    Tour %d    /    Charter %d"%times)
			ui.copy("\n".join(loads))
		else:
			var counts := []
			for stop in stops:
				var trips: Array = c.outings.Returns.forecast(c,i,stop)
				counts.append(c.NAMES[stop]+"    /    Picnic %d    •    Blossom %d    •    Dance %d"%trips)
			ui.copy("\n".join(counts))
		var btn = ui.button(ui.sheet,"%d    Send %s freight    /    %s → %s"%[i+1,c.NAMES[i],c.NAMES[stops[0]],c.NAMES[stops[1]]],drive.bind(ui,i),ui.GREEN)
		btn.disabled = s.CabSchool.blocked(s)
	ui.copy("Finish the current booking or service to drive." if s.CabSchool.blocked(s) else "Projected trains with planned works. At the ninth opening, both tours keep these links. Guest trains calling at a receiver can pick up its feeder freight." if forecast else "Spring coaches → Feeder returns. Counts show trains per outing. Reassigning crews keeps past records.")
	ui.button(ui.sheet,"Esc    Cab school",ui.open.bind("cab_school"),ui.INK)

static func drive(ui,i: int):
	var s = ui.s
	if ui.page!="feeders" or not trained(s,i) or s.CabSchool.blocked(s) or ui.game.moving: return
	var stops: Array = STOPS[i]
	ui.chapter.depart(3*stops[0]+stops[1])
	var cab = ui.game.driver
	if not cab or not cab.junction or cab.second_town=="": return
	cab.school = new()
	cab.school.origin = i
	cab.choose(2)

func start(cab):
	cab.add_key("X    Call feeder",cab.sound_call,cab.game.desk.RED)
	button = cab.buttons.get_child(-1)

func sample(_cab,_travel: float):
	pass

func next_stop(_cab):
	called = false

func whistle(cab):
	if not delivered and cab.speed>0.: called = true

func display(cab,aim: float):
	button.visible = not delivered and not called and cab.waiting<=0.
	if delivered or cab.waiting>0.: return
	button.disabled = cab.speed<=0. or not cab.game.whistle_ready()
	var c = cab.game.service.council
	var action := "Brake now" if absf(aim)<=cab.TOLERANCE else "Brake on gold"
	if not called: action = "X to call here" if cab.second_leg else "X here or wait for "+cab.second_town
	cab.label.text = cab.destination+"    /    "+action
	cab.report.text = c.NAMES[origin]+(" called" if called else " feeder")+"    •    "+benefit(c,origin)+" per local"

func settle(cab,_gap: float) -> String:
	if delivered: return ""
	if not called: return "No change to feeder" if cab.second_leg else "Feeder waiting at "+cab.second_town
	var s = cab.game.service
	var c = s.council
	var stop: int = STOPS[origin][int(cab.second_leg)]
	if c.NAMES[stop]!=cab.destination: return ""
	delivered = true
	c.feeders[origin] = stop
	var result: String = c.NAMES[origin]+" → "+cab.destination+"    •    "+benefit(c,origin)+" per local"
	s.register.entries.front().notes.append("Feeder    /    "+result)
	return result
