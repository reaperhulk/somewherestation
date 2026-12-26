extends RefCounted

# Each established town can send one delegation between openings.
# Only settled trips consume stock or a town's turn.
var collected := false
var used := 0
var pending := -1
var aboard := -1
var load_count := 0
var sponsor := -1
# For each sponsoring town, remember the first neighbour visited.
# The second departure belongs to the original sponsor’s turn.
var waiting := [-1,-1,-1]
# A town's first completed circuit signs its last stop for both tours.
# This survives the per-building reset of trading turns.
var partners := [-1,-1,-1]

func restore_partners(c,data):
	if not data is Array or data.size()!=3: return
	for owner in 3:
		var town = data[owner]
		if town is int and town in range(3) and town!=owner and c.built.slice(0,8).count(owner)>=2:
			partners[owner] = town

func proposed(owner: int,key: int) -> int:
	if partners[owner]>=0: return partners[owner]
	return key%3 if waiting[owner]>=0 else 3-owner-key%3

# Reuse a projected railway, never the live timetable or its records.
func estimate(v,owner := -1,town := -1) -> Array:
	var t = v.tour.get_script().new()
	t.linked = v.tour.linked.duplicate()
	t.prepare(v)
	if owner>=0: t.partners[owner] = town
	var ordinary: int = t.remaining([0,0])
	t.select_schedule(true)
	return [ordinary,t.remaining([0,0])]


func pack(c) -> Array:
	var data := [c.built.size(),used,collected]
	if waiting.max()>=0: data.append(waiting)
	return data

func clear():
	collected = false
	used = 0
	pending = -1
	aboard = -1
	load_count = 0
	sponsor = -1
	waiting = [-1,-1,-1]

func towns(c) -> int:
	var mask := 0
	if c.built.size()<9:
		for i in 3:
			if c.built.count(i)>=2: mask |= 1<<i
	return mask

func remaining(c,draft: Array,town: int) -> int:
	var runs := 0
	for n in range(c.built.size(),9):
		if n==c.built.size() and used&(1<<town): continue
		if draft.slice(0,n).count(town)>=2: runs += 1
	return runs

func restore(c,data):
	clear()
	if data is Array and data.size() in [2,3,4] and data[0]==c.built.size() and data[1] is int and (data[1]&towns(c))==data[1]:
		used = data[1]
		collected = data.size()>=3 and data[2] is bool and data[2] and towns(c)!=0
		if data.size()==4 and data[3] is Array and data[3].size()==3:
			for i in 3:
				var first = data[3][i]
				if used&(1<<i) and first is int and first in range(3) and first!=i: waiting[i] = first

func routes(c) -> Array:
	var result := []
	var mask := towns(c)
	for a in 3:
		if mask&(1<<a):
			for b in 3:
				if a!=b: result.append(3*a+b)
	return result

func amount(c,a: int) -> int:
	return mini(6,c.built.count(a)+1)

func reason(s,key: int) -> String:
	var c = s.council
	var a := key/3
	if used&(1<<a): return "Sent"
	if c.stock[a]<2: return "Need 2 "+c.GOODS[a]
	return booking(s,key)

func circuit_routes(c) -> Array:
	var result := []
	for a in 3:
		if not towns(c)&(1<<a): continue
		var b: int = waiting[a]
		if b>=0: result.append([a,3*b+3-a-b])
		elif not used&(1<<a):
			for first in 3:
				if first!=a: result.append([a,3*a+first])
	return result

func circuit_amount(c,a: int,key: int) -> int:
	return amount(c,a) if waiting[a]>=0 else 2 if c.built.count(key%3)>=2 else 1

func supply(c,town: int,units := 1) -> String:
	return "%d "%units+("hand" if town==2 and units==1 else c.GOODS[town])

func circuit_reason(s,a: int,key: int) -> String:
	if [a,key] not in circuit_routes(s.council): return "Unavailable"
	if waiting[a]<0 and not s.council.stock[a]: return "Need "+supply(s.council,a)
	return booking(s,key)

func booking(s,key: int) -> String:
	if (s.done&3 and s.manifest!=[key/3,key%3]) or s.district.pledge>=0 or s.album.selected>=0 or s.parcels.handcar>=0: return "Booked"
	return ""

