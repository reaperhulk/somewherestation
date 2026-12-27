extends SceneTree

const Council = preload("res://valley_council.gd")
const Loans = preload("res://tour_loans.gd")
const Routes = preload("res://tour_routes.gd")

const Guide = preload("res://engine_route.gd")
var checked := 0
var totals := [0,0,0]

# Compare the cost-only projection with complete executable itineraries.
# Timings are diagnostic. Correctness never depends on runner speed.
func measure(c):
	var book := Loans.new()
	var cache := {}
	var planner := Routes.new()
	var now := Time.get_ticks_usec()
	book.compare(c,planner,cache)
	totals[0] += Time.get_ticks_usec()-now
	now = Time.get_ticks_usec()
	var again := Loans.new()
	again.compare(c,planner,cache)
	totals[1] += Time.get_ticks_usec()-now
	assert(again.forecast==book.forecast)
	now = Time.get_ticks_usec()
	var w = c.winter
	w.prepare(c)
	for town in 3: w.trade_stops[town] = c.orders.engine_sidings(c,town)
	var seen := {}
	for offer in book.offers:
		if seen.has(offer.key): continue
		seen[offer.key] = true
		w.reach = offer.stops
		w.loading_stops = offer.loaders
		for town in book.destinations:
			w.job = town
			w.tracks = w.initial(c,town)
			var full := Guide.new()
			full.find(c)
			assert(book.forecast[offer.key][town]==full.trains)
			checked += 1
	w.job = -1
	totals[2] += Time.get_ticks_usec()-now

func _initialize():
	for sites in [[1,1,0,2,2,0,1,2,0],[1,2,0,2,2,0,2,1,0]]:
		var c = Council.new()
		c.home = 0
		c.built = sites
		c.first.seals = 5
		c.orders.sent = [[1,2],[0,2],[1,1]]
		c.orders.returns = [0,1,0]
		c.tour.linked = [2,2,2]
		c.tour.prepare(c)
		for stage in [[],[0],[0,1]]:
			c.winter.supplied = stage
			for partner in [-1,1]:
				c.plans.partner = partner
				c.plans.host = 2 if partner>=0 else -1
				measure(c)
	print(checked," train counts matched. Total microseconds [compare, repin, full itineraries] ",totals)
	assert(checked>100)
	print("Yard profile tests passed")
	quit()
