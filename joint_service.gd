extends RefCounted

# Forecast on a separate railway. Neither a sponsor nor the first two
# freight crews can be undone once their deliveries have run.
var route := -1
var offers := []
var chosen := -1
var forecast
var revealed := false
var use_credits := false
var full_first := false
var alternatives := []
var ordinary := []

func clear():
	forecast = null
	use_credits = false
	ordinary = []
	alternatives = []
	full_first = false
	offers = []
	chosen = -1

func available(c) -> bool:
	return c.finished() and c.winter.supplied.size()<3 and not c.winter.plan and (c.outings.host>=0 or c.outings.count()<3)

func begin(ui):
	var c = ui.s.council
	if not available(c): return
	ordinary = []
	forecast = c.get_script().new()
	forecast.home = c.home
	forecast.built = c.built.duplicate()
	forecast.builders = c.builders.duplicate()
	forecast.shift.shop.owner = c.shift.shop.owner
	forecast.winter.snow = c.winter.snow
	forecast.winter.supplied = c.winter.supplied.duplicate()
	forecast.winter.breakfast.gifts = c.winter.breakfast.gifts
	forecast.winter.verse = c.winter.verse
	forecast.winter.fiddle_line = c.winter.fiddle_line
	forecast.winter.roster = c.winter.roster.duplicate()
	forecast.winter.prepare(forecast)
	select(ui,c.outings.charter)

func select(ui,line: int):
	use_credits = false
	compare(ui.s.council,line)
	ui.open("joint_service")

func compare(c,line: int):
	chosen = -1
	offers = []
	route = line
	alternatives = []
	full_first = false
	forecast.plans.partner = c.plans.partner
	forecast.plans.copy_roads(c.plans)
	var w = forecast.winter
	var o = forecast.outings
	o.sponsor = c.outings.sponsor
	for host in 3:
		if c.outings.host>=0:
			if c.outings.host!=host: continue
		elif c.outings.best[host]: continue
		o.prepare(forecast,host,line)
		var pos: Array = c.outings.at if c.outings.host>=0 else o.at
		var cache := {}
		for town in 3:
			if town in w.supplied or (c.winter.job>=0 and c.winter.job!=town): continue
			var tracks: Array = c.winter.tracks if c.winter.job>=0 else w.initial(forecast,town)
			var credit: bool = c.winter.credit or (c.winter.job<0 and c.plans.school_town()==town)
			offers.append(timetable(w,o,tracks,pos,cache,town,host,false,credit))
			if line==o.Special.ID:
				alternatives.append(timetable(w,o,tracks,pos,cache,town,host,true,credit))
	if line<0 and c.outings.host<0: ordinary = offers.map(func(item): return item.total)

func timetable(w,o,tracks: Array,pos: Array,cache: Dictionary,town: int,host: int,prefer_full := false,credit := false) -> Dictionary:
	var plan := []
	var holds := 0
	var shunts := 0
	var riders := []
	var full := 0
	var spend := 0
	var left: int = o.distance(forecast,pos)
	while tracks!=w.goal:
		var hint: Array = w.shared_hint(forecast,tracks,pos,cache,0,prefer_full,int(credit) if use_credits else -1)
		var line: int = hint[2]
		var seats: Array = o.riders(forecast,pos,line)
		var after: Array = w.step(tracks,line)
		var boarded: bool = seats and not hint[3]
		var drives: bool = boarded or line!=forecast.plans.partner
		if hint[3]: holds |= 1<<plan.size()
		if seats and not hint[3]:
			if o.charter==o.Special.ID and seats.size()==3:
				full |= 1<<plan.size()
			riders.append(o.names(pos,seats))
			pos = o.step(pos,seats)
		elif line==forecast.plans.partner:
			shunts += 1
			riders.append("Yard crew    •    Hold riders" if hint[3] else "Yard crew    •    No departure")
		else:
			if credit and line<3 and o.charter==o.Special.ID:
				credit = false
				drives = false
				spend |= 1<<plan.size()
				riders.append("S    Free shunt    •    Leave riders waiting" if hint[3] else "S    Free shunt    •    No riders")
			else: riders.append("Hold for a later train" if hint[3] else "Freight only")
		if drives and w.earns_shunt(o,line,seats.size() if boarded else 0,tracks,after): credit = true
		plan.append(line)
		tracks = after
	var tail: int = o.distance(forecast,pos)
	return {"spend":spend,"full":full,"town":town,"host":host,"plan":plan,"held":holds,"shared":left-tail,"left":tail,"shunts":shunts,"total":plan.size()+tail-shunts-(count_full(spend) if use_credits else 0),"riders":riders}