func arrive(s,line: int,gain: Array,notes: Array):
	aboard = -1
	load_count = 0
	var owner := sponsor
	sponsor = -1
	var key := pending
	pending = -1
	if key<0: return
	var c = s.council
	var a := key/3
	var b := key%3
	var held := circuit_reason(s,owner,key) if owner>=0 else (reason(s,key) if key in routes(c) else "Unavailable")
	if held or s.manifest!=[a,b] or c.orders.corridor(c,a,b)!=line:
		notes.append("Peddler    •    Trade held at the depot")
		return
	aboard = key
	if owner>=0:
		load_count = circuit_amount(c,owner,key)
		gain[b] += load_count
		var label: String = c.NAMES[owner]+" circuit    •    +"+supply(c,b,load_count)
		if waiting[owner]<0:
			used |= 1<<owner
			c.stock[owner] -= 1
			waiting[owner] = b
			notes.append(label+"    /    Spent "+supply(c,owner)+". Next    "+c.NAMES[b]+" → "+c.NAMES[3-owner-b])
		else:
			waiting[owner] = -1
			if partners[owner]<0:
				partners[owner] = b
				notes.append(label+"    /    Tour pact    •    "+c.NAMES[owner]+" guests carry "+c.NAMES[b]+" freight")
			else:
				notes.append(label+"    /    Both neighbours served")
		return
	load_count = amount(c,a)
	used |= 1<<a
	c.stock[a] -= 2
	gain[b] += amount(c,a)
	notes.append("Peddler    •    "+c.NAMES[a]+" traded 2 "+c.GOODS[a]+" for %d "%amount(c,a)+c.GOODS[b])

func drive(ui,key: int,owner := -1):
	var s = ui.s
	if not s.celebrated: return
	if owner>=0:
		if ui.page!="trade_circuit" or circuit_reason(s,owner,key): return
	elif ui.page!="peddler" or key not in routes(s.council) or reason(s,key): return
	sponsor = owner
	pending = key
	ui.chapter.depart(key)
	var cab = ui.game.driver
	if not cab:
		pending = -1
		sponsor = -1
	elif cab.junction: cab.choose(2)

func keypress(ui,code: int):
	if ui.page in ["trade_circuit","circuit_tour"]:
		if code==KEY_T:
			ui.open("trade_circuit" if ui.page=="circuit_tour" else "circuit_tour")
			return
		if ui.page=="circuit_tour":
			if code==KEY_ESCAPE: ui.open("trade_circuit")
			return
		if code in [KEY_ESCAPE,KEY_R]: ui.open("peddler")
		elif code-KEY_1 in range(circuit_routes(ui.s.council).size()):
			var row: Array = circuit_routes(ui.s.council)[code-KEY_1]
			drive(ui,row[1],row[0])
		return
	if code==KEY_R:
		ui.open("trade_circuit")
		return
	if code==KEY_ESCAPE:
		ui.open("council")
		return
	var keys := routes(ui.s.council)
	if code-KEY_1 in range(keys.size()): drive(ui,keys[code-KEY_1])

