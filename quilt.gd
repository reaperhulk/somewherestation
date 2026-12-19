extends RefCounted

const COST := 180
const GIFT := 360
const PREMIUM := 12
const NAMES := ["Sunset Crossing","Orchard Ladder","River Bend"]
const PLACES := ["Red Bluff school","Cottonwood inn","Silver Bend bandstand"]
const REQUESTS := [
	"“The children trace the railway in dust. Could you stitch one that won’t blow away?”   — Ada",
	"“I’ve saved the blue checks from Papa’s work shirt. Could you put them in a quilt for the guest bed?”   — Inés",
	"“The cornet case has worn a hole in our piano cover. I’ll trade you every old band uniform in the cupboard.”   — Mr. Bell"
]
const LETTERS := [
	"Ada pinned the quilt low on the schoolhouse wall. A small finger followed the train from one corner to the other. Then ten more fingers joined in.",
	"Inés found her father’s blue checks in the middle of the orchard. She sat on the bed and told the first guest how he used to sing to the trees.",
	"Mr. Bell lifted the new cover and found a brass button sewn into one corner. He knew the dent. He’d leaned too close to the bass drum in ’69."
]
# Edges clockwise from north. The two outside stitches are fixed.
const PATTERNS := [
	[10,10,12,6,10,9,3,10,10],
	[5,6,12,5,5,5,3,9,5],
	[12,6,10,5,3,12,3,10,9]
]
const START := [8,1,8]
const END := [2,4,2]
const LAST := [8,8,2]
const STEP := [-3,1,3,-1]
var given := 0
var turns := [] # -1 until the cloth arrives, then clockwise quarter turns.

func start(s) -> bool:
	if s.lost.returned!=6 or given>=3 or not turns.is_empty() or s.funds<COST:
		return false
	s.funds -= COST
	turns.resize(9)
	turns.fill(-1)
	return true

func count() -> int:
	return turns.size()-turns.count(-1)

func edges(i: int) -> int:
	if turns.is_empty() or turns[i]<0:
		return 0
	var bits: int = PATTERNS[given][i]<<turns[i]
	return (bits&15)|(bits>>4)

func rotate(i: int):
	if i in range(turns.size()) and turns[i]>=0:
		turns[i] = (turns[i]+1)%4

func trail() -> Array:
	var visited := []
	if turns.is_empty():
		return visited
	var i := 0
	var enter: int = START[given]
	while i in range(9) and i not in visited and edges(i)&enter:
		var out := edges(i)^enter
		if out==END[given] and i==LAST[given]:
			if visited.size()==8:
				visited.append(i)
			break
		var side := [1,2,4,8].find(out)
		if (side==1 and i%3==2) or (side==3 and i%3==0) or i+STEP[side] not in range(9):
			break
		visited.append(i)
		i += STEP[side]
		enter = 1<<((side+2)%4)
	return visited

func ready() -> bool:
	return count()==9 and trail().size()==9

func scraps(p: int, f: int) -> bool:
	return not turns.is_empty() and p in range(3) and f in range(3) and turns[p*3+f]<0

func gift(p: int, f: int) -> bool:
	return p==given and f==given and ready()

func deliver(p: int, f: int) -> String:
	if scraps(p,f):
		var i := p*3+f
		turns[i] = 1+(i*2+given)%3
		return "%s    •    Quilt square %d of 9"%[NAMES[given],count()]
	if gift(p,f):
		var note: String = NAMES[given]+" delivered to the "+PLACES[given]+"."
		given += 1
		turns.clear()
		return note
	return ""

func restore(data: Variant):
	if not data is Array or data.size()!=2 or not data[0] is int or data[0] not in range(4):
		return
	given = data[0]
	if given==3 or not data[1] is Array or data[1].size()!=9:
		return
	for angle in data[1]:
		if not angle is int or angle not in range(-1,4):
			return
	turns = data[1].duplicate()
