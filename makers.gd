extends RefCounted

# Each workshop buys from the other two towns. A buyer rides to the
# source while the supplier sends a parcel to the workshop by freight.
const FEE := 180
const SALE := 96
const FAIRS := ["The kitchen table","Out on the trail","The evening dance"]
const GOODS := [["Clay","Applewood","Tin"],["Leather","Canvas","Brass"],["Paint","Cedar","Silver"]]
const CRAFTS := [
	["Applewood grater","Elena cuts a curl of apple so fine the children can see the fire through it."],
	["Tin lunch box","The lid has an applewood handle. The engineer can open it with his gloves on."],
	["Tin pie safe","Inés punches stars in the doors. The pies cool under a little night sky."],
	["Clay butter crock","A tin lid keeps out the dust. Inés’s initials are still wet in the clay."],
	["Clay coffee pot","Dr. Chen sets the pot on the stove. The night nurse gets the first cup."],
	["Applewood tray","Three little hollows hold the cups steady all the way upstairs."],
	["Canvas saddlebag","Marta fits two maps in the long pocket and three biscuits in the short one."],
	["Brass compass case","Ben sews the lining himself. The needle settles before he can count to five."],
	["Brass lantern","A canvas sleeve keeps the glass safe on the pack horse. Ramón takes the first watch."],
	["Leather water bag","Tomás hangs it by the trail gate. The brass cup is on a very long string."],
	["Leather dispatch roll","Edith slips a proof inside. It comes back over the pass without a crease."],
	["Canvas camp stool","The doctor tries it out halfway up the hill. The mule stops beside her."],
	["Cedar fiddle stand","Julián paints a silver moon where the neck rests. Nell adds a tiny star."],
	["Silver hair comb","Elena pins up her hair. The little painted flowers tremble when the band starts."],
	["Silver dance card","Inés turns the clasp. The first name on the card is the stationmaster’s."],
	["Painted fan","Mrs. Reed opens it one rib at a time. A little cedar train rolls across the folds."],
	["Painted music box","Mr. Bell lifts the lid. The little cornet player recognizes her first solo."],
	["Cedar baton","The conductor raises the silver tip. Even the crickets seem to wait for him."]
]
var number := 0
var orders := [[],[],[]]
var catalog := 0

func opened() -> int:
	var total := 0
	for order in orders:
		total += int(order.size()==3)
	return total

func count() -> int:
	var total := 0
	for i in CRAFTS.size(): total += (catalog>>i)&1
	return total

func theme() -> int:
	return (number-1)%3

func begin(s) -> bool:
	if s.glassworks.windows.size()!=3 or s.funds<FEE or (number and opened()!=3):
		return false
	number += 1
	orders = [[],[],[]]
	s.funds -= FEE
	return true

func piece(town: int, first: int) -> int:
	return theme()*6+2*town+int(first==(town+2)%3)

func available(p: int, f: int) -> bool:
	if not number or p not in range(3) or f not in range(3): return false
	var n: int = orders[f].size()
	return n==2 if p==f else n<2 and p not in orders[f]

func task(p: int, f: int) -> String:
	if p==f: return "Open stall +$%d"%SALE
	return GOODS[theme()][p]+" for market"

func deliver(s, p: int, f: int) -> String:
	if not available(p,f): return ""
	orders[f].append(p)
	var product: int = piece(f,orders[f][0])
	var title: String = CRAFTS[product][0]
	if p==f:
		catalog |= 1<<product
		return s.TOWNS[f]+" stall    •    "+title+"    •    "+CRAFTS[product][1]
	return s.TOWNS[f]+" market    •    "+GOODS[theme()][p]+" for the "+title.to_lower()

func restore(s, data: Variant):
	if s.glassworks.windows.size()!=3 or not data is Array or data.size()!=3: return
	if not data[0] is int or data[0]<1 or data[0]>s.day: return
	if not data[1] is Array or data[1].size()!=3: return
	if not data[2] is int or data[2]<0 or data[2]>=(1<<18): return
	var trips: int = (data[0]-1)*9
	for f in 3:
		var order = data[1][f]
		if not order is Array or order.size()>3: return
		trips += order.size()
		for j in order.size():
			var p = order[j]
			if not p is int or p not in range(3) or (p==f)!=(j==2) or order.count(p)!=1: return
		for season in 3:
			var done: int = (data[0]+1-season)/3
			var mask: int = (data[2]>>(season*6+f*2))&3
			if (data[0]-1)%3==season and order.size()==3:
				done += 1
				if not (mask & (1<<int(order[0]==(f+2)%3))): return
			if (done==0)!=(mask==0) or (done==1 and mask==3): return
	if trips>=s.day: return
	number = data[0]
	orders = data[1].duplicate(true)
	catalog = data[2]

# Each pair of catalog entries reverses the two suppliers.
func supplier(index: int) -> int:
	return (index%6/2+1+index%2)%3

func next_route(index: int) -> int:
	if not number or index not in range(CRAFTS.size()) or index/6!=theme(): return -1
	var town := index%6/2
	var order: Array = orders[town]
	if order.size()==3 or (order and order[0]!=supplier(index)): return -1
	var p := town if order.size()==2 else supplier(index^order.size())
	return p*3+town
