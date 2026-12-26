extends RefCounted

# Compare many guest lists on one outing. Riders only inspect the three
# parties at the front, and a completed party can never ride again.
var legs := {}
var lengths := {}
var current := []
var remaining := []
var positions := []

func _init():
	for i in 343:
		var pos := [i/49,(i/7)%7,i%7]
		positions.append(pos)
		var now := 0
		var later := 0
		for row in 3:
			var first: int = pos[row]/2
			for party in range(first,3):
				var bit := 1<<(3*row+party)
				if party==first and pos[row]%2: now |= bit
				later |= bit
		current.append(now)
		remaining.append(later)

func distance(c,o,index: int,bits: int) -> int:
	if index==342: return 0
	var key: int = (index<<9)|(bits&remaining[index])
	if lengths.has(key): return lengths[key]
	var front: int = (index<<9)|(bits&current[index])
	if not legs.has(front):
		var next := []
		var pos: Array = positions[index]
		for line in [3,4,5,0,1,2]:
			var seats: Array = o.riders(c,pos,line)
			if not seats: continue
			var dest := index
			for row in seats: dest += [49,7,1][row]
			if dest not in next: next.append(dest)
		legs[front] = next
	var n := 19
	for dest in legs[front]:
		n = mini(n,1+distance(c,o,dest,bits))
	lengths[key] = n
	return n

func compare(c,lists: Array) -> Dictionary:
	var sample = c.outings.get_script().new()
	sample.sponsor = c.outings.sponsor if c.outings.sponsor>=0 else c.outings.host
	var results := {}
	for mask in lists: results[mask] = []
	for host in 3:
		sample.prepare(c,host)
		legs.clear()
		lengths.clear()
		for mask in lists:
			sample.charter = sample.Reunion.BASE+mask
			results[mask].append(distance(c,sample,0,mask) if mask else sample.target)
	return results
