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
	if packed>=0:
		var label: String = JAM[packed]+" jam on "+c.NAMES[line(c,packed)]
		if watered and garden_train()!=line(c,packed): label += " or "+c.NAMES[garden_train()]
		return label
	return "Breakfast    %d / 3"%count_gifts()

func arrive(c,route: int,notes: Array):
	var extra := watered and route==garden_train()
	if plot>=0 and not watered and route==garden_train():
		watered = true
		notes.append("Cottonwood    •    The apple tree is in bloom. "+c.NAMES[route]+" can now carry any school jam.")
	if packed<0 or (not extra and route!=line(c,packed)): return
	gifts |= 1<<packed
	notes.append("School breakfast    •    "+BAKING[packed]+" from "+c.NAMES[packed]+"    /    "+NOTES[packed])
	notes.append("Spring outings    •    Breakfast car    /    Extra seat to "+c.NAMES[packed]+" on "+c.NAMES[route])
	packed = -1

# Assignments 42–48 freeze the plates already filled when the player
# books. Later deliveries cannot change the boarding order or gold target.
const BASE := 41
const TALES := [
	"We tucked the bread into a towel. My knees are still warm.",
	"The children drew a map of the orchard in the pie crust.",
	"The band played for our buns. We ate the encores."
]

static func booked(id: int) -> bool:
	return id>BASE and id<=BASE+7

func valid(id: int) -> bool:
	return booked(id) and ((id-BASE)&gifts)==id-BASE

func lines(c,id: int) -> Array:
	var result := [-1,-1,-1,-1,-1,-1]
	if booked(id):
		for i in 3:
			if (id-BASE)&(1<<i): result[line(c,i)] = i
	return result

func rule(c,id: int) -> String:
	var routes := []
	var seats := lines(c,id)
	for i in 6:
		if seats[i]>=0: routes.append(c.NAMES[i]+" → "+c.NAMES[seats[i]] if i>=3 else c.NAMES[i]+" local")
	return "Breakfast car    /    One extra group on each listed train for the named stop.\n"+"    •    ".join(routes)

# Freeze the line which carried the first pair of homebound groups.
var seed_train := -1
var plot := -1
var watered := false

func restore_tree(c,data):
	if not data is Array or data.size()!=3: return
	if not data[0] is int or data[0] not in [3,5] or not data[1] is int or data[1] not in [-1,0,1] or not data[2] is bool: return
	if not c.winter.supplied or c.winter.supplied.front()!=1: return
	if not c.outings.relief_links(c,1)&(1<<(data[0]-3)): return
	seed_train = data[0]
	plot = data[1]
	watered = plot>=0 and data[2]

func garden_train() -> int:
	return -1 if plot<0 else 1 if plot==0 else seed_train

func garden_label(c) -> String:
	if plot<0: return "Plant the apple seeds"
	if not watered: return "Water on "+c.NAMES[garden_train()]
	return "Apple blossoms"

func garden(ui):
	if seed_train<0 or ui.game.moving or ui.s.council.winter.job>=0: return
	ui.close()
	ui.game.leave_porch()
	ui.game.reset_view()
	preload("res://apple_dock.gd").new().build(ui,self)
