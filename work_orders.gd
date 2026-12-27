extends RefCounted

# Each opening creates one new order on that town's local service.
const Pairs = preload("res://freight_pairs.gd")
const JOBS := ["Steam test","Orchard pickup","Whistle signals"]
const VISITING := ["Steam test","Loading stop","Whistle signals"]
const CUES := ["Match the lever at each post","Stop on blue, then power up","Whistle in each blue band"]
const BRIEF := [
	"Pass each mark with the lever shown. Use → to coast and ↑ for power.",
	"Brake when the stopping diamond reaches the blue platform. Stop there, then press ↑ to leave.",
	"Whistle once in each blue band with X or the whistle button."
]
var sent := [[],[],[]]
# One bit per completed workplace in each town. Trade destinations stay
# independent of who supplies the return wagon.
var returns := [0,0,0]

func crew_link(c,town: int,other: int) -> bool:
	if not c.built or other==town: return false
	var founder: int = c.built[0]
	return (town==founder and c.first.qualified(other)) or (other==founder and c.first.qualified(town))

# A qualified crew can meet the other through service at its own stop.
func meeting_line(c,town: int,other: int,guest: bool) -> int:
	return corridor(c,other if guest else town,3-town-other)

func restore_returns(c,data):
	if not data is Array or data.size()!=3: return
	for town in 3:
		if not data[town] is int or data[town] not in range(64): continue
		for rank in sent[town].size():
			if crew_link(c,town,sent[town][rank]): returns[town] |= data[town]&(1<<rank)

func ready(c,town: int) -> bool:
	return town in range(3) and sent[town].size()<c.built.count(town)

func count(c) -> int:
	return c.built.size()-sent[0].size()-sent[1].size()-sent[2].size()

func corridor(c,town: int,other: int) -> int:
	return c.MASK.find((1<<town)|(1<<other))

func bonus(c,line: int) -> Array:
	var out := [0,0,0]
	if line>=3:
		for town in 3:
			for rank in sent[town].size():
				var other: int = sent[town][rank]
				if corridor(c,town,other)==line:
					out[town if returns[town]&(1<<rank) else other] += 1
	return out

# The printed tour fixes the cutoff for each town. Later shipments
# give the existing engine access to the receiving partner's siding.
func winter_stops(c,town: int) -> int:
	var mask := 0
	for rank in range(c.tour.linked[town],sent[town].size()):
		mask |= 1<<sent[town][rank]
	return mask

# Quote the same engine-only routes as W → H. Never spend the player's
# credit, stamp a manifest or disturb an active yard to compare partners.
func winter_costs(c,town: int) -> Dictionary:
	var live = c.winter
	if c.built.size()!=9 or live.job>=0 or town in live.supplied: return {}
	var w = live.get_script().new()
	w.supplied = live.supplied.duplicate()
	w.job = town
	w.credit = live.credit or c.plans.school_town()==town
	w.prepare(c)
	w.tracks = w.initial(c,town)
	var model := {"winter":w,"plans":c.plans,"built":c.built}
	var costs := {}
	var existing: int = w.trade_stops[town]
	for partner in 3:
		if partner==town: continue
		w.trade_stops[town] = existing | (1<<partner)
		var guide = w.Guide.new()
		guide.find(model)
		costs[partner] = guide.trains
	return costs

func winter_offer(c,town: int,other: int) -> String:
	var w = c.winter
	if town in w.supplied: return ""
	var stops: int = winter_stops(c,town) | (1<<w.engine_home(c.built))
	if c.tour.relay_stops: stops |= c.tour.relay_stops | (1<<c.built[0])
	if stops&(1<<other): return "Engine already serves this siding"
	if w.job==town and w.engine_used: return "Engine loan already used"
	return w.TARGETS[town]+"    •    Add "+c.NAMES[other]+" siding"

func shipment(town: int,rank: int) -> String:
	return preload("res://closing_tour.gd").FREIGHT[town][rank]

func unit(c,source: int) -> String:
	return "+1 "+("hand" if source==2 else c.GOODS[source])

func terms(c,line: int,other: int,source: int) -> String:
	if c.built.size()==9: return "+$2 per paid "+c.NAMES[line]+" trip"
	return "+2 "+c.GOODS[other]+" now    •    "+unit(c,source)+" per "+c.NAMES[line]

