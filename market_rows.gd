extends RefCounted

# The three ditches follow the western, eastern and bend railways.
# A local pulls both water cars. Through trains drop one at each stop.
const Orchard = preload("res://orchard.gd")
const ROW := ["West","East","Bend"]
const NEED := [3,5,4,6,3,6]
const MARKETS := [3,5]
const LETTERS := [
	["Marta set a red apple on every anvil. The apprentices all took lunch at once.","Mr. Bell tucked one apple under each seat. The room smelled of autumn before the curtain rose."],
	["The machinists sent a tin pie plate back on the tender. Someone scratched the recipe underneath.","The school choir sang for its supper. The last slice went to the boy who turned the pages."],
	["The night shift baked a tray of apples in the cooling brick oven. The morning crew left orders for more.","Mrs. Reed filled the lobby with little paper sacks. The children saved the seeds for spring."]
]
var trees := [] # Two varieties and two destinations per row.
var water := []
var ribbons := 0
var plan := []
var choice := -1
var note := ""

func available(c) -> bool:
	return c.home==1 and trees.size()<3 and c.built.size()>=trees.size()*3

func variety(i: int) -> int:
	return i*2+trees[i]/2

func fruit(i: int) -> String:
	return Orchard.FRUIT[variety(i)]

func peak(i: int) -> int:
	return NEED[variety(i)]

func market(i: int) -> int:
	return MARKETS[trees[i]%2]

func buyer(i: int) -> int:
	return (trees[i]%2)*2

func sold(a: Array,line: int,i: int) -> bool:
	return market(i)==line and a[i]>=peak(i)

func step(c,a: Array,line: int) -> Array:
	var b := a.duplicate()
	for i in trees.size():
		if sold(a,line,i): b[i] = 0
		elif c.MASK[line]&(1<<i): b[i] = mini(peak(i)+1,b[i]+(2 if line<3 else 1))
	return b

func goods(c,a: Array,line: int) -> Array:
	var out := [0,0,0]
	for i in trees.size():
		if not sold(a,line,i): continue
		out[buyer(i)] += 1
		if a[i]==peak(i): out[buyer(i)] += 1+trees[i]/2+c.built.count(buyer(i))/3
	return out

func pay(c,a: Array,line: int) -> int:
	var total := 0
	for i in trees.size():
		if sold(a,line,i):
			total += 3 if a[i]>peak(i) else 7+trees[i]/2*4+c.built.count(buyer(i))
	return total

func loads(line: int) -> bool:
	if line==1: return true
	for i in trees.size():
		if line==market(i) and (ribbons&(1<<i) or water[i]==peak(i)): return true
	return false

func fare(town: int) -> int:
	var total := 0
	for i in trees.size():
		if ribbons&(1<<i) and buyer(i)==town: total += 2
	return total

func arrive(c,line: int,notes: Array) -> int:
	if not trees or line<0: return 0
	if plan:
		if line==plan.front(): plan.pop_front()
		else: plan.clear()
	var money := pay(c,water,line)
	var deliveries := []
	for i in trees.size():
		if not sold(water,line,i): continue
		var fresh: bool = water[i]==peak(i)
		var first: bool = fresh and not ribbons&(1<<i)
		if fresh: ribbons |= 1<<i
		deliveries.append(fruit(i)+(" ribbon" if first else (" fresh" if fresh else " jam")))
		if first: notes.append(LETTERS[i][trees[i]%2])
	water = step(c,water,line)
	note = ""
	if money:
		var message := ", ".join(deliveries)+"    +$%d"%money
		notes.append(message)
		c.report = message
	return money

func pack() -> Array:
	return [trees,water,ribbons,plan]

func restore(c,data: Variant):
	if c.home!=1 or not data is Array or data.size()!=4: return
	if not data[0] is Array or data[0].size()>mini(3,1+c.built.size()/3): return
	if not data[1] is Array or data[0].size()!=data[1].size(): return
	if not data[2] is int or data[2] not in range(1<<data[0].size()): return
	for i in data[0].size():
		var tree = data[0][i]
		if not tree is int or tree not in range(4): return
		if not data[1][i] is int or data[1][i] not in range(NEED[2*i+tree/2]+2): return
	trees = data[0].duplicate()
	water = data[1].duplicate()
	ribbons = data[2]
	if trees and data[3] is Array and data[3].size()<=12 and data[3].all(func(n): return n is int and n in range(6)):
		plan = data[3].duplicate()

func select(ui,id: int):
	choice = id
	ui.open("market_plant")

func plant(ui):
	var c = ui.s.council
	if not available(c) or choice not in range(4): return
	trees.append(choice)
	water.append(0)
	choice = -1
	c.report = fruit(trees.size()-1)+" planted    •    Plan a market train"
	ui.game.refresh()
	edit(ui,-1)

func planting(ui):
	var c = ui.s.council
	var row := trees.size()
	if not available(c): return
	ui.heading("Plant the "+ROW[row].to_lower()+" row")
	ui.copy("Choose a permanent buyer. A fresh sale lets its through train load fruit every trip. Each three works in town earn another supply.")
	for i in 4:
		var v := row*2+i/2
		var town := (i%2)*2
		var offer := "%s    /    %d water    →    %s"%[Orchard.FRUIT[v],NEED[v],c.NAMES[town]]
		var pay_text := "$%d"%(7+4*(i/2)+c.built.count(town))
		if c.built.size()<9: pay_text += "    +%d "%(2+i/2+c.built.count(town)/3)+c.GOODS[town]
		ui.button(ui.sheet,offer+"    •    "+pay_text,select.bind(ui,i),ui.RED if choice==i else ui.GREEN)
	if choice>=0:
		ui.button(ui.sheet,"Plant "+Orchard.FRUIT[row*2+choice/2]+" for "+c.NAMES[(choice%2)*2]+" permanently",plant.bind(ui),ui.RED)
	ui.button(ui.sheet,"Back to market",ui.open.bind("market_rows"),ui.INK)

