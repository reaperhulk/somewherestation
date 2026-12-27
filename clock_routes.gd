extends RefCounted

const Orders := [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
const Guide = preload("res://engine_route.gd")
var hosts := []
var routes := {}
var graphs := {}
var model
var pending := []

func prepare(c):
	if c.built.size()==9:
		model = c.get_script().new()
		model.home = c.home
		model.orders.sent = c.orders.sent.duplicate(true)
		model.tour.linked = c.tour.linked.duplicate()
		model.tour.relay_stops = c.tour.relay_stops
		model.built = c.built.duplicate()
		model.plans.partner = c.plans.partner
	else: model = preload("res://works_plan.gd").new().projected(c)
	var partner: int = c.plans.partner
	hosts = [-1,(partner+1)%3,(partner+2)%3]
	for length in range(1,4):
		for order in Orders:
			var prefix: Array = order.slice(0,length)
			if prefix not in pending: pending.append(prefix)

# Work only on the private projection. The first two jobs use single
# exchanges. The last job's graph depends on the two express towns.
func solve(cancel: Semaphore):
	while pending and not cancel.try_wait(): solve_next()

func solve_next():
	var prefix: Array = pending.pop_front()
	var job: int = prefix.back()
	var stage := prefix.size()-1
	var graph := stage if stage<2 else 2+job
	if not graphs.has(graph):
		var yard = model.winter.get_script().new()
		yard.supplied = prefix.slice(0,stage)
		yard.prepare(model)
		yard.tariff(model.plans.partner)
		graphs[graph] = yard
	var w = graphs[graph]
	model.winter = w
	w.job = job
	w.supplied = prefix.slice(0,stage)
	w.tracks = w.initial(model,job)
	var options := []
	for town in hosts:
		model.plans.host = town
		var guide := Guide.new()
		guide.find(model)
		options.append([guide.trains,guide.route])
	routes[prefix] = [w.tracks,options,graph]

func job_at(order: int,stage: int) -> Array:
	return routes[Orders[order].slice(0,stage+1)]

func total(order: int,choice: int) -> int:
	var trains := 0
	for stage in 3: trains += job_at(order,stage)[1][choice][0]
	return trains

static func next(yard,tracks: Array,move: int) -> Array:
	if move<Guide.PULL: return yard.step(tracks,move%Guide.SHUNT)
	var index := move-Guide.PULL
	var town: int = yard.goal[index]
	return yard.front(tracks,town,index-yard.offsets[town])