func settle(s,town: int,other: int,rank: int,guest := false) -> String:
	var c = s.council
	if not ready(c,town) or other not in range(3) or other==town or sent[town].size()!=rank: return ""
	if not s.register.entries: return ""
	var entry: Dictionary = s.register.entries[0]
	if entry.train!=c.LINES[town] or entry.day!=s.day-1: return ""
	if guest:
		if not crew_link(c,town,other) or c.built.size()>=9: return ""
		returns[town] |= 1<<rank
	sent[town].append(other)
	var reward: String = c.NAMES[corridor(c,town,other)]+"    "+unit(c,town if guest else other)+" per run"
	if c.built.size()<9:
		c.stock[other] += 2
		reward = "+2 "+c.GOODS[other]+"    •    "+reward
	else:
		reward = c.NAMES[corridor(c,town,other)]+"    +$2 per paid trip"
		c.winter.fit_engine(c)
	var result: String = shipment(town,rank)+" to "+c.NAMES[other]+"    •    "+reward
	entry.notes.append(result)
	c.report = result
	return result

func restore(c,data: Variant):
	if not data is Array or data.size()!=3: return
	for town in 3:
		var row = data[town]
		if not row is Array or row.size()>c.built.count(town): continue
		if row.all(func(i): return i is int and i in range(3) and i!=town):
			sent[town] = row.duplicate()

