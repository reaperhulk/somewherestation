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
	return sent in range(7) and s.district.pledge<0 and p in range(3) and labels[p]==f and not (sent & (1<<p))

func deliver(p: int) -> String:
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
