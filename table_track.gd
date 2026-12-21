extends RefCounted

# Ports run clockwise from north. A curve joins adjacent ports and
# a straight joins opposite ports. Unused pieces can stay anywhere.
const PATHS := [
	[3,4,1,2],
	[6,7,4,3,0,1,2],
	[0,3,6,7,4,1,2,5,8],
	[6,7,8,5,4,3,0,1,2]
]
const STOPS := [[4,1],[7,0],[6,1],[8,3]]
const STEP := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const SCRAMBLE := [[1,3,1,0,1,0,2,1,3],[1,1,0,3,1,0,0,2,3],[1,3,1,1,0,2,3,2,1],[2,0,1,1,3,1,1,1,3]]
var stage: int
var curve := []
var target := []
var turns := []
var route := []
var fault := -1
var boarded := 0

static func grid(i: int) -> Vector2i:
	return Vector2i(i%3,i/3)

func _init(n: int):
	stage = n
	var path: Array = PATHS[n]
	for i in 9:
		var j := path.find(i)
		var first := 3
		var second := 0 if i%2==0 else 1
		if j>=0:
			if j>0: first = STEP.find(grid(path[j-1])-grid(i))
			second = 1 if j==path.size()-1 else STEP.find(grid(path[j+1])-grid(i))
		var bend := (first+2)%4!=second
		curve.append(bend)
		var rotation := (first if (first+1)%4==second else second) if bend else first%2
		target.append(rotation)
		turns.append((rotation+SCRAMBLE[n][i])%(4 if bend else 2))

func resume(data: Variant) -> bool:
	if not data is Array or data.size()!=9: return false
	for i in 9:
		if not data[i] is int or data[i]<0 or data[i]>=(4 if curve[i] else 2): return false
	turns = data.duplicate()
	return true

func turn(i: int):
	turns[i] = (turns[i]+1)%(4 if curve[i] else 2)

func hint() -> int:
	for i in PATHS[stage]:
		if turns[i]!=target[i]: return i
	return -1

func trace() -> bool:
	route.clear()
	boarded = 0
	var entry := 3
	var i: int = PATHS[stage][0]
	fault = i
	for j in 9:
		var first: int = turns[i]
		var second := (first+(1 if curve[i] else 2))%4
		fault = i
		if entry!=first and entry!=second: return false
		var exit := first if entry==second else second
		route.append([i,entry,exit])
		if boarded<2 and STOPS[stage][boarded]==i: boarded += 1
		if i==PATHS[stage].back() and exit==1:
			if boarded!=2:
				fault = STOPS[stage][boarded]
				return false
			fault = -1
			return true
		var cell: Vector2i = grid(i)+STEP[exit]
		if not Rect2i(0,0,3,3).has_point(cell): return false
		i = cell.y*3+cell.x
		entry = (exit+2)%4
	return false
