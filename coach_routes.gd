extends RefCounted

# A search node holds two 2-bit station numbers and three 3-bit ticket
# indices. The second station stays zero on single-coach evenings.
const LIMIT := 1<<13
var queue := PackedInt32Array()
var previous := PackedInt32Array()
var action := PackedByteArray()
var groups := []
var context := []
var hints := {}

func _init():
	# For each seat count and waiting group, precompute the increments
	# for each legal rotation in LastCoach.add_choices order. Zero is
	# the empty movement, which is legal only when nobody can board.
	for seats in 4:
		for mask in 8:
			var riders := []
			for i in 3:
				if mask&(1<<i): riders.append(1<<(4+i*3))
			var options := PackedInt32Array()
			for offset in (riders.size() if riders.size()>seats else 1):
				var increment := 0
				for n in mini(seats,riders.size()):
					increment += riders[(offset+n)%riders.size()]
				options.append(increment)
			groups.append(options)

func solve(c,w,start: Array) -> Array:
	var pair: Array = c.winter.supplied.slice(0,2)
	var rules := [w.job,w.fleet,pair,w.shuttle.route if w.fleet>=3 else [],c.built.count(0),c.built.count(1),c.built.count(2)]
	if rules!=context:
		hints.clear()
		context = rules
	var bus: bool = w.fleet>=3
	var special: bool = w.job>=w.works.FIRST
	var double: bool = start.size()==5 and not bus and not special
	var first: int = start[0]|(start[4]<<2 if double or bus or special else 0)|(start[1]<<4)|(start[2]<<7)|(start[3]<<10)
	if hints.has(first): return hints[first]
	var paths: Array = w.ROUTES[w.job]
	var goal := 0
	var tickets := PackedInt32Array()
	tickets.resize(24)
	tickets.fill(-1)
	for i in 3:
		var path: Array = paths[i]
		assert(path.size()<=8)
		goal |= (path.size()-1)<<(4+i*3)
		for j in path.size()-1: tickets[8*i+j] = 4*path[j]+path[j+1]
	if first&~15==goal: return [0,-1]
	# Seat counts depend on the network, not on the queue or the path.
	var capacity := PackedByteArray()
	var bench := PackedByteArray()
	if special:
		for phase in 3:
			for edge in 16:
				capacity.append(24 if w.works.carries(w.job,phase,edge/4,edge%4) else 8)
				bench.append(w.works.advance(w.job,phase,edge/4,edge%4)<<2)
	else:
		for edge in 16: capacity.append(8*w.seats(c,edge/4,edge%4))
	var loan: int = 8*w.relief_seats(c) if double else 0
	# Only two possible directions and eight passenger groups. Resolve
	# the stops and seat priority once, outside the search loop.
	var ways := 2 if w.fleet>=6 else 1
	var next_stop := PackedByteArray()
	var seated := PackedByteArray()
	if bus:
		next_stop.resize(8)
		for town in w.shuttle.route:
			for direction in ways: next_stop[4*direction+town] = w.shuttle.other(town,direction==1)
		for mask in 8: seated.append(w.shuttle.pick(mask))
	if queue.is_empty():
		queue.resize(LIMIT)
		previous.resize(LIMIT)
		action.resize(LIMIT)
	previous.fill(-1)
	previous[first] = first
	queue[0] = first
	var head := 0
	var tail := 1
	while head<tail:
		var node := queue[head]
		head += 1
		var a := tickets[(node>>4)&7]
		var b := tickets[8+((node>>7)&7)]
		var d := tickets[16+(node>>10)]
		var original := node
		for direction in ways:
			node = original
			var boarded := 0
			if bus:
				var from := (node>>2)&3
				var end := next_stop[4*direction+from]
				var run := 4*from+end
				boarded = seated[int(a==run)+2*int(b==run)+4*int(d==run)]
				var ride: PackedInt32Array = groups[24+boarded]
				node = ((node&~12)|(end<<2))+ride[0]
			for coach in (2 if double else 1):
				var shift := coach*2
				var origin := (node>>shift)&3
				var parked := node&~(3<<shift)
				for to in 4:
					if to==origin: continue
					var edge := 4*origin+to
					var mask := int(a==edge)+2*int(b==edge)+4*int(d==edge)
					mask &= ~boarded
					if special: edge += ((node>>2)&3)*16
					var moves: PackedInt32Array = groups[(loan if coach else capacity[edge])+mask]
					var moved := parked|(to<<shift)
					if special: moved = (moved&~12)|bench[edge]
					for offset in moves.size():
						var after := moved+moves[offset]
						if previous[after]>=0: continue
						previous[after] = queue[head-1]
						action[after] = to+4*offset+16*coach+32*direction
						if after&~15==goal:
							remember(first,after)
							return hints[first]
						queue[tail] = after
						tail += 1
	return []

# Every suffix of a shortest path is itself shortest. Keep only the
# chosen paths so repeated hints and the next leg need no new search.
func remember(first: int,last: int):
	var distance := 0
	while last!=first:
		distance += 1
		var prior := previous[last]
		hints[prior] = [distance,action[last]]
		last = prior