func page(ui):
	ui.sheet.add_theme_constant_override("separation",4)
	var c = ui.s.council
	ui.heading("Peddler trains    /    "+c.name_for(c.goal()))
	ui.copy("Two works let a town send one trading party before the next opening. Spend two supplies from its stores. Bring back one per work plus one, up to six, alongside the usual freight.").custom_minimum_size.x = 735
	ui.label(ui.sheet,"Stores    /    "+c.quantities(c.stock)+"    •    Need    /    "+c.quantities(c.missing(c.goal())),17,ui.INK,true)
	var keys := routes(c)
	for i in keys.size():
		var key: int = keys[i]
		var a := key/3
		var b := key%3
		var line: int = c.orders.corridor(c,a,b)
		var gain: Array = c.yield_for(line)
		gain[b] += amount(c,a)
		var left: Array = c.planned_price(c.goal())
		for j in 3: left[j] = maxi(0,left[j]-c.stock[j]-gain[j]+(2 if j==a else 0))
		var why := reason(ui.s,key)
		var label: String = "%d    "%(i+1)+c.NAMES[a]+" → "+c.NAMES[b]+"    /    2 "+c.GOODS[a]+" for %d "%amount(c,a)+c.GOODS[b]
		label += "\n"+c.NAMES[line]+"    •    "+(why if why else "Still needed    /    "+c.quantities(left) if left.max() else "All supplies ready")
		var button = ui.button(ui.sheet,label,drive.bind(ui,key),ui.GREEN if left.max() else ui.RED)
		button.disabled = not why.is_empty()
		button.tooltip_text = "Total delivery    /    "+c.quantities(gain)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	var n := 3-waiting.count(-1)
	ui.button(row,"R    Trade circuits"+("    /    %d waiting"%n if n else ""),keypress.bind(ui,KEY_R),ui.RED if n else ui.GREEN)
	if ui.game.mesa_line:
		ui.button(row,"M    High Mesa    /    "+("Sightseeing" if collected else "Collect supplies"),ui.game.mesa_line.open.bind(ui),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Esc    Council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func circuit_page(ui):
	var c = ui.s.council
	ui.heading("Trade circuits    /    "+c.name_for(c.goal()))
	ui.sheet.add_theme_constant_override("separation",4)
	ui.copy("Spend one supply and the sponsor’s turn for two trains. The first stop sends one extra supply, or two if it has two works. The second sends a full load. Finish before the next opening.").custom_minimum_size.x = 790
	ui.label(ui.sheet,"Stores    /    "+c.quantities(c.stock)+"    •    Need    /    "+c.quantities(c.missing(c.goal())),17,ui.INK,true)
	var legs := circuit_routes(c)
	if not legs: ui.copy("All traders have returned. Open the next work to renew their turns.")
	for i in legs.size():
		var owner: int = legs[i][0]
		var key: int = legs[i][1]
		var a := key/3
		var b := key%3
		var start: bool = waiting[owner]<0
		var other := 3-owner-b
		var extra := circuit_amount(c,owner,key)
		var line: int = c.orders.corridor(c,a,b)
		var gain: Array = c.yield_for(line)
		gain[b] += extra
		var left := [0,0,0]
		var cost: Array = c.planned_price(c.goal())
		for j in 3: left[j] = maxi(0,cost[j]-c.stock[j]-gain[j]+int(start and j==owner))
		var why := circuit_reason(ui.s,owner,key)
		var title: String = "%d    "%(i+1)+c.NAMES[owner]+("    →    " if start else "    /    Finish    •    "+c.NAMES[a]+" → ")+c.NAMES[b]+"    +"+supply(c,b,extra)
		if start: title += "    →    "+c.NAMES[other]+"    +%d "%amount(c,owner)+c.GOODS[other]
		var next: String = "Spend "+supply(c,owner) if start else "Paid"
		var need: String = why if why else "After this train    /    Need "+c.quantities(left) if left.max() else "Supplies ready"
		var button = ui.button(ui.sheet,title+"\n"+c.NAMES[line]+"    /    "+next+"    •    "+need,drive.bind(ui,key,owner),ui.GREEN if start else ui.RED)
		button.disabled = not why.is_empty()
		button.tooltip_text = "This train brings "+c.quantities(gain)+". The next opening ends unfinished circuits."
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"T    First finish signs the last stop    /    Compare tours",keypress.bind(ui,KEY_T),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Esc    Direct trades",keypress.bind(ui,KEY_ESCAPE),ui.INK)

# Each row assumes its sponsor goes first. All first deliveries share
# the same wagon graph. Never prepare or rearrange the live sidings.
func winter_offers(v,legs: Array) -> Dictionary:
	var yard = v.winter
	yard.prepare(v)
	yard.fit_store(v)
	var offers := {}
	for leg in legs:
		var owner: int = leg[0]
		if offers.has(owner): continue
		yard.job = owner
		yard.tracks = yard.initial(v,owner)
		var counts := []
		for partner in [-1,0,1,2]:
			yard.pact_partner = partner
			counts.append(yard.workshop_route(v.built[0]).moves if partner!=owner else -1)
		offers[owner] = counts
	return offers

func tour_page(ui):
	var c = ui.s.council
	var v = preload("res://works_plan.gd").new().projected(c)
	var base := estimate(v)
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Circuit pacts    /    Closing trains and winter")
	ui.copy("The first circuit each town finishes signs its last stop permanently. That town’s guests can carry the last stop’s freight free on either tour. Later circuits keep the pact.").custom_minimum_size.x = 790
	ui.label(ui.sheet,("Saved plan" if c.sites else "Balanced forecast")+"    /    Fewest trains now    •    Tour %d    /    Charter %d"%base,18,ui.GREEN,true)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation",18)
	grid.add_theme_constant_override("v_separation",8)
	ui.sheet.add_child(grid)
	for title in ["Circuit","Guests","Freight","Tour","Charter","Winter"]:
		ui.label(grid,title,17,ui.GREEN,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var legs := circuit_routes(c)
	var winter := winter_offers(v,legs)
	for i in legs.size():
		var a: int = legs[i][0]
		var key: int = legs[i][1]
		var b := proposed(a,key)
		var offer := estimate(v,a,b)
		var mark: String = "%d    "%(i+1)+("Signed" if partners[a]>=0 else "Finish" if waiting[a]>=0 else "Via "+c.NAMES[key%3])
		ui.label(grid,mark,17,ui.INK)
		ui.label(grid,c.NAMES[a],17,ui.INK)
		ui.label(grid,c.NAMES[b],17,ui.INK)
		for j in 2:
			ui.label(grid,str(offer[j]),17,ui.RED if offer[j]<base[j] else ui.INK,true)
		var counts: Array = winter[a]
		ui.label(grid,"%d → %d"%[counts[0],counts[b+1]],17,ui.RED if counts[b+1]<counts[0] else ui.INK,true)
	for a in 3:
		if partners[a]>=0: ui.label(ui.sheet,"Signed    /    "+c.NAMES[a]+" guests carry "+c.NAMES[partners[a]]+" freight",16,ui.GREEN,true)
	ui.copy("Winter assumes the guests’ town gets the first delivery. Trains with the workshop alone → with the option to swap rear wagons with its partner. Other crews can cut this further.").custom_minimum_size.x = 790
	ui.copy("Red numbers save departures. A town with no works sends no tour freight.")
	ui.button(ui.sheet,"Esc    Back to circuits    /    Choose the numbered train there",keypress.bind(ui,KEY_ESCAPE),ui.INK)