func credits(ui):
	if not alternatives: return
	var index := chosen
	var prefer_full := full_first
	use_credits = not use_credits
	compare(ui.s.council,route)
	chosen = index
	if prefer_full and can_toggle(): toggle(ui)
	else: ui.open("joint_service")

func credit_button(ui,row):
	var b = ui.button(row,"K    "+("Keep credits" if use_credits else "Plan with credits"),credits.bind(ui),ui.RED if use_credits else ui.GREEN)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = "Recalculate using saved and earned shunts. Only the K crew spends credits automatically."

func can_toggle() -> bool:
	if not alternatives: return false
	if chosen>=0: return offers[chosen].total!=alternatives[chosen].total
	for i in offers.size():
		if offers[i].total!=alternatives[i].total: return true
	return false

func toggle(ui):
	if not can_toggle(): return
	var swap := offers
	offers = alternatives
	alternatives = swap
	full_first = not full_first
	ui.open("joint_service")

func key(ui,code: int):
	var o = ui.s.council.outings
	if code==KEY_ESCAPE: back(ui)
	elif code==KEY_F: toggle(ui)
	elif code==KEY_K: credits(ui)
	elif code==KEY_T and o.host<0 and chosen<0: select(ui,-1 if route==o.Special.ID else o.Special.ID)
	elif chosen<0 and code in range(KEY_1,KEY_9+1):
		var cell := code-KEY_1
		var index := offers.find_custom(func(item): return 3*item.town+item.host==cell)
		if index>=0: inspect(ui,index)
	elif chosen>=0 and code==KEY_V: inspect(ui,chosen,not revealed)

func inspect(ui,index: int,show_plan := false):
	revealed = show_plan
	chosen = index
	ui.open("joint_service")

func accept(ui,pencil := false):
	var c = ui.s.council
	if not available(c) or chosen not in range(offers.size()): return
	var pick: Dictionary = offers[chosen]
	if c.winter.job<0 and not c.winter.begin(c,pick.town): return
	if c.outings.host<0: c.outings.begin(c,pick.host,route)
	if pencil:
		c.winter.plan = pick.plan.duplicate()
		c.winter.held = pick.held
	ui.game.store_progress()
	ui.open("winter")

func back(ui):
	if chosen>=0: inspect(ui,-1)
	else: ui.open("council")

