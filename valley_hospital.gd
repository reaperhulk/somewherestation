extends RefCounted

# Each exchange sends its own goods unless the train calls there,
# in which case it makes the same clockwise swap as during construction.
var store := -1
var closing := -1
var hosts := []
var returns := []
var targets := []
var best := [0,0,0,0,0,0]
var last := -1
const LETTERS := [
	"The first bed came in through the window. Dr. Chen says the next shipment should include a wider door.",
	"Inés wrote the soup recipe on a flour sack. The night cook keeps it pinned above the stove.",
	"The first clean sheets dried in a quarter of an hour. They took another hour to fetch back from the mesquite.",
	"Edith printed labels in English and Spanish. The empty jars went home with the children to catch fireflies.",
	"Mr. Bell brought a chair from the theatre. Even the visiting nurse has to buy a ticket from the boy by the door.",
	"The lamp in the porch window is lit. From the train you can see a second light moving from bed to bed."
]

func unlocked(m) -> bool:
	return m.week.unlocked(m) and not 0 in m.week.best

func compare(ui):
	var c = ui.s.council
	var m = c.markets
	if not unlocked(m) or m.job>=0 or best.max() or c.shift.shop.owner<0: return
	hosts.clear()
	returns.clear()
	targets.clear()
	prepare(c,m,store<0)
	ui.open("valley_hospital")

func prepare(c,m,use_store := false):
	if hosts or not unlocked(m): return
	hosts = [c.built[4],c.built[7]]
	store = -1
	closing = -1
	var shop = c.shift.shop
	if use_store and shop.owner>=0:
		store = shop.goods(c,shop.owner)
		hosts[1] = store
		closing = shop.line(c,shop.owner)
		if closing<3: closing = c.orders.corridor(c,closing,store)
	for line in range(3,6):
		var crates := []
		for town in hosts: crates.append((town+int(bool(c.MASK[line]&(1<<town))))%3)
		if store>=0: crates[1] = store
		returns.append(crates)
	for i in 6: targets.append(m.search(12+i,m.supplier,m.opening)[0])

func final_line(day: int) -> int:
	if store>=0 and day%2: return closing
	return [4,3,5,3,5,4][day-12]

func cargo(m,line: int) -> String:
	var items: Array = returns[line-3]
	return m.GOODS[items[0]]+" + "+m.GOODS[items[1]]

func fee(town: int) -> int:
	var amount := 0
	for i in 6:
		if best[i] and hosts[i%2]==town: amount += 2 if best[i]==targets[i] else 1
	return amount

func pack() -> Array:
	return [best,last,store] if store>=0 else [best,last]

func restore(c,m,data):
	if not unlocked(m) or not data is Array or data.size() not in [2,3]: return
	if not data[0] is Array or data[0].size()!=6 or not data[1] is int: return
	if data.size()==3:
		var shop = c.shift.shop
		if shop.owner<0 or not data[2] is int or data[2]!=shop.goods(c,shop.owner): return
	prepare(c,m,data.size()==3)
	for i in 6:
		var n = data[0][i]
		if not n is int or n<0 or (n and n<targets[i]) or (i and n and not data[0][i-1]): return
	best = data[0].duplicate()
	if data[1] in range(6) and best[data[1]]: last = data[1]

func ready(i: int) -> bool:
	return i in range(6) and (not i or best[i-1]>0)

func record(c,m,notes: Array):
	last = m.job-12
	if not best[last] or m.runs<best[last]: best[last] = m.runs
	var town: int = hosts[last%2]
	c.report = m.DAYS[m.job]+" opened    /    %d trains"%m.runs+("    •    Gold" if m.runs==targets[last] else "")
	notes.append(LETTERS[last])
	notes.append(c.NAMES[town]+" passengers now earn +$%d from Valley Hospital."%fee(town))
	m.begin(-1)

func start(ui,i: int):
	var c = ui.s.council
	var m = c.markets
	if not unlocked(m) or not m.available(c) or m.job>=0 or not ready(i): return
	prepare(c,m)
	m.begin(12+i)
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("market_days")

func page(ui):
	var c = ui.s.council
	var m = c.markets
	if not unlocked(m): return
	prepare(c,m)
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Valley Hospital    /    %d of 6 rooms"%(6-best.count(0)))
	ui.copy("Dr. Chen needs a hospital by the railway. Fit out one room at a time. Save the listed train for last. The other two deliveries each bring back a crate from each supplier.")
	if store<0 and hosts[0]==hosts[1]:
		var town: int = hosts[0]
		ui.label(ui.sheet,"Works 5 and 8    /    "+c.NAMES[town]+" sends two "+m.GOODS[town]+"    •    Call there for two "+m.GOODS[(town+1)%3]+" instead",17,m.PAINT[town],true)
	for i in (1 if store>=0 else 0 if hosts[0]==hosts[1] else 2):
		var town: int = hosts[i]
		ui.label(ui.sheet,"Work %d    /    "%[5+3*i]+c.NAMES[town]+" sends "+m.GOODS[town]+"    •    Call there to get "+m.GOODS[(town+1)%3]+" instead",17,m.PAINT[town],true)
	if store>=0:
		ui.label(ui.sheet,"Company store    /    "+c.NAMES[store]+" always sends "+m.GOODS[store]+"    •    "+c.NAMES[closing]+" closes rooms 2, 4 and 6",17,m.PAINT[store],true)
	var choosing: bool = c.shift.shop.owner>=0 and not best.max() and m.job<0
	if choosing:
		var total := 0
		for count in targets: total += count
		ui.copy("Gold in %d trains. Finishing the first room fixes both suppliers and their fares for all six rooms."%total)
	else:
		ui.copy(LETTERS[last] if last>=0 else "The visiting nurse has been sleeping on the last train home. She drew the plans on the back of a timetable.")
	ui.label(ui.sheet,"Each room adds $1 to its sponsor’s passenger fares, $2 for gold.",17,ui.GREEN,true)
	for i in 6:
		var score := "Gold in %d"%targets[i]
		if best[i]: score = "Gold  ✓" if best[i]==targets[i] else "Best %d / %d"%[best[i],targets[i]]
		var text: String = "%d    "%(i+1)+m.DAYS[12+i]+"    /    "+c.NAMES[final_line(12+i)]+" last    •    "+score+"    /    "+c.NAMES[hosts[i%2]]
		var b = ui.button(ui.sheet,text,start.bind(ui,i),ui.RED if i==best.find(0) else ui.GREEN)
		if i==best.find(0): b.name = "NextChapter"
		b.disabled = not ready(i)
		if best[i]: b.tooltip_text = LETTERS[i]
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if choosing:
		ui.button(row,"R    "+("Use work 8" if store>=0 else "Try company store"),compare.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not 0 in best:
		var next = ui.button(row,"N    Night register",ui.open.bind("night_register"),ui.RED)
		next.name = "NextChapter"
		next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if best.max() and ui.game.headgate:
		ui.button(row,"T    Visit hospital",ui.game.headgate.toys.house.visit.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Esc    Founders’ Week",ui.open.bind("founders_week"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
