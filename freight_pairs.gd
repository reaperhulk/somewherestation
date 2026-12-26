extends RefCounted

# The tour changes whenever a workplace opens or an order is delivered.
# Rebuild these notes only when the player opens a book or the case.
const Loads = preload("res://tour_loads.gd")

static func reachable(t) -> Dictionary:
	var planner = Loads.new()
	var found := {}
	for charter in [false,true]:
		t.select_schedule(charter)
		planner.prepare(t)
		for i in 9:
			var call: Array = t.queues[1][i]
			var key: int = call[1]*6+call[2]
			if found.has(key) or not t.meetings.has(key): continue
			var trip: Array = planner.route(1<<i,0,false)
			if trip: found[key] = ("Charter " if charter else "Tour ")+str(trip[0].size())
	return found

static func next_load(c,origin: int,other: int,guest: bool,sites: Array,pending: bool,cache: Dictionary,rank: int) -> Dictionary:
	var loader := other if guest else origin
	var third := 3-origin-other
	var key := origin*6+rank
	for source in [third,loader]:
		var index: int = c.orders.sent[source].size()+int(pending and source==origin)
		if index>=sites.slice(0,8).count(source): continue
		var recipient: int = loader if source==third else third
		var route: int = source*3+recipient
		if not cache.has(route):
			var t = c.orders.preview(c,origin,other,guest,source,recipient) if pending else c.orders.preview(c,source,recipient,false)
			cache[route] = reachable(t)
		if cache[route].has(key):
			var cargo: String = c.orders.shipment(source,index)+" → "+c.NAMES[recipient]
			var reward: String = c.NAMES[loader]+" crew    •    "+cache[route][key]
			return {"key":key,"rank":index,"source":source,"recipient":recipient,"cargo":cargo,"reward":reward,"site":c.WORKS[source][index],"ready":index<c.built.count(source)}
	return {}

static func notes(c) -> Dictionary:
	if c.built.size()>=9 or not c.first.seals or not c.orders.sent.any(func(row): return row.size()>0): return {}
	var v = preload("res://works_plan.gd").new().projected(c)
	var ready := reachable(v.tour)
	var result := {}
	var cache := {}
	for key in v.tour.meetings:
		var origin: int = key/6
		var rank: int = key%6
		var other: int = c.orders.sent[origin][rank]
		var guest := bool(c.orders.returns[origin]&(1<<rank))
		if ready.has(key):
			result[key] = {"met":c.NAMES[other if guest else origin]+" crew    •    "+ready[key]}
		else:
			var pair := next_load(c,origin,other,guest,v.built,false,cache,rank)
			if pair: result[key] = pair
	return result

static func cue(pair: Dictionary) -> String:
	return ("Send " if pair.ready else "Open "+pair.site+" for ")+pair.cargo

static func follow(ui,pair: Dictionary):
	if pair.ready:
		ui.s.council.orders.offer(ui,pair.source)
	else:
		var planner = ui.chapter.board.planner
		planner.prepare(ui)
		planner.paired_load = pair
		ui.open("works_plan")

static func check_draft(v,pair: Dictionary) -> String:
	var town: int = pair.source
	var title: String = "★ "+v.NAMES[town]+"    /    "+pair.site+"    •    "+pair.cargo
	if v.built.slice(0,8).count(town)<=pair.rank: return title+"    /    Missing before the ninth work"
	# Only the order preview gets the new consignment. The summary and
	# the live railway still quote the trains for orders actually sent.
	var t = v.tour.get_script().new()
	t.linked = v.tour.linked.duplicate()
	t.linked[town] += 1
	v.orders.sent[town].append(pair.recipient)
	t.prepare(v)
	v.orders.sent[town].pop_back()
	var trips := reachable(t)
	return title+"    /    "+trips.get(pair.key,"No meeting with this plan")
