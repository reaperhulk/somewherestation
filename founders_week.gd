extends RefCounted

# The ordinary markets keep their own scores, targets and school parcels.
# These six specials use the same five physical bays and departure planner.
var best := [0,0,0,0,0,0]
var targets := []
var partners := []
var first := []
var opening := []
var last := -1
const LETTERS := [
	"The glazier hung the first pane in the depot. By noon every child had left a nose print.",
	"They ran the new press by hand. The very first sheet still has the printer’s thumb in the corner.",
	"The photographer asked us to stand still. Only the engine managed it.",
	"At dusk the paper birds came down from the rafters. Each carried a message for somebody at home.",
	"The brass band rode on the roof of the brake van. We heard the last song all the way across the valley.",
	"The supper ran late. They saved a place for the crew and kept the coffee hot on the footplate."
]

func unlocked(m) -> bool:
	return m.supplier>=0 and not 0 in m.best

func guild() -> bool:
	return partners[0]==partners[1]

func prepare(c,m):
	if targets or not unlocked(m): return
	partners = c.built.slice(0,2)
	opening = m.opening+[m.supplier]
	if not guild(): opening.append(c.home)
	# Start with the service bypassing the
	# corresponding founder, then home. Reverse the cycle on nights 4–6.
	for i in 6:
		var order: Array = [partners[0],partners[1],c.home]
		if guild(): order[1] = 3-c.home-partners[0]
		first.append(c.MASK.find(7^(1<<order[i%3 if i<3 else 5-i])))
		targets.append(m.search(6+i,m.supplier,opening)[0])

func returns_for(line: int) -> Array:
	if not guild(): return partners
	var skipped := 5-line
	return [skipped,skipped]

func cargo(m,line: int) -> String:
	var goods := returns_for(line)
	if guild(): return "2 "+m.GOODS[goods[0]]
	return m.GOODS[goods[0]]+" + "+m.GOODS[goods[1]]

func fee(town: int) -> int:
	var n := 0
	for i in 6:
		if best[i] and partners[i%2]==town: n += 2 if best[i]==targets[i] else 1
	return n

func restore(c,m,data):
	if not unlocked(m) or not data is Array or data.size()!=2: return
	if not data[0] is Array or data[0].size()!=6 or not data[1] is int: return
	prepare(c,m)
	for i in 6:
		var n = data[0][i]
		if not n is int or n<0 or (n and n<targets[i]): return
	best = data[0].duplicate()
	if data[1] in range(6) and best[data[1]]: last = data[1]

func record(c,m,notes: Array):
	last = m.job-6
	if not best[last] or m.runs<best[last]: best[last] = m.runs
	var town: int = partners[last%2]
	c.report = m.DAYS[m.job]+"    /    %d trains"%m.runs+("    •    Gold" if m.runs==targets[last] else "")
	notes.append(LETTERS[last])
	notes.append(c.NAMES[town]+" freight now earns +$%d from Founders’ Week."%fee(town))
	m.begin(-1)

func start(ui,index: int):
	var m = ui.s.council.markets
	if not unlocked(m) or not m.available(ui.s.council) or m.job>=0 or index not in range(6): return
	prepare(ui.s.council,m)
	m.begin(6+index)
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("market_days")

func page(ui):
	var c = ui.s.council
	var m = c.markets
	if not unlocked(m): return
	prepare(c,m)
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Founders’ Week    /    %d of 6"%(6-best.count(0)))
	var rule: String = "Guild trains bring back two crates from the town they skip." if guild() else "Home adds one "+m.GOODS[c.home].to_lower()+". Co-op trains return with "+cargo(m,3)+"."
	ui.copy(c.NAMES[m.supplier]+" adds one "+m.GOODS[m.supplier].to_lower()+" at dawn. "+rule+" Make the listed delivery first, then the other two in either order. The last train comes home empty.")
	ui.copy(LETTERS[last] if last>=0 else "Earn a model building each evening. Gold adds a rooftop flag. Take the evenings in any order.")
	ui.label(ui.sheet,"Earn $1 per freight booking for the sponsor, $2 for gold.",17,ui.GREEN,true)
	for i in 6:
		var score := "Gold in %d"%targets[i]
		if best[i]: score = "Gold  ✓" if best[i]==targets[i] else "Best %d / %d"%[best[i],targets[i]]
		var title: String = "%d    "%(i+1)+m.DAYS[i+6]+"    /    "+c.NAMES[first[i]]+" first    •    "+score+"    /    "+c.NAMES[partners[i%2]]
		var b = ui.button(ui.sheet,title,start.bind(ui,i),ui.RED if i==best.find(0) else ui.GREEN)
		if i==best.find(0): b.name = "NextChapter"
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if m.hospital.unlocked(m):
		var next = ui.button(row,"V    Valley Hospital",ui.open.bind("valley_hospital"),ui.RED)
		next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		next.name = "NextChapter"
	if best.max() and ui.game.headgate:
		ui.button(row,"T    Model village",ui.game.headgate.toys.village.visit.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Esc    The Sunday book",ui.open.bind("sunday_book"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
