extends RefCounted

const TITLES := ["Porch swing","Apple seeds","Spring fiddle"]
const REWARDS := [
	"Teach one crew to brake for you when you coast.",
	"Plant a tree. Its train carries any school jam and earns $2 extra.",
	"Play the bells to earn free shunts, then $3 concert fares."
]
var planning := false
var choices := []
var schedules := {}

static func available(c) -> bool:
	var w = c.winter
	if w.job>=0 or w.swing_line>=0 or w.breakfast.seed_train>=0 or w.fiddle_line>=0: return false
	if w.supplied: return c.outings.relief_links(c,w.supplied.front())!=0
	for town in 3:
		if c.outings.relief_links(c,town): return true
	return false

func open(ui):
	var c = ui.s.council
	planning = ui.page=="works_plan"
	if not planning and not available(c): return
	choices.clear()
	schedules.clear()
	if planning:
		var v = ui.chapter.board.planner.forecast(c)
		var origin: int = v.built[0]
		# Model completing both trials before work nine. Rebuild only
		# the pilot table on the private copy, keeping orders and clocks.
		for town in 3:
			if town!=origin: v.tour.pilots[v.orders.corridor(v,origin,town)] = [origin,town]
		for charter in [false,true]:
			v.tour.select_schedule(charter)
			for line in v.tour.pilots:
				var stop: int = v.tour.pilots[line][1]
				if not schedules.has(line) and v.tour.link_hint([0,0],7^(1<<stop),{},true):
					schedules[line] = "charter" if charter else "tour"
		for town in 3:
			if lines(v,town): choices.append(town)
	elif not c.winter.supplied:
		for town in 3:
			if c.outings.relief_links(c,town): choices.append(town)
	elif c.outings.host<0:
		choices = trips(c)
	ui.open("town_stories")

func lines(c,town: int) -> Array:
	var names := []
	for line in schedules:
		if c.MASK[line]&(1<<town): names.append(c.NAMES[line]+" ("+schedules[line]+")")
	return names

# Breadth first over the three queues. Never cross another winning ride
# en route to the requested one. That earlier crew would keep the reward.
func trips(c) -> Array:
	var base: int = c.winter.supplied.front()
	var links: int = c.outings.relief_links(c,base)
	var wanted := []
	for town in 3:
		if links&(1<<town): wanted.append(c.orders.corridor(c,base,town))
	var best := {}
	var o = c.outings.get_script().new()
	o.sponsor = c.outings.sponsor
	for host in 3:
		o.prepare(c,host,o.relief_route(c))
		var queue := [[o.at,[]]]
		var seen := {o.at:true}
		for entry in queue:
			var pos: Array = entry[0]
			var path: Array = entry[1]
			if 6 in pos: continue
			var home := 0
			for i in 3:
				if o.stops[6*i+pos[i]]==base: home += 1
			for line in [3,4,5,0,1,2]:
				var seats: Array = o.riders(c,pos,line)
				if not seats: continue
				var after: Array = o.step(pos,seats)
				if home==2 and seats.size()==3:
					var finish: int = path.size()+1+o.distance(c,after)
					var score := [path.size()+1,finish-o.target,finish]
					if not best.has(line) or score<best[line].score:
						best[line] = {"host":host,"line":line,"path":path+[line],"score":score}
				elif not seen.has(after) and not (6 in after):
					seen[after] = true
					queue.append([after,path+[line]])
			if best.size()==wanted.size() and wanted.all(func(i): return best[i].path.size()<=path.size()): break
	var result := []
	for line in wanted:
		if best.has(line): result.append(best[line])
	return result

func key(ui,code: Key):
	var c = ui.s.council
	if code in [KEY_ESCAPE,KEY_T]:
		ui.open("works_plan" if planning else "winter")
		return
	var n := code-KEY_1
	if n not in range(choices.size()): return
	if planning:
		var p = ui.chapter.board.planner
		var order: Array = p.winter_order.duplicate() if p.winter_order else [0,1,2]
		order.erase(choices[n])
		order.push_front(choices[n])
		p.winter_order = order
		ui.open("works_plan")
	elif not c.winter.supplied:
		c.winter.accept(ui,choices[n])
	elif c.outings.host<0 and available(c):
		var trip: Dictionary = choices[n]
		var o = c.outings
		o.begin(c,trip.host,o.relief_route(c))
		if o.host<0: return
		o.plan.steps = trip.path.duplicate()
		ui.game.store_progress()
		ui.open("spring_plan")

func page(ui):
	var c = ui.s.council
	var w = c.winter
	var p = ui.chapter.board.planner
	if planning or not w.supplied:
		var first: int = p.draft[0] if planning else c.built[0]
		ui.heading("Town stories    /    First winter delivery")
		if planning:
			ui.copy("First workplace in "+c.NAMES[first]+"    •    In Council, pass its G trial for each neighbour before work nine. On tour, use F then W to pick a relay. New orders can change this forecast.")
		else:
			ui.copy("Choose a town to begin its delivery now. Return here after delivery to bring two groups home on a spring train.")
		for town in 3:
			var index := choices.find(town)
			var text: String = c.NAMES[town]+"    /    "+TITLES[town]+"    •    "+REWARDS[town]
			var routes := []
			if planning: routes = lines(c,town)
			else:
				for other in 3:
					if c.outings.relief_links(c,town)&(1<<other):
						var name: String = c.NAMES[c.orders.corridor(c,town,other)]
						if c.orders.shared_depot(c,town): name += " (depot)"
						elif c.orders.winter_stops(c,town)&(1<<other): name += " (trade)"
						elif c.orders.return_orders(c,other,town).size()==2: name += " (return coach)"
						routes.append(name)
			if index>=0:
				text = str(index+1)+"    "+text+"\n"+("Pin first    •    " if planning else "Begin delivery    •    ")+" or ".join(routes)
			else: text += "\n"+("No relay forecast. Try a different building order." if planning else "Send an order from here to invite a partner." if c.orders.ready(c,town) else "No trade route or relay here.")
			var selected: Array = p.winter_order if planning else w.preferred
			var b = ui.button(ui.sheet,text,key.bind(ui,KEY_1+index),ui.RED if selected and selected.front()==town else ui.GREEN)
			b.disabled = index<0
		if planning: ui.copy("Pin one town to the draft, then save the building order. Your first actual delivery decides which story opens.")
	else:
		var town: int = w.supplied.front()
		ui.heading(c.NAMES[town]+"    /    "+TITLES[town])
		ui.copy(REWARDS[town]+" The first crew to bring two groups home together keeps the story.")
		if c.outings.host>=0: ui.copy("Finish your current spring outing first. Your timetable is safe.")
		elif not choices: ui.copy("No spring train can bring both groups home on this timetable.")
		else: ui.copy("Choose a train to book an outing and draft the rides through the homecoming. Press D to drive or C to send the crew.")
		for i in choices.size():
			var trip: Dictionary = choices[i]
			var title := "%d    %s    /    %s"%[i+1,c.NAMES[trip.line],c.outings.EVENTS[trip.host]]
			title += "\n"+" → ".join(trip.path.map(func(line): return c.tour.ABBR[line]))
			title += "    •    "+("Gold possible" if not trip.score[1] else "+%d over gold"%trip.score[1])
			ui.button(ui.sheet,title,key.bind(ui,KEY_1+i),ui.GREEN)
	ui.button(ui.sheet,"Esc    Back to "+("nine works" if planning else "winter freight"),key.bind(ui,KEY_ESCAPE),ui.INK)
