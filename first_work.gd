extends RefCounted

# The first work owns the equipment. The player can reassign its destination
# between trains. Packed crates stay at the shed, crews finish their shift.
const TITLES := ["Forge siding","Fruit reserve","Relief crews"]
const PROMISE := ["Extra wagon on one through line","Save fruit for a later local","Alternate locals for extra supplies"]
const STORY := [
	"Marta has a spare set of points. Pick a through line from Red Bluff and she’ll send an extra wagon from the far end on every run.",
	"Inés sets aside one crate on each train calling at Cottonwood. Send the chosen local to collect the entire reserve. Changing the destination keeps the fruit.",
	"Mr. Bell has two crews to share. Alternate the Silver Bend local with the chosen local in either order. Each change of shift brings all three supplies. Changing the destination starts a fresh shift."
]
var target := -1
var reserve := 0
var last := -1

func active(c) -> bool:
	return c.built.size() in range(1,9) and target in range(3) and target!=c.built[0]

func assign(c,town: int) -> bool:
	if c.built.size() not in range(1,9) or town not in range(3) or town==c.built[0]: return false
	if target!=town: last = -1
	target = town
	return true

func capacity(c) -> int:
	return 3+c.built.count(1)

func restore(c,data):
	if not data is Array or data.size()!=3 or not data.all(func(i): return i is int): return
	if not assign(c,data[0]): return
	if c.built[0]==1: reserve = clampi(data[1],0,capacity(c))
	if c.built[0]==2 and data[2] in [2,target]: last = data[2]

func bonus(c,line: int) -> Array:
	var extra := [0,0,0]
	if not active(c): return extra
	match c.built[0]:
		0:
			if line==c.orders.corridor(c,0,target): extra[target] = 1+c.built.count(0)
		1:
			if line==target: extra[1] = reserve
		2:
			if line in [2,target] and last>=0 and line!=last:
				extra = [1,1,1]
				extra[target] += c.built.count(2)-1
	return extra

func arrive(c,line: int):
	if not active(c): return
	match c.built[0]:
		1:
			if line==target: reserve = 0
			elif c.MASK[line]&2: reserve = mini(capacity(c),reserve+1)
		2:
			if line in [2,target]: last = line

func status(c) -> String:
	if not active(c): return "Choose a destination"
	match c.built[0]:
		0: return c.NAMES[c.orders.corridor(c,0,target)]+"    +"+c.quantities(bonus(c,c.orders.corridor(c,0,target)))
		1: return "%d / %d crates for "%[reserve,capacity(c)]+c.NAMES[target]
	return "Start at either local" if last<0 else "Next local    /    "+c.NAMES[2 if last==target else target]

func set_route(ui,town: int):
	if not assign(ui.s.council,town): return
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("first_work")

func page(ui):
	var c = ui.s.council
	var owner: int = c.built[0]
	ui.heading(c.WORKS[owner][0]+"    /    "+TITLES[owner])
	ui.copy(STORY[owner])
	ui.copy("Your first workplace runs this service through construction of the ninth work. Each additional work in "+c.NAMES[owner]+" "+["adds one more supply per wagon.","makes room for one more crate.","adds one more supply from the chosen town."][owner])
	for town in 3:
		if town==owner: continue
		var title: String = c.NAMES[town]
		match owner:
			0: title += "    /    "+c.NAMES[c.orders.corridor(c,owner,town)]+"    +%d "%(1+c.built.count(owner))+c.GOODS[town]
			1: title += "    /    Local collects up to %d food"%capacity(c)
			2: title += "    /    Alternate with Silver Bend"
		var b = ui.button(ui.sheet,title+("    •    Selected" if town==target else ""),set_route.bind(ui,town),ui.RED if town==target else ui.GREEN)
		b.disabled = town==target
	ui.label(ui.sheet,status(c),18,ui.GREEN,true)
	if active(c):
		ui.copy("Total supplies on arrival    /    "+c.name_for(c.goal())+" needs "+c.quantities(c.missing(c.goal())) if c.missing(c.goal()).max() else "Supplies ready for "+c.name_for(c.goal()))
		var preferred := target
		if owner==0: preferred = c.orders.corridor(c,0,target)
		if owner==1 and not reserve: preferred = 1
		if owner==2 and last==target: preferred = 2
		for i in 2:
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			for j in 3:
				var line := i*3+j
				ui.chapter.board.line_button(ui,row,line)
				var b = row.get_child(-1)
				if line==preferred: b.name = "FirstDeparture"
				if bonus(c,line).max(): b.text = "★  "+b.text
		ui.label(ui.sheet,"★    Includes the first workplace’s extra supplies",16,ui.INK)
	ui.button(ui.sheet,"Valley council",ui.open.bind("council"),ui.INK)
