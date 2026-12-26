extends RefCounted

# The five western bookings bring a parcel back to the depot. The local
# passenger booking supplies a courier and the freight booking its town.
const GOODS := ["Trail maps","Seed oats","Tin cups","Story sheets","Bread rolls"]
const COURIERS := [1,2,1,2,1]
const LETTERS := [
	["Two sisters walk the creek with Marta’s map. They pencil in a crossing for short legs and post it back.",
	"The miners pin Marta’s map over the stove. By Sunday every cabin has a name in the margin."],
	["The school plants a strip of oats beside the fence. The children measure it against a button on the teacher’s coat.",
	"The first green tips come up in a broken ore cart. Tomás gets a photograph of a mule admiring the crop."],
	["A cup hangs on a chain by the pump. Someone scratched a tiny engine on the bottom, visible only after a very long drink.",
	"The night crew knocks two cups together at the mouth of the mine. The cook hears the signal and puts the coffee on."],
	["A printer reads the first page under a cottonwood. Three little voices have memorized the second.",
	"The last sheet blows down the cut. By the time Edith sends another, the miners have written six different endings."],
	["The baker splits the rolls for a picnic by the flume. A scrap of paper comes back with a little blackberry jam and no crumbs.",
	"The rolls travel down in the lift, still warm. The crew sends Elena a pinch of mica folded in the wrapping."]
]
# Each row holds the shop, collection day, delivery day and freight town.
# Only the last parcel can still be at the station.
var ledger := []
# A shop may send one parcel by handcar, plus a second to the supper host. Its collection
# and delivery dates coincide. Ordinary western pickups still take two days.
var handcar := -1

# Only the first delivery per shop sets the table. Reading a prefix of
# the ledger keeps later invitations from authorizing earlier journeys.
static func gifts(rows: Array, town: int) -> Array:
	var sent := []
	var places := []
	for row in rows:
		if not row[2] or row[0] in sent: continue
		sent.append(row[0])
		if row[3]==town: places.append(row[0])
	return places

static func hosts(rows: Array, town: int) -> bool:
	return gifts(rows,town).size()>=3

func supper(s) -> String:
	for town in [1,2]:
		if hosts(ledger,town):
			var title: String = s.TOWNS[town]+" hosts supper!"
			if waiting()>=0: return title+" Deliver the waiting parcel first."
			var senders := []
			for shop in gifts(ledger,3-town):
				if not full(shop): senders.append(s.bluff_street.OWNERS[shop])
			if senders: return title+" Toss to "+" and ".join(senders)+" for the return trip."
			if total()==10: return title+" All ten replies are in the book."
			return title+" The handcar can bring second parcels there."
	return "Three gifts to host supper    /    Cottonwood %d    •    Silver Bend %d"%[gifts(ledger,1).size(),gifts(ledger,2).size()]

func offered(s, i: int) -> bool:
	if waiting()>=0 or not s.bluff_street.papers&(1<<i) or full(i): return false
	if s.district.pledge>=0 or s.album.selected>=0: return false
	for row in ledger:
		if row[0]==i and row[1]==row[2]: return hosts(ledger,3-row[3])
	return true

func direct(s, i: int, town: int, notes: Array):
	if not offered(s,i) or town not in [1,2] or stamp(i,town) or s.manifest[0]!=COURIERS[i]: return
	ledger.append([i,s.day,s.day,town])
	notes.append("Paper route    •    "+GOODS[i]+" to "+s.TOWNS[town]+"    /    Reply for "+s.bluff_street.OWNERS[i])

func latest(day: int) -> int:
	if ledger.is_empty(): return -1
	var row: Array = ledger.back()
	if row[1]!=day-1 or row[1]!=row[2]: return -1
	return row[0]+5*(row[3]-1)

func waiting() -> int:
	return ledger.back()[0] if not ledger.is_empty() and not ledger.back()[2] else -1

func total() -> int:
	return ledger.size()-int(waiting()>=0)

func stamp(i: int, town: int) -> int:
	for row in ledger:
		if row[0]==i and row[3]==town: return row[2]
	return 0

