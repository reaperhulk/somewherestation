extends RefCounted

# Each established town can send one delegation between openings.
# Only settled trips consume stock or a town's turn.
var collected := false
var used := 0
var pending := -1
var aboard := -1

func clear():
	collected = false
	used = 0
	pending = -1
	aboard = -1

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
	if data is Array and data.size() in [2,3] and data[0]==c.built.size() and data[1] is int and (data[1]&towns(c))==data[1]:
		used = data[1]
		collected = data.size()==3 and data[2] is bool and data[2] and towns(c)!=0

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
	if (s.done&3 and s.manifest!=[a,key%3]) or s.district.pledge>=0 or s.album.selected>=0 or s.parcels.handcar>=0: return "Booked"
	return ""

func arrive(s,line: int,gain: Array,notes: Array):
	aboard = -1
	var key := pending
	pending = -1
	if key<0: return
	var c = s.council
	var a := key/3
	var b := key%3
	if key not in routes(c) or reason(s,key) or s.manifest!=[a,b] or c.orders.corridor(c,a,b)!=line:
		notes.append("Peddler    •    Trade held at the depot")
		return
	used |= 1<<a
	aboard = key
	c.stock[a] -= 2
	gain[b] += amount(c,a)
	notes.append("Peddler    •    "+c.NAMES[a]+" traded 2 "+c.GOODS[a]+" for %d "%amount(c,a)+c.GOODS[b])

func drive(ui,key: int):
	var s = ui.s
	if ui.page!="peddler" or not s.celebrated or key not in routes(s.council) or reason(s,key): return
	pending = key
	ui.chapter.depart(key)
	var cab = ui.game.driver
	if not cab: pending = -1
	elif cab.junction: cab.choose(2)

func keypress(ui,code: int):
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
		var left: Array = c.price(c.goal())
		for j in 3: left[j] = maxi(0,left[j]-c.stock[j]-gain[j]+(2 if j==a else 0))
		var why := reason(ui.s,key)
		var label: String = "%d    "%(i+1)+c.NAMES[a]+" → "+c.NAMES[b]+"    /    2 "+c.GOODS[a]+" for %d "%amount(c,a)+c.GOODS[b]
		label += "\n"+c.NAMES[line]+"    •    "+(why if why else "Still needed    /    "+c.quantities(left) if left.max() else "All supplies ready")
		var button = ui.button(ui.sheet,label,drive.bind(ui,key),ui.GREEN if left.max() else ui.RED)
		button.disabled = not why.is_empty()
		button.tooltip_text = "Total delivery    /    "+c.quantities(gain)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if ui.game.mesa_line:
		ui.button(row,"M    High Mesa    /    "+("Sightseeing" if collected else "Collect supplies"),ui.game.mesa_line.open.bind(ui),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Esc    Council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
