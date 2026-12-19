extends RefCounted

# Columns are the chile, honey and pear casks. Each address is a freight
# destination. On the same train a taster rides to the recipe's home town.
const FEE := 12
const FLAVORS := ["Chile","Honey","Pear"]
const ORDERS := [
	["Printers’ supper","The printers in Red Bluff want honey. The pear cask stays in the town that grew it.",
		"Edith prints the menu on scrap paper. In the morning, a round honey stain frames every copy."],
	["An orchard wedding","No town wants its own recipe. The bride in Cottonwood asks for pears.",
		"The bride drops a slice of pear into each cup. Her father has carved the slices into tiny bells."],
	["The night shift","Silver Bend wants the warmest drink. Cottonwood keeps its honey.",
		"The doctor leaves the chile cider by the stove. The last nurse off duty finds it still steaming."],
	["Founders’ dance","Every town wants a visiting recipe. Red Bluff asks for the fruit that ripens in winter.",
		"Elena saves the last pear for a boy too shy to dance. By the last tune he has taught her three steps."],
	["A school holiday","Only Red Bluff keeps its own recipe. The pupils trade the other two.",
		"The pupils draw the journey of each cask on the slate. Mrs. Reed lets the little ones rub out the tracks."],
	["The last frost","Two towns ask for their own recipe. Every town must receive a different drink.",
		"Inés marks the frost line on the urn. Three neighbors knock on the door, each carrying a cup for her."]
]
const ROUTES := [[1,0,2],[2,0,1],[2,1,0],[1,2,0],[0,2,1],[0,1,2]]
var index := -1
var labels := [0,1,2]
var sent := -1

func filled() -> int:
	return maxi(0,index+int(sent==7))

func next(s) -> bool:
	if not s.fair.opened or s.fair.recipes!=7 or index+1>=ORDERS.size(): return false
	if index>=0 and sent!=7: return false
	index += 1
	sent = -1
	return true

func swap(a: int, b: int) -> bool:
	if index<0 or sent>=0 or a not in range(3) or b not in range(3) or a==b: return false
	var town: int = labels[a]
	labels[a] = labels[b]
	labels[b] = town
	return true

func seal() -> bool:
	if index<0 or sent>=0 or labels!=ROUTES[index]: return false
	sent = 0
	return true

func rides(s, p: int, f: int) -> bool:
	if s.district.pledge>=0 or p not in range(3) or f not in range(3): return false
	if sent in range(7): return labels[p]==f and not (sent & (1<<p))
	return filled()==6 and first[f]!=CLOSED and first[f]!=p

func deliver(p: int, f: int) -> String:
	if sent==7:
		# A different first flavor or any completed pair retires the note.
		if first[f]!=EMPTY or p==omit[f]: omit[f] = -1
		if first[f]==EMPTY:
			first[f] = p
			return "Cider tasting    •    "+FLAVORS[p]+" arrived first"
		var blend := blend_id(f,first[f],p)
		first[f] = CLOSED
		tasted |= 1<<blend
		return "Cider tasting    •    "+BLENDS[blend][0]
	sent |= 1<<p
	return "Cider order    •    "+ORDERS[index][0]+"    /    "+FLAVORS[p]+("    •    All three delivered" if sent==7 else "")

func restore(data: Variant):
	if not data is Array or data.size()!=5: return
	for item in data:
		if not item is int: return
	if data[0] not in range(ORDERS.size()) or data[1] not in range(-1,8): return
	var tags: Array = data.slice(2)
	if tags not in ROUTES or (data[1]>=0 and tags!=ROUTES[data[0]]): return
	index = data[0]
	sent = data[1]
	labels = tags


# Each town can keep a pitcher open between trains. The omitted flavor
# indexes the blend, so reversing the two deliveries makes the same drink.
const CLOSED := -2
const EMPTY := -1
const BLENDS := [
	["Printer’s gold","Edith holds her glass to the light. By sundown the Gazette has a new ink for its masthead, mixed to the color of pears in honey."],
	["Hot type","The typesetter sneezes into his sleeve. A row of little lead letters tumbles into the tray. He puts them back as HOT PEAR, all capitals."],
	["The night edition","The press jams at midnight. By the time the last sheet dries, the boy with the honey and chile has a longer line than the newsstand."],
	["Bee supper","Inés pours honey and pear cider in the orchard. The pickers save a spoonful for a bee that rode all the way home on a hat."],
	["The long ladder","A pear picker calls down for something warm. They send his cup up in a pail. It comes back with six pears and a request for more chile."],
	["Ember cake","The baker brushes a loaf with the last of the honey and chile. Inés writes down the recipe before anyone can ask about the scorched corner."],
	["River light","The boatman sets three jars of pear and honey on the rail. The setting sun throws three gold windows on the cabin wall."],
	["Bend in the ice","The ferryman thaws the knot in his rope with a splash of hot pear and chile. His daughter makes him promise to use water next time."],
	["Second whistle","The bridge crew warms its hands around cups of honey and chile. A boy whistles through a gap in his teeth and the engine answers."]
]
var first := [CLOSED,CLOSED,CLOSED]
var tasted := 0
# A note suggests the two flavors other than this one. It never reserves
# a train or prevents a paid delivery from changing the recipe.
var omit := [-1,-1,-1]

func plan(id: int) -> bool:
	if id not in range(9) or tasted & (1<<id): return false
	var town := id/3
	if not host(town): return false
	omit[town] = id%3
	return true

func suggested(town: int, flavor: int) -> bool:
	return omit[town]>=0 and flavor!=omit[town] and flavor!=first[town]

func restore_plans(data: Variant):
	if not data is Array or data.size()!=3: return
	for town in 3:
		var skip = data[town]
		if not skip is int or skip not in range(3): continue
		if first[town] in [CLOSED,skip] or tasted & (1<<(town*3+skip)): continue
		omit[town] = skip

func host(town: int) -> bool:
	if filled()!=6 or town not in range(3) or first[town]!=CLOSED: return false
	first[town] = EMPTY
	return true

func blend_id(town: int, a: int, b: int) -> int:
	return town*3+3-a-b

func count(town := -1) -> int:
	var total := 0
	for i in 9:
		if town<0 or i/3==town: total += (tasted>>i)&1
	return total

func restore_tastings(data: Variant):
	if filled()!=6 or not data is Array or data.size()!=4: return
	if not data[0] is int or data[0] not in range(512): return
	for i in range(1,4):
		if not data[i] is int or data[i] not in range(CLOSED,3): return
	tasted = data[0]
	first = data.slice(1)
	omit.fill(-1)