func summary(c) -> String:
	var a := water
	var names := []
	var income := 0
	var picked := [0,0,0]
	for line in plan:
		income += pay(c,a,line)
		var crates := goods(c,a,line)
		for town in 3: picked[town] += crates[town]
		names.append(["West","East","Bend","Limited","Mail","Flyer"][line])
		a = step(c,a,line)
	var result := "%d train%s    /    Fruit +$%d"%[plan.size(),"" if plan.size()==1 else "s",income]
	if picked.max() and c.built.size()<9: result += "    •    "+c.quantities(picked)
	if names.size()>6:
		return result+"\n"+" → ".join(names.slice(0,6))+" →\n"+" → ".join(names.slice(6))
	return result+"\n"+" → ".join(names)

func forecast(c) -> Array:
	var a := water
	for line in plan: a = step(c,a,line)
	return a

func hint(c,a: Array,i: int) -> int:
	if a[i]>=peak(i): return market(i)
	if peak(i)-a[i]>=2: return i
	for line in range(3,6):
		if c.MASK[line]&(1<<i): return line
	return -1

func edit(ui,line: int):
	note = ""
	if line==-1: plan.clear()
	elif line==-2: plan.pop_back()
	elif line in range(6) and plan.size()<12: plan.append(line)
	ui.game.store_progress()
	ui.open("market_rows")

func advise(ui,i: int):
	var c = ui.s.council
	var a := forecast(c)
	note = ("Sell jam to start again" if a[i]>peak(i) else "Try "+fruit(i))+"    /    "+c.NAMES[hint(c,a,i)]
	ui.open("market_rows")

func view(ui,i: int):
	ui.close()
	ui.game.orchard_view(variety(i))

func journal(ui):
	var c = ui.s.council
	ui.heading("Cottonwood    /    Market letters")
	for i in trees.size():
		var won: bool = ribbons&(1<<i)!=0
		ui.button(ui.sheet,"See "+fruit(i)+"    •    "+c.NAMES[buyer(i)]+("    /    +$2 per passenger" if won else "    /    Ribbon waiting"),view.bind(ui,i))
		if won: ui.copy(LETTERS[i][trees[i]%2]+" "+c.NAMES[market(i)]+" now loads fruit.")
	ui.button(ui.sheet,"Back to market",ui.open.bind("market_rows"),ui.INK)

func display(a: Array,i: int) -> String:
	if a[i]==peak(i): return "Fresh"
	if a[i]>peak(i): return "Jam"
	return "%d / %d"%[a[i],peak(i)]

func caption(c,a: Array,line: int) -> String:
	var names := []
	for i in trees.size():
		if sold(a,line,i): names.append(fruit(i)+(" jam" if a[i]>peak(i) else ""))
	if names.size()>1: return "Sell %d crops"%names.size()
	if names: return "Sell "+names[0]
	for i in trees.size():
		if c.MASK[line]&(1<<i): names.append(ROW[i])
	return ("+"+("2 " if line<3 else "1 ")+" & ".join(names)) if names else "Rest the rows"

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Cottonwood    /    Market trains")
	if not trees:
		ui.copy("Inés has room for three rows. Plant the first today, then another after three and six works. A local brings two water cars to its row. A through train brings one to each row it visits.")
		ui.copy("Your first fresh sale on a line lets that train load fruit on every trip. Each ribbon adds $2 per passenger booking for its town. Late fruit sells for jam.")
	if available(c): ui.button(ui.sheet,"Plant the "+ROW[trees.size()].to_lower()+" row",select.bind(ui,-1),ui.RED)
	if trees:
		ui.copy("Rows show now → after plan. Sell on the named line when Fresh. Extra water makes jam. Click a row for a hint. A detour clears the plan.")
		var a := forecast(c)
		for i in trees.size():
			var label: String = ROW[i]+"    /    "+fruit(i)+"    •    "+c.NAMES[market(i)]+"    /    "+display(water,i)
			if plan: label += "  →  "+display(a,i)
			if ribbons&(1<<i): label += "    ✓"
			ui.button(ui.sheet,label,advise.bind(ui,i),ui.INK)
		var preview := summary(c) if plan else "Choose a train to preview"
		ui.label(ui.sheet,note if note else preview,16,ui.RED,true)
		if plan.size()<12:
			var opts := GridContainer.new()
			opts.columns = 3
			ui.sheet.add_child(opts)
			for line in 6:
				var gain := pay(c,a,line)
				var title: String = c.NAMES[line]+("    +$%d"%gain if gain else "")
				var b: Button = ui.button(opts,title+"\n"+caption(c,a,line),edit.bind(ui,line),ui.RED if gain else ui.GREEN)
				b.custom_minimum_size.x = 208
		if plan:
			ui.button(ui.sheet,"Drive "+c.NAMES[plan[0]]+"    /    "+caption(c,water,plan[0]),ui.chapter.board.choose.bind(ui,plan[0]),ui.RED)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	if plan:
		ui.button(tools,"Undo",edit.bind(ui,-2),ui.INK)
		ui.button(tools,"Clear",edit.bind(ui,-1),ui.INK)
	if trees: ui.button(tools,"Market letters",ui.open.bind("market_letters"),ui.GREEN)
	ui.button(tools,"Back to the railway",ui.close,ui.INK)
