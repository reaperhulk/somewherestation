extends RefCounted

# A tilt rolls all three peaches as far as the dividers allow.
# A ring counts only at rest. It doesn't lock a peach in place.
const BARS := [[4,8,11,21,24],[4,11,12,23,26]]
const START := [[2,12,26],[2,9,18]]
const GOAL := [[3,17,20],[3,17,19]]
const STEP := [-1,-9,9,1]
const ARROWS := ["Left","Up","Down","Right"]
var layout := 0
var fruit := []
var history := []

func _init(crop: int):
	layout = crop-1
	fruit = START[layout].duplicate()

func slide(state: Array, d: int) -> Array:
	var result := state.duplicate()
	var order := [0,1,2]
	order.sort_custom(func(a,b): return state[a]*d>state[b]*d)
	for i in order:
		var cell: int = state[i]
		while true:
			var next := cell+d
			if next<0 or next>=27 or (absi(d)==1 and next/9!=cell/9): break
			if next in BARS[layout] or next in result: break
			cell = next
		result[i] = cell
	return result

func tilt(key: int) -> bool:
	var next := slide(fruit,STEP[key])
	if next==fruit: return false
	history.append(fruit)
	fruit = next
	return true

func count() -> int:
	var n := 0
	for cell in fruit:
		if cell in GOAL[layout]: n += 1
	return n

func resume(saved: Variant):
	if not saved is Array or saved.size()!=3: return
	for n in saved:
		if not n is int or n<0 or n>=27: return
	var target: Array = saved.duplicate()
	target.sort()
	if target!=GOAL[layout] and search(target)>=0: fruit = saved.duplicate()

func hint() -> int:
	return search(GOAL[layout])

func search(target: Array) -> int:
	var queue := [[fruit,-1]]
	var seen := {}
	for item in queue:
		var state: Array = item[0].duplicate()
		state.sort()
		if state==target: return item[1]
		if seen.has(state): continue
		seen[state] = true
		for i in 4:
			queue.append([slide(state,STEP[i]),i if item[1]<0 else item[1]])
	return -1
