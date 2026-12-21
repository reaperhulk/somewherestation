extends RefCounted

# Replay legal pours on load. Keep short reversals so undo always
# restores the previous pour. Only compact old loops on long sessions.
const SIZE := [8,5,3]
var levels := [8,0,0]
var trail := []
var planted := 0
var harvest := 0
var packing := []

static func pour(v: Array, a: int, b: int) -> Array:
	if a==b or not v[a] or v[b]==SIZE[b]: return []
	var n: int = mini(v[a],SIZE[b]-v[b])
	var result := v.duplicate()
	result[a] -= n
	result[b] += n
	return result

func move(a: int,b: int) -> bool:
	if planted: return false
	var after := pour(levels,a,b)
	if not after: return false
	trail.append(levels)
	if trail.size()>64:
		# There are only 16 reachable states, hence a repeat in the first 17.
		for i in range(1,17):
			var earlier := trail.find(trail[i])
			if earlier<i:
				trail = trail.slice(0,earlier)+trail.slice(i)
				break
	levels = after
	return true

func undo():
	if not planted and trail: levels = trail.pop_back()

func crop() -> int:
	if levels[0]!=4: return 0
	return 1 if levels[2]==0 else 2

# Shortest next pour from any legal state, including wrong turns.
func hint() -> int:
	var queue := [[levels,-1]]
	var seen := {levels:true}
	for step in queue:
		for a in 3:
			for b in 3:
				var after := pour(step[0],a,b)
				if not after or seen.has(after): continue
				var first: int = a*3+b if step[1]<0 else step[1]
				if after[0]==4: return first
				queue.append([after,first])
				seen[after] = true
	return -1

func record() -> Array:
	return trail+[levels,planted]

func restore(data: Variant):
	if not data is Array or data.size()<2 or data.size()>66: return
	var previous := []
	for i in data.size()-1:
		var v = data[i]
		if not v is Array or v.size()!=3: return
		for j in 3:
			if not v[j] is int or v[j]<0 or v[j]>SIZE[j]: return
		if not i:
			if v!=[8,0,0]: return
		else:
			var valid := false
			for a in 3:
				for b in 3:
					if pour(previous,a,b)==v: valid = true
			if not valid: return
		previous = v
	levels = previous
	trail = data.slice(0,data.size()-2)
	if data.back() is int and data.back()==crop(): planted = crop()
