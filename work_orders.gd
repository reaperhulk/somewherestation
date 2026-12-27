extends RefCounted

# Each opening creates one new order on that town's local service.
const FARE := 2
var guests := []
const Lists = preload("res://guest_list.gd")
const Links = preload("res://freight_links.gd")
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

# A balanced railway can pool two independent inbound orders. Derive
# the depot from the dated freight ledger so old bookings need no new flag.
func shared_depot(c,buyer: int,pending := -1) -> bool:
	if c.outings.stage(c)<0: return false
	for source in 3:
		if source==buyer or source==pending: continue
		if not winter_stops(c,source)&(1<<buyer): return false
	return true

# One mailbag per buyer. A specialist can serve only its own corridor.
# Through lines 3, 4, 5 omit towns 2, 1, 0 respectively.
func post_lines(c,buyer: int,pending := -1) -> int:
	if buyer not in range(3) or c.built.size()!=9: return 0
	if shared_depot(c,buyer,pending): return 7^(1<<(2-buyer))
	var hub: int = c.outings.terminal(c)
	if hub==buyer or c.built.count(hub)<4: return 0
	if return_orders(c,hub,buyer).size()+int(pending==hub)<2: return 0
	return 1<<(corridor(c,hub,buyer)-3)

func post_offer(c,buyer: int,source := -1) -> String:
	var lines := post_lines(c,buyer,source)
	if source>=0: lines &= ~post_lines(c,buyer)
	return post_caption(c,buyer,lines)

func post_caption(c,buyer: int,lines: int) -> String:
	if not c.mail.open_for_stamp(buyer): return ""
	lines &= ~c.tour.post
	if c.outings.panels&(1<<buyer) and c.outings.Special.kind(c)==0: lines &= ~3
	if c.winter.supplied.size()>=2:
		lines &= ~(1<<(c.winter.supplied[0]+c.winter.supplied[1]-1))
	return "Two-way mail    /    "+c.tour.post_names(lines) if lines else ""

func engine_sidings(c,town: int) -> int:
	return 7 if shared_depot(c,town) else winter_stops(c,town)

func opens_depot(c,source: int,buyer: int) -> bool:
	return shared_depot(c,buyer,source) and not shared_depot(c,buyer)

func depot_reward(c,buyer: int) -> String:
	var effects := []
	var w = c.winter
	if buyer not in w.supplied and (w.job!=buyer or not w.engine_used): effects.append("engine at any siding")
	if spring_invite(c,buyer): effects.append("both spring lines" if w.supplied else "both spring lines if first")
	return c.NAMES[buyer]+" depot    •    "+" + ".join(effects) if effects else ""

# A fourth workplace can charter the buyer's return train. Only count
# orders placed after the tour schedule closed. Keep the two original
# ranks so a third delivery cannot replace the goods on the coach.
func return_orders(c,source: int,buyer: int) -> Array:
	var ranks := []
	if c.built.count(source)<4 or source==buyer: return ranks
	for rank in range(c.tour.linked[source],sent[source].size()):
		if sent[source][rank]==buyer: ranks.append(rank)
		if ranks.size()==2: break
	return ranks

func opens_return(c,source: int,buyer: int) -> bool:
	return spring_invite(c,buyer) and return_orders(c,source,buyer).size()==1 and not (c.outings.relief_links(c,buyer)&(1<<source))

func spring_invite(c,town: int) -> bool:
	var w = c.winter
	if c.built.size()!=9 or w.swing_line>=0 or w.fiddle_line>=0 or w.breakfast.seed_train>=0: return false
	if w.supplied: return w.supplied.front()==town
	return w.job in [-1,town]

func winter_offer(c,town: int,other: int) -> String:
	var w = c.winter
	if town in w.supplied: return ""
	var stops: int = engine_sidings(c,town) | (1<<w.engine_home(c.built))
	if c.tour.relay_stops: stops |= c.tour.relay_stops | (1<<c.built[0])
	if stops&(1<<other): return "Engine already serves this siding"
	if w.job==town and w.engine_used: return "Engine loan already used"
	return w.TARGETS[town]+"    •    Add "+c.NAMES[other]+" siding"

func shipment(town: int,rank: int) -> String:
	return preload("res://closing_tour.gd").FREIGHT[town][rank]

func unit(c,source: int) -> String:
	return "+1 "+("hand" if source==2 else c.GOODS[source])

