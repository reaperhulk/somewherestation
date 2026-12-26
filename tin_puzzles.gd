extends RefCounted

const GOAL := [0,1,2,3,4,5]
const STARTS := [[3,0,2,1,4,5],[2,0,3,5,1,4],[4,2,1,3,0,5],[3,5,4,1,2,0],[0,2,1,5,4,3],[0,2,1,3,5,4]]
const COUNT := 7
var level := 0
var moves := []
var records := [[],[],[],[],[],[],[]]
var board := []
var rules := []
var distances := {}
var hints := {}
var starts := []

# Each rule lists the old slot read by each new slot. Work backwards
# once from the sorted case, since the two ratchets only turn one way.
func prepare(order: Array):
	if rules and rules[2][3]==order[0]: return
	var pair := GOAL.duplicate()
	pair[3] = order[0]
	pair[order[0]] = 3
	rules = [[1,2,0,3,4,5],[0,1,2,5,3,4],pair,[3+order.find(0),3+order.find(1),3+order.find(2)]+order]
	starts = [step(step(GOAL,2),0)]+STARTS
	distances = {GOAL:0}
	hints.clear()
	var queue := [GOAL]
	var cursor := 0
	while cursor<queue.size():
		var at: Array = queue[cursor]
		cursor += 1
		for i in 4:
			var previous := GOAL.duplicate()
			for n in 6: previous[rules[i][n]] = at[n]
			if distances.has(previous): continue
			distances[previous] = distances[at]+1
			hints[previous] = i
			queue.append(previous)
	board = replay(level,moves)

func step(at: Array,action: int) -> Array:
	var next := []
	for index in rules[action]: next.append(at[index])
	return next

func replay(stage: int,path: Array) -> Array:
	var at: Array = starts[stage]
	for action in path:
		if at==GOAL or not action is int or action not in range(4): return []
		at = step(at,action)
	return at

func play(action: int):
	if board==GOAL: return
	moves.append(action)
	board = step(board,action)
	if board==GOAL and (not records[level] or moves.size()<records[level].size()):
		records[level] = moves.duplicate()

func mark(stage: int) -> int:
	if not records[stage]: return 0
	return 2 if records[stage].size()==distances[starts[stage]] else 1

func pack() -> Array:
	return [level,moves,records] if rules and (level or moves or records.any(func(r): return not r.is_empty())) else []

func restore(order: Array,data):
	if not data is Array or data.size()!=3 or not data[0] is int or data[0] not in range(COUNT): return
	if not data[2] is Array or data[2].size()!=COUNT: return
	prepare(order)
	for i in COUNT:
		var record = data[2][i]
		if record is Array and replay(i,record)==GOAL: records[i] = record.duplicate()
	level = data[0]
	if data[1] is Array and replay(level,data[1]):
		moves = data[1].duplicate()
	board = replay(level,moves)