func full(i: int) -> bool:
	return stamp(i,1)>0 and stamp(i,2)>0

func consistent(s, day: int, key: int) -> bool:
	for entry in s.register.entries:
		if entry.day==day: return entry.pair[0]*3+entry.pair[1]==key
	return true

func restore(s, data: Variant):
	if not data is Array or data.size()>10: return
	var previous := 0
	var seen := []
	var collected := []
	var prefix := []
	for row in data:
		if not s.integers(row,4,0) or row[0]>=5: return
		var i: int = row[0]
		var town: int = row[3]
		if row[1]<=previous or row[1]>=s.day: return
		var same_day: bool = row[1]==row[2]
		if same_day:
			if i in collected and not hosts(prefix,town): return
			if not s.bluff_street.papers&(1<<i) or s.bluff_street.dates[i]>=row[1]: return
			collected.append(i)
		else:
			if s.bluff_street.count()!=5 or row[1]<=s.bluff_street.dates.max(): return
			if not consistent(s,row[1],s.bluff_street.TRAINS[i]): return
		if not row[2]:
			if town or (i*3+1 in seen and i*3+2 in seen): return
			previous = s.day
		else:
			if town not in [1,2] or row[2]<row[1] or row[2]>=s.day or i*3+town in seen: return
			if not consistent(s,row[2],COURIERS[i]*3+town): return
			seen.append(i*3+town)
			previous = row[2]
		prefix.append(row)
	ledger = data.duplicate(true)

func available(s) -> bool:
	return s.bluff_street.count()==5 and s.district.pledge<0 and s.album.selected<0

func pickup(s) -> int:
	if not available(s) or waiting()>=0 or s.done!=7: return -1
	var i: int = s.bluff_street.TRAINS.find(s.manifest[0]*3+s.manifest[1])
	return i if i>=0 and not full(i) else -1

func dropoff(s) -> int:
	var i := waiting()
	if i<0 or not available(s) or s.manifest[0]!=COURIERS[i]: return -1
	var town: int = s.manifest[1]
	return i if town in [1,2] and not stamp(i,town) else -1

func dispatch(s, west: bool, notes: Array):
	if west:
		var shop := pickup(s)
		if shop>=0:
			ledger.append([shop,s.day,0,0])
			notes.append("Back from Red Bluff    •    "+GOODS[shop]+"    /    Choose a town under 6")
		return
	var i := dropoff(s)
	if i<0: return
	var town: int = s.manifest[1]
	ledger.back()[2] = s.day
	ledger.back()[3] = town
	notes.append(GOODS[i]+" to "+s.TOWNS[town]+"    •    Reply for "+s.bluff_street.OWNERS[i]+"    /    %d of 10"%total())

func caption(s) -> String:
	if waiting()>=0: return GOODS[waiting()]+"    /    Choose a town"
	var i := pickup(s)
	if i>=0: return "Collect "+GOODS[i].to_lower()+" on the way back"
	return "Return parcels    /    %d of 10"%total()

