extends RefCounted

# Strings run from the buffer stop to the switch. Cars for a town are
# interchangeable. Every move reverses, so one search from the sorted
# yard gives a shortest hint for every arrangement of the six cars.
const TOWNS := "RCS"
const GOAL := ["RR","CC","SS"]
const LISTS := [
	["RS","CC","SR"],["RSR","CCS",""],["RS","C","SCR"],
	["RSC","R","SC"],["","RSR","SCC"],["CC","RSR","S"],
	["CR","R","SCS"],["S","RC","CSR"],["","RSC","RCS"]
]
const TITLES := ["The first bell","A quiet siding","A long crate","School train","The orchard run","Band night","Two editions","House calls","Last light"]
const NOTES := [
	"Marta climbs the signal steps. From up there the cars look just like the blocks on her map.",
	"The brakeman finds a quail asleep by the stop. He walks the last car in without a whistle.",
	"The Ortega boys lift the lid. Their front door has made it all the way from Tucson without a scratch.",
	"Mrs. Reed sends over six wooden cars. Her pupils want to try the same move at their desks.",
	"Inés has chalked an apple on the end of each car. The children rub them off and draw pies.",
	"Mr. Bell asks for one more switch. He thinks the couplers have just struck a perfect fifth.",
	"Edith prints both lists on one sheet. Halfway through folding it she finds a quicker move.",
	"Dr. Chen passes the crew a parcel through the window. Inside are six pairs of wool socks.",
	"The crew hangs a lamp on the last car. Each town gets two small red stars in the dusk."
]
static var guide := {}
var index := 0
var tracks: Array = LISTS[0].duplicate()
var moves := 0
var best := [0,0,0,0,0,0,0,0,0]
var undo_stack := []

static func possible(row: Array, a: int, b: int) -> bool:
	return a in range(3) and b in range(3) and a!=b and not row[a].is_empty() and row[b].length()<3

static func transfer(row: Array, a: int, b: int) -> Array:
	var result := row.duplicate()
	result[b] += row[a].right(1)
	result[a] = row[a].left(-1)
	return result

static func prepare():
	if not guide.is_empty(): return
	var queue := [GOAL]
	guide[GOAL] = Vector3i(-1,-1,0)
	var cursor := 0
	while cursor<queue.size():
		var row: Array = queue[cursor]
		cursor += 1
		for a in 3:
			for b in 3:
				if not possible(row,a,b): continue
				var other := transfer(row,a,b)
				if guide.has(other): continue
				guide[other] = Vector3i(b,a,guide[row].z+1)
				queue.append(other)

func minimum_moves() -> int:
	prepare()
	return guide[LISTS[index]].z

func hint() -> Vector3i:
	prepare()
	return guide[tracks]

func move(a: int, b: int) -> bool:
	if tracks==GOAL or not possible(tracks,a,b): return false
	undo_stack.append(Vector2i(b,a))
	if undo_stack.size()>32: undo_stack.pop_front()
	tracks = transfer(tracks,a,b)
	moves += 1
	if tracks==GOAL and (not best[index] or moves<best[index]):
		best[index] = moves
	return true

func undo() -> bool:
	if undo_stack.is_empty() or tracks==GOAL: return false
	var reverse: Vector2i = undo_stack.pop_back()
	tracks = transfer(tracks,reverse.x,reverse.y)
	moves -= 1
	return true

func start(i: int):
	if i not in range(9) or (i>0 and not best[i-1]): return
	index = i
	tracks = LISTS[index].duplicate()
	undo_stack.clear()
	moves = 0

func pack() -> Array:
	return [index,best,tracks,moves,undo_stack]

func restore(data: Variant):
	if not data is Array or data.size()!=5: return
	if not data[0] is int or data[0] not in range(9): return
	if not data[1] is Array or data[1].size()!=9: return
	if not data[2] is Array or data[2].size()!=3: return
	for row in data[2]:
		if not row is String or row.length()>3: return
	if not data[3] is int or data[3]<0 or data[3]>1000000000: return
	prepare()
	if not guide.has(data[2]): return
	for i in 9:
		var score = data[1][i]
		if not score is int or score<0 or score>1000000000: return
		if score and (score<guide[LISTS[i]].z or (i and not data[1][i-1])): return
	var slot: int = data[0]
	if slot and not data[1][slot-1]: return
	if data[2]==GOAL and (not data[1][slot] or data[1][slot]>data[3]): return
	if not data[4] is Array or data[4].size()>mini(data[3],32): return
	var before: Array = data[2]
	for j in range(data[4].size()-1,-1,-1):
		var action = data[4][j]
		if not action is Vector2i or not possible(before,action.x,action.y): return
		before = transfer(before,action.x,action.y)
		if before==GOAL: return
	if data[3]==data[4].size() and before!=LISTS[slot]: return
	index = slot
	best = data[1].duplicate()
	tracks = data[2].duplicate()
	moves = data[3]
	undo_stack = data[4].duplicate()
