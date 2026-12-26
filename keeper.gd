extends RefCounted

# One turn of the post clock's key per commission. Route entries 0–5
# remain rail services. Entries 6–11 record the matching hand wind.
const HAND := 6
const NAMES := ["Nell","Tomás","Ada"]
const STORIES := [
	["","Nell laid the key on an apple crate and traced its teeth in chalk. Inés keeps the pattern under the counter.","Nell drilled a hole in the end of the key. Ada wears it on a ribbon between shows."],
	["Tomás wrapped the bow in saddle leather. Nell can turn it in the frost without taking off her gloves.","","Tomás saddled up before sunrise to get the key here. Ada slipped a pair of tickets into his hat."],
	["Ada brought the key to the forge with a broken tooth. Nell made a new one from the end of a rail.","Ada marked the long tooth with a dab of stage paint. Tomás can find it by lantern light.",""]
]

static func used(routes: Array) -> bool:
	return not routes.is_empty() and routes.max()>=HAND

static func lines(c) -> Array:
	var p = c.plans
	if p.host<0 or p.partner<0: return []
	return [p.host,c.orders.corridor(c,p.host,p.partner)]

static func reason(c,k,town: int,at: Array,line: int) -> String:
	if line not in lines(c): return "No key"
	var after: Array = k.step(c,at,line)
	if not after or k.distance_to_noon(c,after)>=99: return "Would miss noon"
	if not after.max(): return "Finish by train"
	if not k.jewels&(1<<town):
		var last: int = k.last_train(c,town)
		if k.distance_to_noon(c,k.step(c,at,last))<99 and k.distance_to_noon(c,k.step(c,after,last))==99:
			return "Save the ruby finish"
	return ""

static func turn(ui,line: int):
	var c = ui.s.council
	var k = c.clocks
	if not c.finished() or k.active<0 or used(k.routes) or reason(c,k,k.active,k.left,line): return
	k.routes.append(HAND+line)
	k.left = k.step(c,k.left,line)
	k.message = NAMES[c.plans.host]+" turned the key    •    "+k.times()
	var game = ui.game
	game.street.wind_hands(k)
	game.store_progress()
	c.plans.visit(ui)
	game.exchange_clock.start_turn(k.hours(c,line))
	game.play_effect(preload("res://audio/clock.wav"))
	ui.update()

static func page(ui):
	var c = ui.s.council
	var k = c.clocks
	var p = c.plans
	ui.heading(NAMES[p.host]+"    /    The "+c.NAMES[p.host]+" key")
	ui.copy(STORIES[p.partner][p.host])
	ui.copy("One free turn per commission. Wind this clock alone or send the time to "+c.NAMES[p.partner]+" too. A train must sound the final bells.")
	ui.label(ui.sheet,"Now    /    "+k.times(),17,ui.RED,true)
	for line in lines(c):
		var lock := reason(c,k,k.active,k.left,line)
		if used(k.routes): lock = "Key used this round"
		var label: String = c.NAMES[p.host]+(" + "+c.NAMES[p.partner] if line>=3 else " alone")
		var detail := lock
		if not lock:
			var after: Array = k.step(c,k.left,line)
			detail = "After    %d    /    %d    /    %d o’clock    •    %d trains to noon"%[12-after[0],12-after[1],12-after[2],k.distance_to_noon(c,after)]
		ui.button(ui.sheet,label+"    +%dh"%k.hours(c,line)+"\n"+detail,turn.bind(ui,line)).disabled = not lock.is_empty()
	ui.button(ui.sheet,"Visit "+NAMES[p.host]+" at the post clock",p.visit.bind(ui),ui.INK)
	ui.button(ui.sheet,"Back to noon bells",ui.open.bind("town_clocks"),ui.INK)