func page(ui):
	var s = ui.s
	var street = s.bluff_street
	ui.heading("Return parcels    /    %d of 10"%total())
	var held := waiting()
	if total():
		ui.copy(supper(s))
		var visits := HBoxContainer.new()
		ui.sheet.add_child(visits)
		for place in [1,2]:
			if gifts(ledger,place):
				ui.button(visits,s.TOWNS[place]+" table",ui.view.bind(ui.game.bluff_table_view.bind(place))).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if held<0 and s.bluff_street.count()==5 and total()<10:
			ui.button(visits,"Paper route",ui.paper_route)
	if s.bluff_street.count()<5:
		ui.copy("Deliver the newspaper to collect one parcel per shop. Open all five shops to collect more on western trains.")
	elif not available(s) and total()<10: ui.copy("Finish the donation or photograph before sending a parcel.")
	if held>=0:
		ui.copy("%s sent %s on day %d. Book passengers for %s to carry them. Choose the freight town below, fill the tender and depart with 4. Other trains leave the parcel here."%[street.OWNERS[held],GOODS[held].to_lower(),ledger.back()[1],s.TOWNS[COURIERS[held]]])
		if not stamp(held,1) and not stamp(held,2):
			var hosts_next := []
			for town in [1,2]:
				if gifts(ledger,town).size()==2: hosts_next.append(s.TOWNS[town])
			if hosts_next:
				ui.copy("Send this gift to "+" or ".join(hosts_next)+" to make that town the supper host. Its handcar can carry second parcels.")
		for town in [1,2]:
			var key: int = COURIERS[held]*3+town
			if stamp(held,town):
				ui.button(ui.sheet,s.TOWNS[town]+"    /    Read reply",street.read.bind(ui,held))
			elif s.done==7 and s.manifest==[COURIERS[held],town] and available(s):
				ui.button(ui.sheet,s.TOWNS[town]+"    /    Ready for 4",ui.close,ui.RED)
			else:
				ui.button(ui.sheet,s.TOWNS[town]+" freight    /    Preview local",ui.preview_route.bind(key),ui.RED).disabled = not available(s)
	elif s.bluff_street.count()<5:
		ui.button(ui.sheet,"Paper route",ui.paper_route,ui.RED)
		for i in 5:
			if stamp(i,1) or stamp(i,2):
				ui.button(ui.sheet,GOODS[i]+"    /    Read reply",street.read.bind(ui,i))
	else:
		if total()==10:
			var town: String = s.TOWNS[ledger.back()[3]]
			ui.copy("The last envelope comes from "+town+". Edith stitches the ten letters into a little book. On its cover she prints ‘What became of our parcels’.")
		else:
			ui.copy("Pick a parcel to preview its train. Book both fares, fill the tender and run west with 6. Come back here to choose a local connection. Each shop sends one parcel to each town.")
		for i in 5:
			var label: String = GOODS[i]+"    /    "+street.OWNERS[i]
			if full(i):
				ui.button(ui.sheet,label+"    •    Read both replies",street.read.bind(ui,i))
			elif pickup(s)==i:
				ui.button(ui.sheet,label+"    •    Ready to run west",ui.open.bind("west"),ui.RED)
			else:
				var left := "Both towns"
				for town in [1,2]:
					if stamp(i,town): left = s.TOWNS[3-town]
				ui.button(ui.sheet,label+"    •    "+left,ui.preview_route.bind(street.TRAINS[i]),ui.RED).disabled = not available(s)
	if total()==10: ui.button(ui.sheet,"Play the music inside the cover",ui.open.bind("parcel_music"),ui.RED)
	if not ledger.is_empty(): ui.button(ui.sheet,"Inspect the sorting tray",ui.view.bind(ui.game.tray_view))
	ui.button(ui.sheet,"Back to the line",ui.open.bind("west"),ui.INK)

func replies(ui, i: int):
	for town in [1,2]:
		var day := stamp(i,town)
		if day:
			ui.label(ui.sheet,"%s    •    Day %d"%[ui.s.TOWNS[town],day],17,ui.GREEN,true)
			ui.copy(LETTERS[i][town-1])
	var s = ui.s
	if not full(i) and waiting()<0 and available(s):
		var target := "Either town"
		for town in [1,2]:
			if stamp(i,town): target = s.TOWNS[3-town]
		if pickup(s)==i:
			ui.button(ui.sheet,GOODS[i]+"    /    Ready to run west",ui.open.bind("west"),ui.RED)
		else:
			ui.button(ui.sheet,"Collect "+GOODS[i].to_lower()+"    /    "+target,ui.preview_route.bind(s.bluff_street.TRAINS[i]),ui.RED)
	if waiting()>=0 or stamp(i,1) or stamp(i,2) or not available(s):
		var title := "Return parcels"
		if waiting()>=0: title += "    /    Send "+GOODS[waiting()].to_lower()
		elif not total() and s.bluff_street.count()<5: title += "    /    Paper route"
		ui.button(ui.sheet,title,ui.open.bind("parcels"))
