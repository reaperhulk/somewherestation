extends RefCounted

# The comparison needs paid train counts only. All offers on the sheet
# share the same tracks, express pair and tariff. Cache wagon moves once
# for this sheet, then explore each crew's legal pulls separately.
const Guide = preload("res://engine_route.gd")
# Five low bits encode the engine, clock and loading crew credits.
const STRIDE := 32
var bounds := Guide.new()
var yard
var outside := -1
var ids := {}
var states := []
var solves := {}

class Position:
	var tracks: Array
	var ordinary: int
	var minimum: int
	var moves := []
	var pulls := [null,null,null]

func prepare(c):
	yard = c.winter
	yard.tariff(c.plans.partner)
	if yard.supplied.size()==2: outside = 3-yard.supplied[0]-yard.supplied[1]

func position(at: Array) -> int:
	if ids.has(at): return ids[at]
	var index := states.size()
	var state := Position.new()
	state.tracks = at
	state.minimum = bounds.lower_bound(yard,at,outside)
	state.ordinary = bounds.base_cost(yard,at)/yard.TRAIN
	ids[at] = index
	states.append(state)
	return index

func trains(c) -> int:
	var first := position(yard.tracks)
	var available: int = yard.free_pulls(c)
	var stops: int = yard.engine_stops(c.built)
	var key := Vector4i(first,available,stops if available&Guide.LOAN else 0,yard.loading_stops if available&Guide.STAR else 0)
	if not solves.has(key): solves[key] = search(first,available,stops,c.plans.host)
	return solves[key]

func search(first: int,available: int,stops: int,host: int) -> int:
	var start: Position = states[first]
	var best := start.ordinary
	if not available or best==start.minimum: return best
	# Explore every free move before paying for the next departure.
	# A later visit with identical credits can never cost fewer trains.
	var layer := [first*STRIDE+available]
	var seen := {}
	for paid in best:
		var next := []
		var index := 0
		while index<layer.size():
			var code: int = layer[index]
			index += 1
			if seen.has(code): continue
			seen[code] = true
			var left := code%STRIDE
			var state: Position = states[code/STRIDE]
			best = mini(best,paid+state.ordinary)
			if best==start.minimum: return best
			if not left or paid+state.minimum>=best: continue
			for town in 3:
				var token: int = yard.pull_source(left,stops,town,host)
				if not left&token: continue
				if state.pulls[town]==null:
					var pulls := []
					for slot in range(1,yard.sizes[town]):
						var after: Array = yard.front(state.tracks,town,slot)
						if after: pulls.append(position(after))
					state.pulls[town] = pulls
				for dest in state.pulls[town]: layer.append(dest*STRIDE+left-token)
			if paid+1>=best and yard.siding<0: continue
			if not state.moves:
				for line in 6: state.moves.append(position(yard.step(state.tracks,line)))
			for line in 6:
				var target: int = state.moves[line]*STRIDE+left
				if line==yard.siding: layer.append(target)
				elif paid+1<best: next.append(target)
		if not next or paid+1>=best: break
		layer = next
	return best
