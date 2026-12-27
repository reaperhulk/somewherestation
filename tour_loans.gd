extends RefCounted

# A through line always has the first workplace at one end. The other
# endpoint fits in three bits above the three autumn mail connections.
const Guide = preload("res://engine_route.gd")
var offers := []
var destinations := []
var focus := 0
var spent := 0
var start := 0
var forecast := {}

func compare(c,planner):
	var t = c.tour
	var prefix: Array = t.cursor
	var stars: int = t.freight_stars
	var earned: int = t.relay_stops
	for line in t.plan:
		stars |= t.star_at(prefix,line)
		var stop: int = t.relay_stop(prefix,line)
		if stop>=0: earned |= 1<<stop
		prefix = t.advance(prefix,line)
	spent = t.plan.size()+t.runs.size()
	start = spent+t.remaining(prefix)
	var paths: Dictionary = planner.routes(t,prefix,{},true)
	var by_relay := {}
	for mask in paths:
		var mail: int = planner.known|(mask&7)
		if (mail&planner.wanted)!=planner.wanted: continue
		var links: int = earned|(mask>>3)
		var stops: int = 1<<c.winter.engine_home(c.built)
		if links: stops |= links|(1<<c.built[0])
		var trip: Array = paths[mask]
		var score := [trip.size(),-int(bool(mail&1))-int(bool(mail&2))-int(bool(mail&4))]
		# A town may already own the engine. Relaying to it can still
		# add a new spring train even with identical winter coverage.
		if by_relay.has(links) and by_relay[links].score<=score: continue
		var pos := prefix
		var projected := stars
		for line in trip:
			projected |= t.star_at(pos,line)
			pos = t.advance(pos,line)
		var loaders: int = t.loading_stops(projected)
		by_relay[links] = {"loaders":loaders,"key":stops|(loaders<<3),"stops":stops,"links":links,"mail":mail,"path":trip,"score":score}
	offers = by_relay.values()
	offers.sort_custom(func(a,b): return [a.score,a.stops]<[b.score,b.stops])
	price(c)

func price(c):
	var live = c.winter
	destinations.clear()
	forecast.clear()
	for town in 3:
		if town not in live.supplied and live.job in [-1,town]: destinations.append(town)
	focus = destinations[0]
	# Use a private graph. The pending winter timetable, the clock and
	# numbered wagons must be untouched when comparing charter finishes.
	var model = c.get_script().new()
	model.home = c.home
	model.built = c.built.duplicate()
	model.plans.partner = c.plans.partner
	model.plans.host = c.plans.host
	var w = model.winter
	w.supplied = live.supplied.duplicate()
	w.prepare(model)
	for town in 3: w.trade_stops[town] = c.orders.engine_sidings(c,town)
	if live.job>=0:
		w.engine_used = live.engine_used
		w.clock_used = live.clock_used
		w.star_used = live.star_used
	for offer in offers:
		if forecast.has(offer.key): continue
		w.reach = offer.stops
		w.loading_stops = offer.loaders
		var totals := [-1,-1,-1]
		for town in destinations:
			w.job = town
			w.tracks = live.tracks.duplicate() if live.job>=0 else w.initial(model,town)
			var guide = Guide.new()
			guide.find(model)
			totals[town] = guide.trains
		forecast[offer.key] = totals

func total(offer) -> int:
	return spent+offer.path.size()+forecast[offer.key][focus]

func key(ui,code: Key):
	if code in [KEY_ESCAPE,KEY_W]:
		ui.chapter.board.dispatch_map.loans = null
		ui.open("tour_routes")
	elif code in [KEY_A,KEY_S,KEY_D]:
		var town := [KEY_A,KEY_S,KEY_D].find(code)
		if town not in destinations: return
		focus = town
		ui.open("tour_routes")
	elif code in range(KEY_1,KEY_1+offers.size()):
		ui.s.council.tour.plan.append_array(offers[code-KEY_1].path)
		ui.game.store_progress()
		ui.chapter.board.dispatch_map.loans = null
		ui.open("council")

func page(ui,planner):
	var c = ui.s.council
	var w = c.winter
	var t = c.tour
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Winter engine    /    "+w.TARGETS[focus])
	var note := "Choose a delivery to compare with your tour." if w.job<0 else "From today’s sidings, before planned moves."
	var used: bool = w.job>=0 and w.engine_used
	if used: note += " Free pull already used."
	ui.copy(note+" Counts available clock and partner help. Excludes workshop moves and gold shunts.").custom_minimum_size.x = 820
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	for town in destinations:
		var code: Key = [KEY_A,KEY_S,KEY_D][town]
		var b = ui.button(row,["A","S","D"][town]+"    "+w.TARGETS[town],key.bind(ui,code),ui.RED if town==focus else ui.INK)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var best := 1000
	for offer in offers: best = mini(best,total(offer))
	var heading := "Fastest tour    %d trains"%start
	if t.charter: heading += "    •    Bonus on "+c.NAMES[t.route(c)]
	if planner.wanted: heading += "    •    Pinned mail    "+t.post_names(planner.wanted)
	ui.label(ui.sheet,heading,17,ui.GREEN,true)
	for i in offers.size():
		var offer: Dictionary = offers[i]
		var names := []
		for town in 3:
			if (offer.stops | c.orders.engine_sidings(c,focus))&(1<<town): names.append(c.NAMES[town])
		var title := "%d    %s    "%[i+1,"Engine serves" if used else "Free pull at"]+" / ".join(names)
		var n: int = spent+offer.path.size()
		var cost := total(offer)
		var mail: String = t.post_names(offer.mail) if offer.mail else "none"
		title += "    •    Mail    "+mail
		var bonus := maxi(18-n,t.premium() if t.charter else t.bonus())
		title += "\n%d tour  +  %d freight  =  %d trains    •    +$%d per booking"%[n,cost-n,cost,bonus]
		if cost==best: title += "    ★"
		if not w.supplied:
			var trains := []
			var links: int = c.outings.relief_links(c,focus,offer.links)
			for other in 3:
				if links&(1<<other): trains.append(c.NAMES[c.orders.corridor(c,focus,other)])
			title += "\n"+preload("res://town_stories.gd").TITLES[focus]+"    •    "+(" or ".join(trains) if trains else "No homecoming here")
		var b = ui.button(ui.sheet,title,key.bind(ui,KEY_1+i),ui.GREEN if cost==best else ui.INK)
		b.tooltip_text = " → ".join(offer.path.map(func(line): return c.NAMES[line]))
		if offer.loaders and not w.star_used: b.tooltip_text += "\n★ One loading crew pull at "+w.stop_names(c,offer.loaders)
	var reminder := "Run relays to share one free pull per delivery." if not used else "New stops apply to future deliveries."
	ui.copy("★ Fewest combined trains. Pick a row to plan only the tour. "+reminder)
	ui.button(ui.sheet,"Esc    Back to mail connections",key.bind(ui,KEY_ESCAPE),ui.INK)