func terms(c,line: int,other: int,source: int) -> String:
	if c.built.size()==9: return "+$%d per paid "%FARE+c.NAMES[line]+" trip"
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
	var invitation: bool = spring_invite(c,town) and not (c.outings.relief_links(c,town)&(1<<other))
	var depot := depot_reward(c,other) if opens_depot(c,town,other) else ""
	var returning := opens_return(c,town,other)
	var post := post_offer(c,other,town)
	var evening: bool = c.built.size()==9 and not post_lines(c,other) and post_lines(c,other,town)!=0
	sent[town].append(other)
	var reward: String = c.NAMES[corridor(c,town,other)]+"    "+unit(c,town if guest else other)+" per run"
	if c.built.size()<9:
		c.stock[other] += 2
		reward = "+2 "+c.GOODS[other]+"    •    "+reward
	else:
		reward = c.NAMES[corridor(c,town,other)]+"    +$%d per paid trip"%FARE
		c.winter.fit_engine(c)
	var result: String = shipment(town,rank)+" to "+c.NAMES[other]+"    •    "+reward
	if invitation:
		var hint: String = "Supply "+c.NAMES[town]+" first" if not c.winter.supplied else "Winter freight → T"
		entry.notes.append(c.NAMES[other]+" joins the spring coach    •    "+hint)
	if depot: entry.notes.append(depot)
	if returning:
		entry.notes.append("Return coach    •    Two home to "+c.NAMES[other]+". "+("Supply it first in winter." if not c.winter.supplied else "Winter freight → T"))
	if evening: entry.notes.append(c.coach.TITLES[c.coach.works.index(c,other)]+"    •    Last coach → T after the garden")
	if post: entry.notes.append(c.NAMES[other]+"    •    "+post)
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
	ui.sheet.add_theme_constant_override("separation",3 if guests else 7)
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
		var tip := "Each order earns $%d per paid trip between the towns."%FARE
		if c.winter.supplied.size()<3: tip += " A new partner can also open a siding for the sender’s winter delivery."
		ui.copy(tip)
		var title := "Shared depots" if c.outings.stage(c)>=0 else "Return coaches"
		ui.button(ui.sheet,"F    "+title+"    /    Compare deliveries and rewards",ui.open.bind("freight_links"),ui.RED).name = "PairedOrder"
	if count(c): ui.label(ui.sheet,"Orders waiting    /    Pick a workplace",18,ui.RED,true)
	for town in 3:
		if ready(c,town):
			var rank: int = sent[town].size()
			var reminder := Lists.advice(c,town)
			var caption: String = c.WORKS[town][rank]+"    /    "+shipment(town,rank)+"    •    "
			ui.button(ui.sheet,caption+(reminder if reminder else JOBS[town]),offer.bind(ui,town),ui.RED if "until work nine" in reminder or "Short by" in reminder else ui.GREEN)
	if not count(c): ui.copy("All current orders delivered." if c.built else "Choosing a plan costs nothing. Build the workplace to open its driving job.")
	for line in range(3,6):
		var gain := bonus(c,line)
		if gain.max():
			var effect: String = "+"+c.quantities(gain) if c.built.size()<9 else "+$%d per paid trip"%(2*(gain[0]+gain[1]+gain[2]))
			ui.label(ui.sheet,c.NAMES[line]+"    /    "+effect,17,ui.GREEN,true)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if guests: ui.button(row,"X    Unpin evenings",Lists.clear.bind(ui),ui.INK)
	if ui.s.CabSchool.eligible(ui.s):
		ui.button(row,"L    Cab school",ui.open.bind("cab_school"),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ui.s.CabSchool.Feeder.available(ui.s):
		ui.button(row,"R    Feeders",ui.open.bind("feeders"),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Town plans",ui.open.bind("town_plans"),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if c.plans.partner>=0 and ui.s.celebrated and (c.plans.host>=0 or c.built.size()<9):
		ui.button(row,"Clock letter" if c.plans.host>=0 else "Run for the clock",ui.open.bind("exchange"),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Back to the council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func offer(ui,town: int,buyer := -1):
	ui.chapter.board.order_from_mail = ui.page=="mail_partners"
	ui.chapter.board.order_link = buyer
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
	ui.copy(BRIEF[town]+(" Optional buyer task. Brake on gold. H toggles track cues." if c.built.size()==9 else " Brake on gold to sign. H toggles track cues."))
	var reminder := Lists.advice(c,town)
	if reminder: ui.label(ui.sheet,reminder,18,ui.RED,true)
	else: ui.copy("Your partner sets the route for these guests and goods on tour." if c.built.size()<9 else "Choose a permanent partner. The tour stays as printed.")
	var choices := {}
	var compare: bool = c.built.size()==9 and c.winter.job<0 and town not in c.winter.supplied
	if c.built.size()==9 and town not in c.winter.supplied and not (c.winter.job==town and c.winter.engine_used):
		ui.copy("For "+c.winter.TARGETS[town]+", you can use your one free engine pull at your partner’s siding.")
	if c.built.size()==9 and c.built.count(town)>=4 and not c.winter.supplied:
		ui.copy("Four works    •    Two orders to one buyer after opening nine put a return coach on that line.").custom_minimum_size.x = 845
	if c.outings.stage(c)>=0:
		ui.copy("Three works each    •    After the ninth opening, send orders from both neighbours to one depot.").custom_minimum_size.x = 880
	if compare: ui.copy("Trains if you supply "+c.NAMES[town]+" next. ★ Fewest with all crews. Press A to try both routes.")
	var invite := spring_invite(c,town)
	if invite:
		var title: String = preload("res://town_stories.gd").TITLES[town]
		var when: String = "Supply "+c.NAMES[town]+" first." if not c.winter.supplied else "Winter freight → T."
		ui.copy(title+"    /    "+when+" In spring, take two groups home with one going to your partner.")
	var pairs := {}
	for pair in Pairs.notes(c).values():
		if not pair.has("met") and pair.ready and pair.source==town: pairs[pair.recipient] = pair
	if pairs: ui.sheet.add_theme_constant_override("separation",2)
	var crew_guests := []
	for other in 3:
		if town==other: continue
		if c.built.size()<9 and crew_link(c,town,other): crew_guests.append(other)
		var line := corridor(c,town,other)
		var reward := terms(c,line,other,other)
		if c.built.size()==9:
			reward += "    •    "+JOBS[other]+" +$%d"%preload("res://order_run.gd").fee(c,other)
			var access := winter_offer(c,town,other)
			if access: reward += "\n"+access
			var post := post_offer(c,other,town)
			if post: reward += ("    •    " if access else "\n")+post
			var depot := depot_reward(c,other) if opens_depot(c,town,other) else ""
			if depot: reward += "\n"+depot
			elif opens_return(c,town,other):
				reward += "\nReturn coach    •    "+preload("res://town_stories.gd").TITLES[other]+" if "+c.NAMES[other]+" first"
			elif invite and town in c.winter.supplied:
				reward += "\n"+("Spring seat already open" if c.outings.relief_links(c,town)&(1<<other) else "Open a spring seat")+" on "+c.NAMES[line]
			if compare: reward += "\nComparing crews…"
		if other in crew_guests: reward += "\n"+forecast(c,town,other,false)
		var label: String = "Send to "+c.NAMES[other]
		if c.built.size()==9 and Lists.fits(guests,c.built):
			var needed := Lists.due(c,guests,town)
			if other in needed: label += "    ★"
			elif needed and c.built.count(town)-sent[town].size()<=needed.size(): label += "    •    Risks guest list"
		var lost := Links.closes(c,town,other)
		if lost>=0: label += "    •    Closes "+c.NAMES[lost]+(" depot" if c.outings.stage(c)>=0 else " return coach")
		label += "    /    "+reward
		if pairs.has(other): label += "\n★ Pair    /    "+pairs[other].reward
		var choice = ui.button(ui.sheet,label,ui.chapter.board.choose.bind(ui,town,other),ui.RED if pairs.has(other) or c.goal()==other else ui.GREEN)
		choice.name = "Buyer%d"%other
		if compare: choices[other] = choice
	if crew_guests:
		ui.label(ui.sheet,"Crew badges    /    Change the return load",18,ui.GREEN,true)
		ui.copy("A dash means no meeting yet. (+) shows extra trains. Estimates use "+("your saved plan." if c.sites else "a balanced plan."))
		for other in crew_guests:
			var line := corridor(c,town,other)
			var title: String = "Invite "+c.NAMES[other]+"    /    "+terms(c,line,other,town)
			ui.button(ui.sheet,title+"\n"+CUES[other]+"    •    "+forecast(c,town,other,true),ui.chapter.board.choose.bind(ui,town,other,true),ui.INK)
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	if compare: preload("res://trade_forecast.gd").new().compare(ui,town,choices,footer)
	if c.built.size()==9: ui.button(footer,"P    Evening invitations",ui.chapter.board.evenings.open.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if c.built.size()<9:
		var p = ui.chapter.board.planner
		var model = p.get_script().new()
		model.prepare(ui)
		var lost: Array = p.deliveries.at_risk(c,model,town)
		var text := "D    Compare deliveries"
		if lost: text = "D    Sending now risks "+("two routes" if lost.size()>1 else c.NAMES[lost.front()])
		ui.button(footer,text,p.deliveries.open.bind(ui),ui.RED if lost else ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if c.built.size()<9 and c.first.seals:
		ui.button(footer,"W    Compare winter crews",ui.chapter.board.order_crews.begin.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ui.chapter.board.order_link>=0:
		ui.button(footer,"Esc    Compare deliveries",Links.back.bind(ui),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else: ui.button(footer,"Back to orders",ui.open.bind("work_orders"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