func plan(ui,town: int):
	var c = ui.s.council
	if town not in c.options(): return
	c.prioritize(town)
	ui.game.store_progress()
	ui.open("council")

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading(("Work orders    /    " if c.built else "Compare works    /    ")+c.NAMES[c.home])
	if c.built.size()<9:
		var notes := Pairs.notes(c)
		var pick := -1
		for key in notes:
			if notes[key].has("met"): continue
			if pick<0 or notes[key].ready: pick = key
			if notes[key].ready: break
		if pick>=0:
			var pair: Dictionary = notes[pick]
			var text := "F    Pair with "+shipment(pick/6,pick%6)+"    /    "+Pairs.cue(pair)
			var button = ui.button(ui.sheet,text,Pairs.follow.bind(ui,pair),ui.GREEN)
			button.name = "PairedOrder"
			button.tooltip_text = pair.reward+"    /    "+("Review order" if pair.ready else "Review building plan")
		elif notes:
			var first: int = notes.keys()[0]
			ui.copy("On track    /    "+shipment(first/6,first%6)+"    •    "+notes[first].met+"    /    Pin this shipment on the loading board after opening nine works.")
		else: ui.copy("Each workplace offers one local job. Earn two supplies now and one per connecting train. The loading crew sets the return load.")
		ui.label(ui.sheet,"Choose a plan    /    "+c.quantities(c.stock)+" in store" if c.stock.max() else "Choose a plan    /    Stores empty",18,ui.RED,true)
		for i in c.options():
			var rank: int = c.built.count(i)
			var missing: String = c.quantities(c.missing(i))
			var need := "Ready" if missing=="Ready" else "Need "+missing
			var supplier: int = c.Bids.offer(c,i)
			if supplier>=0: need = "Ready with "+c.Bids.name_of(c,supplier)
			var title: String = c.NAMES[i]+"    /    "+c.name_for(i)+"    •    "+need
			var perk: String = c.PERKS[rank] if c.built.size()<8 else c.ENDINGS[c.home]
			if c.built.size()<8: perk += "    •    "+c.Bids.TERMS[i]
			ui.button(ui.sheet,title+"\n"+perk+"    •    "+JOBS[i]+" for "+shipment(i,rank).to_lower(),plan.bind(ui,i),ui.RED if i==c.goal() else ui.INK)
	else:
		var tip := "Each order earns $2 per paid trip between the towns."
		if c.winter.supplied.size()<3: tip += " A new partner can also open a siding for the sender’s winter delivery."
		ui.copy(tip)
	if count(c): ui.label(ui.sheet,"Orders waiting    /    Pick a workplace",18,ui.RED,true)
	for town in 3:
		if ready(c,town):
			var rank: int = sent[town].size()
			ui.button(ui.sheet,c.WORKS[town][rank]+"    /    "+shipment(town,rank)+"    •    "+JOBS[town],offer.bind(ui,town),ui.GREEN)
	if not count(c): ui.copy("All current orders delivered." if c.built else "Choosing a plan costs nothing. Build the workplace to open its driving job.")
	for line in range(3,6):
		var gain := bonus(c,line)
		if gain.max():
			var effect: String = "+"+c.quantities(gain) if c.built.size()<9 else "+$%d per paid trip"%(2*(gain[0]+gain[1]+gain[2]))
			ui.label(ui.sheet,c.NAMES[line]+"    /    "+effect,17,ui.GREEN,true)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if ui.s.CabSchool.eligible(ui.s):
		ui.button(row,"L    Cab school",ui.open.bind("cab_school"),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ui.s.CabSchool.Feeder.available(ui.s):
		ui.button(row,"R    Feeders",ui.open.bind("feeders"),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Town plans",ui.open.bind("town_plans"),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if c.plans.partner>=0 and ui.s.celebrated and (c.plans.host>=0 or c.built.size()<9):
		ui.button(row,"Clock letter" if c.plans.host>=0 else "Run for the clock",ui.open.bind("exchange"),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Back to the council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func offer(ui,town: int):
	ui.chapter.board.order_town = town
	ui.open("order_offer")

func preview(c,town: int,other: int,guest: bool,follow := -1,recipient := -1):
	var v = preload("res://works_plan.gd").new().projected(c)
	if guest: v.orders.returns[town] |= 1<<sent[town].size()
	v.orders.sent[town].append(other)
	var tour = v.tour.get_script().new()
	tour.linked = v.tour.linked.duplicate()
	tour.linked[town] += 1
	if follow>=0:
		v.orders.sent[follow].append(recipient)
		tour.linked[follow] += 1
	tour.prepare(v)
	return tour

func estimate(c,town: int,other: int,guest: bool) -> Array:
	var tour = preview(c,town,other,guest)
	var ordinary: int = tour.remaining([0,0])
	tour.select_schedule(true)
	return [ordinary,tour.remaining([0,0])]

func forecast(c,town: int,other: int,guest: bool) -> String:
	var t = preview(c,town,other,guest)
	var planner = preload("res://tour_loads.gd").new()
	var rank: int = sent[town].size()
	var totals := []
	var reachable := false
	for charter in [false,true]:
		t.select_schedule(charter)
		planner.prepare(t)
		var slot: int = t.queues[1].find_custom(func(item): return item[1]==town and item[2]==rank)
		var offer: Array = planner.route(1<<slot,0,false)
		var cost: int = t.remaining([0,0])
		var text := ("Charter " if charter else "Tour ")+str(cost)
		if offer:
			reachable = true
			if offer[0].size()>cost: text += " (+%d)"%(offer[0].size()-cost)
		else: text += " (–)"
		totals.append(text)
	var route: String = t.ABBR[meeting_line(c,town,other,guest)]
	return ("Meet "+route if reachable else "Needs "+route)+"    •    "+"    •    ".join(totals)

func details(ui):
	var c = ui.s.council
	var town: int = ui.chapter.board.order_town
	if not ready(c,town): return
	var rank: int = sent[town].size()
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading(c.WORKS[town][rank]+"    /    "+shipment(town,rank))
	ui.copy(c.STORY[town][rank])
	ui.label(ui.sheet,"Drive "+c.NAMES[town]+"    •    "+JOBS[town],19,ui.GREEN,true)
	ui.copy(BRIEF[town]+" Brake on gold to sign. You can retry missed orders.")
	ui.copy("Your partner sets the route for these guests and goods on tour." if c.built.size()<9 else "Choose a permanent partner. The tour stays as printed.")
	var costs := winter_costs(c,town)
	if c.built.size()==9 and town not in c.winter.supplied and not (c.winter.job==town and c.winter.engine_used):
		ui.copy("For "+c.winter.TARGETS[town]+", you can use your one free engine pull at your partner’s siding.")
	if costs: ui.copy("Train counts assume you supply "+c.NAMES[town]+" next with today’s crews and no workshop moves.")
	var pairs := {}
	for pair in Pairs.notes(c).values():
		if not pair.has("met") and pair.ready and pair.source==town: pairs[pair.recipient] = pair
	if pairs: ui.sheet.add_theme_constant_override("separation",2)
	var guests := []
	for other in 3:
		if town==other: continue
		if c.built.size()<9 and crew_link(c,town,other): guests.append(other)
		var line := corridor(c,town,other)
		var reward := terms(c,line,other,other)
		if c.built.size()==9:
			var access := winter_offer(c,town,other)
			if access: reward += "\n"+access
			if costs: reward += "    •    "+("1 train" if costs[other]==1 else "%d trains"%costs[other])
		if other in guests: reward += "\n"+forecast(c,town,other,false)
		var label: String = "Send to "+c.NAMES[other]+"    /    "+reward
		if pairs.has(other): label += "\n★ Pair    /    "+pairs[other].reward
		ui.button(ui.sheet,label,ui.chapter.board.choose.bind(ui,town,other),ui.RED if pairs.has(other) or c.goal()==other else ui.GREEN)
	if guests:
		ui.label(ui.sheet,"Crew badges    /    Change the return load",18,ui.GREEN,true)
		ui.copy("A dash means no meeting yet. (+) shows extra trains. Estimates use "+("your saved plan." if c.sites else "a balanced plan."))
		for other in guests:
			var line := corridor(c,town,other)
			var title: String = "Invite "+c.NAMES[other]+"    /    "+terms(c,line,other,town)
			ui.button(ui.sheet,title+"\n"+CUES[other]+"    •    "+forecast(c,town,other,true),ui.chapter.board.choose.bind(ui,town,other,true),ui.INK)
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	if c.built.size()<9 and c.first.seals:
		ui.button(footer,"W    Compare winter crews",ui.chapter.board.order_crews.begin.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(footer,"Back to orders",ui.open.bind("work_orders"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
