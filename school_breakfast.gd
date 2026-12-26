extends RefCounted

const JAM := ["Apricot","Apple","Plum"]
const BAKING := ["Skillet bread","Apple pie","Plum buns"]
const NOTES := [
	"Marta cut the loaf like a wheel. The smallest boy asked for the hub.",
	"Inés saved the first slice for the girl who planted the tree.",
	"Mr. Bell put a bun on every music stand. For once the whole band came early."
]
var packed := -1
var gifts := 0

func restore(w,data):
	if 1 not in w.supplied or not data is Array or data.size()!=2: return
	if not data[0] is int or data[0] not in range(8): return
	gifts = data[0]
	if data[1] is int and data[1] in range(3) and not gifts&(1<<data[1]): packed = data[1]

# Smaller stops take the local. Larger ones pass the box along the
# same circuit as the winter relay, starting from the founding town.
func line(c,town: int) -> int:
	if c.built.count(town)<3: return town
	var stops := [c.home,c.built.front(),3-c.home-c.built.front()]
	return c.orders.corridor(c,town,stops[(stops.find(town)+1)%3])

func count_gifts() -> int:
	return (gifts&1)+((gifts>>1)&1)+((gifts>>2)&1)

func status(c) -> String:
	if packed>=0: return JAM[packed]+" jam on "+c.NAMES[line(c,packed)]
	return "Breakfast    %d / 3"%count_gifts()

func arrive(c,route: int,notes: Array):
	if packed<0 or route!=line(c,packed): return
	gifts |= 1<<packed
	notes.append("School breakfast    •    "+BAKING[packed]+" from "+c.NAMES[packed]+"    /    "+NOTES[packed])
	packed = -1
