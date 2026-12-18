extends RefCounted

# Each chart is a path. Start in the middle and extend either end.
const TITLES := ["Big Dipper","Cassiopeia","Orion"]
const NAMES := [
	["Alkaid","Mizar","Alioth","Megrez","Phecda","Merak","Dubhe"],
	["Caph","Schedar","Gamma Cassiopeiae","Ruchbah","Segin"],
	["Betelgeuse","Bellatrix","Mintaka","Alnilam","Alnitak","Saiph","Rigel"]
]
const ROUTES := [[2,5,3,4,7,6,0],[6,8,2,3,1],[7,1,0,5,4,8,2]]
const STORIES := [
	"Ben can find north now. He draws a line through Merak and Dubhe and keeps going until his pencil touches the edge of the table.",
	"Ada turned her page upside down. “There’s your W, Marta. And there’s your M.” They signed the chart together.",
	"Luz strung three lanterns across the platform for Orion’s belt. The engineer took off his hat as he passed beneath the stars."
]
const BONUS := 22
const FINISH := 80
var chart := -1
var marks := [0,0,0]

func full(i: int) -> int:
	return (1<<NAMES[i].size())-1

func count() -> int:
	var total := 0
	for i in 3:
		total += int(marks[i]==full(i))
	return total

func options(day: int) -> Array:
	if chart<0:
		return []
	var n: int = NAMES[chart].size()
	if count()==3:
		return [day%n]
	var mask: int = marks[chart]
	if not mask:
		return [n/2]
	var next := []
	var near := (mask<<1)|(mask>>1)
	for i in n:
		if near & ~mask & (1<<i):
			next.append(i)
	return next

func match_star(p: int, f: int, day: int) -> int:
	if chart<0 or p not in range(3) or f not in range(3):
		return -1
	var index: int = ROUTES[chart].find(p*3+f)
	return index if index in options(day) else -1

func reward(i: int) -> int:
	if i<0:
		return 0
	var mask: int = marks[chart]
	return FINISH if mask!=full(chart) and (mask|(1<<i))==full(chart) else BONUS

func observe(i: int) -> String:
	var name_text: String = NAMES[chart][i]
	if count()==3:
		return "Night class    •    "+name_text
	marks[chart] |= 1<<i
	if marks[chart]==full(chart):
		return TITLES[chart]+" complete! "+("All three charts are in the schoolhouse." if count()==3 else "Choose another chart in the star club.")
	return name_text+" marked on the "+TITLES[chart]+" chart."

func restore(data: Variant):
	if not data is Array or data.size()!=2 or not data[0] is int or data[0] not in range(3):
		return
	if not data[1] is Array or data[1].size()!=3:
		return
	for i in 3:
		var mask = data[1][i]
		if not mask is int or mask<0 or mask>full(i):
			return
		if mask==0:
			continue
		if not (mask & (1<<(NAMES[i].size()/2))):
			return
		# A saved path cannot have gaps.
		while not (mask&1):
			mask >>= 1
		if mask & (mask+1):
			return
	chart = data[0]
	marks = data[1].duplicate()
