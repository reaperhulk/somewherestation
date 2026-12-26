extends RefCounted

# One store per railway. Record the shift and building interval so the
# opening train's physical wagon still reflects its cost after settlement.
var owner := -1
var opened := -1
var diverted := false

func line(c,i: int) -> int:
	if c.built[0]==c.built[1]: return (c.built[0]+1+i)%3
	return c.orders.corridor(c,c.home,c.built[1-i])

func goods(c,i: int) -> int:
	return (c.built[0]+2-i)%3 if c.built[0]==c.built[1] else c.home

func spring_stop(c,i: int) -> int:
	return line(c,i) if c.built[0]==c.built[1] else c.home

func spring_rule(c,i: int) -> String:
	var stop := spring_stop(c,i)
	var connection: String = c.NAMES[stop]+" → "+c.NAMES[c.built[i]]
	if line(c,i)==stop:
		return "Store stage    •    "+connection+". Take one or two groups to each town on the store local, up to three in all."
	return "Store stage    •    "+connection+". On "+c.NAMES[line(c,i)]+", one home group lets up to two take the stage. One seat per rail stop."

# Slots 0–2 are leads, 3–5 are rears. A guild's stock comes from
# the town the regular service skips. A co-op sends stock from home.
func winter_slots(c,i: int) -> Array:
	if c.built[0]==c.built[1]:
		return [3+goods(c,i),line(c,i),3+c.built[0]]
	return [3+c.home,c.built[1-i],c.built[i]]

static func itinerary(c,slots: Array) -> String:
	var stops := []
	for slot in slots: stops.append(c.NAMES[slot%3]+(" rear" if slot>=3 else " lead"))
	return " → ".join(stops)

func on_line(c,route: int) -> bool:
	return owner>=0 and line(c,owner)==route

func eligible(c,i: int) -> bool:
	return i in [0,1] and (owner<0 or owner==i)

func cost(c) -> bool:
	return diverted and (owner<0 or opened==c.built.size())

func apply(c,route: int,gain: Array):
	if c.built.size()<9 and on_line(c,route): gain[goods(c,owner)] += 1

func arrive(c,notes: Array):
	if not diverted or owner>=0: return
	owner = c.shift.ticket
	opened = c.built.size()
	notes.append("Company store opened    •    "+benefit(c,owner))

func benefit(c,i: int) -> String:
	return c.NAMES[line(c,i)]+"    •    +1 "+c.Bids.SINGLE[goods(c,i)]+" until work 9    •    +$3 per booking"

func restore(c,data):
	if not data is Array or data.size()!=3 or c.built.size()<2: return
	if not data[0] is int or not data[1] is int or not data[2] is bool: return
	var f = c.shift
	if data[0] in [0,1] and data[1] in range(2,mini(9,c.built.size()+1)):
		if data[1]==c.built.size() and (f.step!=2 or f.ticket!=data[0] or not data[2]): return
		owner = data[0]
		opened = data[1]
	diverted = data[2] and eligible(c,f.ticket) and (f.step==1 or (f.step==2 and owner>=0))

func toggle(ui):
	var c = ui.s.council
	if c.shift.step!=1 or not eligible(c,c.shift.ticket): return
	diverted = not diverted
	ui.game.store_progress()
	ui.open("founders_shift")

func page(ui,c):
	var f = c.shift
	var i: int = f.ticket
	if owner>=0: ui.button(ui.sheet,"S    Visit store    /    "+benefit(c,owner),ui.open.bind("company_store"),ui.GREEN)
	if f.step!=1 or not eligible(c,i): return
	var regular: int = f.run(c,c.built,i)[1]
	var alt := line(c,i)
	if owner<0:
		ui.copy(("This delivery leaves" if diverted else "Switch routes to leave")+" 1 "+c.Bids.SINGLE[goods(c,i)]+" and open your only store. It can later supply "+c.markets.GOODS[goods(c,i)].to_lower()+" to Valley Hospital.").custom_minimum_size.x = 760
		ui.label(ui.sheet,benefit(c,i),16,ui.GREEN,true)
		ui.label(ui.sheet,"Winter crew    /    "+itinerary(c,winter_slots(c,i))+" → back",16,ui.INK,true)
		ui.label(ui.sheet,"Spring stage    /    "+c.NAMES[spring_stop(c,i)]+" → "+c.NAMES[c.built[i]]+"    •    Up to two groups by road",16,ui.GREEN,true)
	# Only the selected route has the waiting wagon in yield_for.
	var other := regular if diverted else alt
	var gain: Array = c.yield_for(other)
	var load: Array = f.load_for(c,c.built,i)
	var prize: int = f.deck.reward()
	if prize>=0: load[prize] += 2
	if not diverted and owner<0: load[goods(c,i)] -= 1
	for k in 3: gain[k] += load[k]
	var text := "Restore " if diverted else ("Open store via " if owner<0 else "Deliver via store on ")
	ui.button(ui.sheet,"R    "+text+c.NAMES[other]+"    /    +"+c.quantities(gain),toggle.bind(ui),ui.INK)