func page(ui):
	var c = ui.s.council
	var w = c.winter
	var o = c.outings
	ui.sheet.add_theme_constant_override("separation",7)
	if chosen>=0:
		detail(ui,c,w,o)
		return
	ui.heading("Winter freight with spring passengers")
	if alternatives:
		var intro := "Full coaches first" if full_first else "Fewest trains first"
		if ordinary: intro += "    •    Difference from ordinary in parentheses"
		if can_toggle(): intro += "    •    ◆    F for another plan"
		ui.copy(intro).custom_minimum_size.x = 820
	elif c.plans.partner>=0:
		ui.copy(c.NAMES[c.plans.partner]+" crew moves freight in the yard when nobody boards its local. Totals include those savings.")
	else:
		ui.copy("Pick a pairing to review both jobs. Counts assume a shortest freight route and the fewest passenger rides, with no free shunts.")
	if o.host<0 and o.terminal(c)>=0:
		for choices in [o.routes(c)+([o.Meal.BASE+w.breakfast.gifts] if w.breakfast.gifts else [])+([o.Bay.ID] if o.Bay.available(c) else [])+([o.STORE] if c.shift.shop.owner>=0 else [])+([o.road_service(c)] if c.plans.links else [])+([o.PIONEER] if c.plans.pioneer>=0 else []),([o.Returns.route(c)] if c.feeders.max()>=0 else [])+o.ruby_towns(c)+[o.Pass.ID]+([o.relief_route(c)] if w.supplied else [])+([o.OVERLAND] if o.licensed(c) else [])]:
			if not choices: continue
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			for line in choices:
				var title: String = "Breakfast" if o.Meal.booked(line) else "Return bay" if line==o.Bay.ID else "Feeders" if o.Returns.BASE<line and line<o.Bay.ID else "Pioneer" if line==o.PIONEER else "Store stage" if line==o.STORE else "Relief coach" if o.is_relief(line) else o.road_name(line) if line in o.ROADS else o.Pass.title(c) if line==o.Pass.ID else "Ordinary coaches" if line<0 else "Extra coach    /    "+c.NAMES[line]
				if line in range(3): title = "Ruby    /    "+c.NAMES[line]
				elif line in range(3,6) and o.stage(c)>=0: title = c.NAMES[line]+" + stage to "+c.NAMES[o.stage(c)]
				var b = ui.button(row,title,select.bind(ui,line),ui.RED if route==line else ui.INK)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif o.host>=0:
		var service := " with ordinary coaches"
		if route in range(3): service = " with the ruby bench for "+c.NAMES[route]
		elif route in o.ROADS: service = " with the "+o.road_name(route).to_lower()
		elif route==o.Thanks.ID: service = " with the "+c.NAMES[o.lender]+" thank-you train"
		elif route>=o.Reunion.BASE: service = " with the reunion car"
		elif o.Meal.booked(route): service = " with the breakfast car"
		elif route==o.Bay.ID: service = " with the return bay"
		elif o.Returns.BASE<route and route<o.Bay.ID: service = " with feeder returns"
		elif route==o.Special.ID: service = " with "+o.Special.TITLES[o.special]
		elif route==o.PIONEER: service = " with the Pioneer coach"
		elif route==o.STORE: service = " with the store stage"
		elif o.is_relief(route): service = " with the "+c.NAMES[w.supplied.front()]+" relief coach"
		elif route==o.Pass.ID: service = " with the "+o.Pass.title(c)
		elif route>=3: service = (" with the stage meeting " if o.stage(c)>=0 else " with the extra coach on ")+c.NAMES[route]
		ui.copy("Continue "+o.EVENTS[o.host]+service+".")
	var grid := GridContainer.new()
	grid.columns = 4
	ui.sheet.add_child(grid)
	for title in ["Winter delivery"]+o.EVENTS:
		var heading = ui.label(grid,title,16,ui.INK,true)
		heading.custom_minimum_size.x = 204
		if title!="Winter delivery": heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fewest: int = offers.map(func(item): return item.total).min()
	for town in 3:
		var label: String = c.NAMES[town]+"\n"+w.TARGETS[town]
		ui.label(grid,label,16,ui.GREEN,true)
		for host in 3:
			var index := offers.find_custom(func(item): return item.town==town and item.host==host)
			if index<0:
				var state := "Delivered" if town in w.supplied else "Visited" if o.best[host] else "Busy"
				ui.label(grid,state,16,ui.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				continue
			var item: Dictionary = offers[index]
			var title := "%d trains\n%d shared"%[item.total,item.shared]
			title = str(3*town+host+1)+"   ·   "+title
			if alternatives:
				var diff := " (%+d)"%(item.total-ordinary[index]) if ordinary else ""
				var mark := "◆ " if alternatives[index].total!=item.total else ""
				title = mark+str(3*town+host+1)+"   ·   %d trains"%item.total+diff+"\n%d shared  •  %d full"%[item.shared,count_full(item.full)]
			elif item.shunts: title += "  •  %d yard"%item.shunts
			var b = ui.button(grid,title,inspect.bind(ui,index),ui.GREEN if item.total==fewest else ui.INK)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if alternatives:
		ui.copy("Totals include credits. Choose K in the yard to spend them on empty locals." if use_credits else "Green marks the fewest trains before credits. A full coach can earn a free shunt.")
	else:
		ui.copy("Green marks the fewest departures. The first host keeps a double local. The first two freight towns form a permanent express.")
	var controls := HBoxContainer.new()
	ui.sheet.add_child(controls)
	if o.host<0:
		var button = ui.button(controls,"T    "+o.Special.TITLES[o.Special.kind(c)],select.bind(ui,-1 if alternatives else o.Special.ID),ui.RED if alternatives else ui.GREEN)
		button.tooltip_text = o.Special.rule(o.Special.kind(c))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if alternatives: credit_button(ui,controls)
	if can_toggle(): mode(ui,controls)
	ui.button(controls,"Back to council",back.bind(ui),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

static func count_full(mask: int) -> int:
	var count := 0
	while mask:
		mask &= mask-1
		count += 1
	return count

func mode(ui,row):
	var b = ui.button(row,"F    "+("Prefer fewer trains" if full_first else "Prefer full coaches"),toggle.bind(ui),ui.GREEN)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = "Both plans keep the shortest freight route and the best remaining passenger time."

func detail(ui,c,w,o):
	var pick: Dictionary = offers[chosen]
	if alternatives: ui.sheet.add_theme_constant_override("separation",3)
	ui.heading(w.TARGETS[pick.town]+"    /    "+o.EVENTS[pick.host])
	if use_credits and pick.spend:
		ui.copy("%d trains total    •    %d shared    •    %d more after freight. K in the yard spends %d credit%s."%[pick.total,pick.shared,pick.left,count_full(pick.spend),"" if count_full(pick.spend)==1 else "s"])
	elif pick.shunts:
		ui.copy("%d trains in all    •    %d shared    •    %d more after freight. On the winter board, J handles %d moves in the yard."%[pick.total,pick.shared,pick.left,pick.shunts])
	else:
		ui.copy("Aim for %d departures in all. Share %d of the %d freight runs with passengers, then finish the outing in %d more trains."%[pick.total,pick.shared,pick.plan.size(),pick.left])
	if revealed:
		var grid := GridContainer.new()
		grid.columns = 3
		ui.sheet.add_child(grid)
		for i in pick.plan.size():
			ui.label(grid,"%02d"%(i+1),16,ui.RED,true).custom_minimum_size.x = 44
			ui.label(grid,c.NAMES[pick.plan[i]],16,ui.INK,true).custom_minimum_size.x = 186
			ui.label(grid,("★  " if pick.full&(1<<i) else "")+pick.riders[i],16,ui.GREEN).custom_minimum_size.x = 480
	else:
		ui.label(ui.sheet,"Freight    /    "+c.NAMES[pick.town],18,ui.GREEN,true)
		ui.copy(["Get the fence posts to Red Bluff before the first drift.","Help Inés fill the school pantry for winter.","Take lamps and costumes to Silver Bend. The concert pays for coal at the clinic."][pick.town])
		ui.label(ui.sheet,"Passengers    /    "+c.NAMES[pick.host],18,ui.GREEN,true)
		ui.copy("Carry nine parties to two stops each. Try holding riders for a later train if the next pickup would cost a gold ticket.")
	if w.supplied.size()==1:
		ui.copy("This delivery makes "+c.NAMES[c.orders.corridor(c,pick.town,w.supplied.front())]+" your $8 express.")
	elif not w.supplied:
		ui.copy(c.NAMES[pick.town]+" will lend its relief coach for future outings and anchor your $8 express.")
	if o.sponsor<0: ui.copy(c.NAMES[pick.host]+" will keep a double local and send autumn mail from the depot.")
	if route in range(3): ui.copy("Two places for "+c.NAMES[route]+" on both through lines and the local.")
	elif route in o.ROADS: ui.copy(o.relay_rule(c,route))
	elif o.Meal.booked(route) or route in [o.PIONEER,o.STORE,o.Bay.ID]: ui.copy(o.coach_rule(c,route))
	elif o.is_relief(route): ui.copy(o.relief_rule(c,route))
	elif route==o.Special.ID:
		ui.copy(o.Special.rule(o.Special.kind(c))).custom_minimum_size.x = 805
		var other: Dictionary = alternatives[chosen]
		var text := "%d full coach%s"%[count_full(pick.full),"" if count_full(pick.full)==1 else "es"]
		if use_credits: text += "    •    Credits included"
		elif pick.spend: text += "    •    %d departures with S"%(pick.total-count_full(pick.spend))
		if can_toggle(): text += "    /    F to try %d trains, %d full"%[other.total,count_full(other.full)]
		ui.label(ui.sheet,text,17,ui.GREEN,true)
		ui.copy("★    A full coach earns a free shunt if none is saved and winter work remains. Use S on a local.").custom_minimum_size.x = 805
	elif route==o.Pass.ID: ui.copy(o.Pass.rule(c))
	elif route==o.Thanks.ID: ui.copy(o.Thanks.rule(c,o.host,o.lender))
	elif route>=o.Reunion.BASE: ui.copy(o.Reunion.RULE)
	elif o.Returns.BASE<route and route<o.Bay.ID: ui.copy(o.Returns.rule(c,route))
	elif route>=3 and o.stage(c)>=0: ui.copy(c.NAMES[route]+" meets the stage to "+c.NAMES[o.stage(c)]+" at "+c.NAMES[o.terminal(c)]+".")
	elif route>=0: ui.copy("Extra coach on "+c.NAMES[route]+" for this outing.")
	if revealed:
		ui.copy("Save this plan at the sidings. You can edit it before departure.")
		ui.button(ui.sheet,"Use this timetable",accept.bind(ui,true),ui.RED)
	else:
		var tools := HBoxContainer.new()
		ui.sheet.add_child(tools)
		ui.button(tools,"Plan it myself",accept.bind(ui),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(tools,"Show timetable    V",inspect.bind(ui,chosen,true),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	if alternatives: credit_button(ui,footer)
	if can_toggle(): mode(ui,footer)
	ui.button(footer,"Back to pairings",back.bind(ui),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
