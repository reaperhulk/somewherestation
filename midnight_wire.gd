extends RefCounted

const WATCH := ["The depot key","The last crossing","First light"]
const TOOLS := ["Forge rods","Canal gates","Stage ropes"]
const RULES := [
	"Each key flips its switch and the next one to the right.",
	"Each key flips its switch and every switch to its left.",
	"Left keys also flip their mirror. Others act alone."
]

const INVITE := [
	"The storm took down four wires. The stationmaster sends you out with a brass key and a roll of copper.",
	"Two crews are still on the grade. Send the all-clear before the relief train leaves.",
	"Three lamps left. The families at the far stations have been awake all night, waiting for news."
]
const ANSWERS := [
	"Marta taps back from the forge. Every member of the night shift is accounted for.",
	"Inés sets out a hot breakfast. Down the line, nine windows throw squares of light across the snow.",
	"Mr. Bell reads the names aloud. At the last one, the whole platform starts to clap."
]
var celebration := false
var visits := []
var gold := 0
var pending := -1
var loan := -1
var letters := preload("res://wire_letters.gd").new()
# One borrowed mechanism per advanced watch. Store the actual lamp index
# and supplier, so visiting in a different order never changes a replay.
var borrowed := [-1,-1,-1]
var makers := [-1,-1,-1]

func supplier(c,index: int) -> int:
	var watch := index/3
	return makers[watch] if borrowed[watch]==index else equipment(c.built,watch)

func eligible(c,town: int,watch: int,maker: int) -> bool:
	if watch not in [1,2] or maker not in range(3) or maker==equipment(c.built,watch): return false
	if maker==town: return c.built.count(town)>=2
	return preload("res://feeder_returns.gd").signer(c.mail.networks[town]>>10,maker)>=0

func offer(c,town: int,index: int,maker: int) -> bool:
	return index>=3 and index==next(town) and borrowed[index/3]<0 and eligible(c,town,index/3,maker)

func pack() -> Array:
	var data := [visits,gold]
	if borrowed.max()>=0: data.append([borrowed,makers])
	return data

func equipment(sites: Array,watch: int) -> int:
	return sites[3*watch] if watch>0 else -1

func unlocked(c) -> bool:
	return c.mail.delivered.size()==3 and c.outings.count()==3 and c.water.served.size()==3 and c.winter.supplied.size()==3

func available(c) -> bool:
	return unlocked(c) and c.finished() and c.outings.host<0 and c.water.job<0 and c.mail.job<0 and c.clocks.active<0

func restore(c,data: Variant):
	if not unlocked(c) or not data is Array or data.size() not in [2,3]: return
	if not data[0] is Array or data[0].size()>9: return
	for i in data[0].size():
		var town = data[0][i]
		if not town is int or town not in range(3) or town in data[0].slice(i/3*3,i): return
	visits = data[0].duplicate()
	if data[1] is int and data[1]>=0 and data[1]<(1<<visits.size()): gold = data[1]
	if data.size()!=3 or not data[2] is Array or data[2].size()!=2: return
	for row in data[2]:
		if not row is Array or row.size()!=3: return
	for watch in [1,2]:
		var index = data[2][0][watch]
		var maker = data[2][1][watch]
		if not index is int or index<3*watch or index/3!=watch or index>=visits.size(): continue
		if maker is int and eligible(c,visits[index],watch,maker):
			borrowed[watch] = index
			makers[watch] = maker

func bonus(town: int) -> int:
	var n := 0
	for i in visits.size():
		if visits[i]==town and gold&(1<<i): n += 1
	return n

func sponsors(c) -> Array:
	return [c.winter.supplied[0],c.outings.sponsor,c.water.served[0],c.mail.delivered[0]]

func relief(c,index: int,town := -1) -> String:
	if town>=0 and c.mail.riders.earned&(1<<town): return c.NAMES[town]+" post"
	if index<=0: return ""
	var last: int = visits[index-1]
	return c.NAMES[last] if c.built.count(last)>=3 else ""

func next(town: int) -> int:
	var n := visits.size()
	return n if n<9 and town not in visits.slice(n/3*3) else -1

func start(ui,town: int,index: int,maker := -1):
	var c = ui.s.council
	if not available(c) or ui.s.done&3 or town not in range(3): return
	if index!=next(town) and (index not in range(visits.size()) or visits[index]!=town): return
	if index<0: return
	if maker>=0 and not offer(c,town,index,maker): return
	loan = maker
	pending = index
	ui.chapter.board.choose(ui,town)
	pending = -1
	loan = -1

func settle(c,town: int,index: int,perfect: bool,maker := -1) -> String:
	if index==next(town) and index>=0:
		if maker>=0 and offer(c,town,index,maker):
			borrowed[index/3] = index
			makers[index/3] = maker
		visits.append(town)
		celebration = visits.size()==9
	if index not in range(visits.size()) or visits[index]!=town: return ""
	if perfect: gold |= 1<<index
	c.report = c.NAMES[town]+"    •    "+("Gold lamp" if gold&(1<<index) else "Wire restored")+"    /    %d of 9"%visits.size()
	if visits.size()==9: c.report = "First light    •    All nine lamps are burning"
	return c.report

func read_lamps(ui):
	if not visits or ui.game.site_work or ui.game.moving: return
	ui.game.site_work = preload("res://lamp_visit.gd").new()
	ui.game.site_work.begin(ui.game,visits.size()-1)

func visit(ui):
	ui.close()
	var g = ui.game
	g.leave_porch()
	g.reset_view()
	g.focus = Vector3(-1,1.98,6.26)
	g.yaw = .09
	g.pitch = .51
	g.distance = 6.85*maxf(1.,1.68/g.get_viewport().get_visible_rect().size.aspect())
	g.sunset = true
	g.update_view()

func page(ui):
	var c = ui.s.council
	var n := visits.size()
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading("Midnight wire    /    %d of 9 lamps"%n)
	if n==9:
		ui.copy(ANSWERS[visits.back()])
		ui.copy("At dawn the stationmaster hangs the last lamp. Every colour remembers which town answered, in the order you reached them.")
	else:
		ui.copy(INVITE[n/3])
		ui.copy("Choose a local. In the cab, cross pairs of wires to connect matching seasons. The train waits for you. Send the message, then brake on gold.")
	if n<9 and n%3==0:
		ui.copy("Your first stop this watch supplies a night garden and earns its freight bonus. Choose the equipment below.")
	else:
		ui.copy("Each gold lamp earns $1 more for every future smooth local stop there. Replay a lit lamp to improve it.")
	for watch in 3:
		var active := watch==n/3
		var head: String = WATCH[watch]
		if watch:
			var supplier := equipment(c.built,watch)
			head += "    /    "+c.NAMES[supplier]+" "+TOOLS[supplier].to_lower()+"    •    Work %d"%(watch*3+1)
			if borrowed[watch]>=0: head += "    •    Loan to "+c.NAMES[visits[borrowed[watch]]]
		ui.label(ui.sheet,head+("    •    Choose the next station" if active else ""),17,ui.RED if active else ui.GREEN,true)
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for town in 3:
			var slot := visits.slice(watch*3,watch*3+3).find(town)
			var index := watch*3+slot if slot>=0 else n
			var title: String = c.NAMES[town]
			if slot>=0: title += "    /    Replay\nLamp %d    •    "%[index+1]+("Gold" if gold&(1<<index) else "Lit")
			elif active: title = "%d    "%[town+1]+title+"\n%d switches"%(5+watch*2)+("   •   Sends crew" if c.built.count(town)>=3 else "")
			else: title += "\nWaiting"
			if active and slot<0 and c.mail.riders.earned&(1<<town): title = "%d    "%(town+1)+c.NAMES[town]+"\n%d switches    •    Post crew"%(5+watch*2)
			if active and n%3==0: title = "%d    "%(town+1)+c.NAMES[town]+"\n"+["Send two barrels","Feed both banks","Pump uphill"][town]
			var b: Button = ui.button(row,title,start.bind(ui,town,index),ui.INK if slot>=0 else ui.GREEN)
			if active and n%3==0:
				var route: Array = c.coach.shuttle.endpoints(town,watch)
				b.tooltip_text = c.ditch.night.RULES[town]+" Earn up to $3 more on freight here and a Last coach shuttle to "+c.ditch.NAMES[route[1]]+"."
			b.custom_minimum_size.x = 252
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = not available(c) or (slot<0 and not active)
	if not available(c): ui.copy("Finish the current seasonal job or clock run to take the wire train.")
	elif n<9:
		var crew := relief(c,n)
		if crew: ui.copy(crew+" sent a relief crew. Use the fewest active keys and they can earn gold for you.")
		elif c.mail.riders.earned: ui.copy("Choose a post crew and solve in the fewest active keys. Esc lets them earn gold on arrival.")
		else: ui.copy("Visit a town with three works to get a relief crew for the next train.")
	else: ui.copy("The first town in each season sets the wire order. Each stop changes the next switchboard.")
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	if c.mail.delivered: ui.button(tools,"P    Borrow tools" if n>=3 and n<9 and borrowed[n/3]<0 else "P    Post letters",letters.read.bind(ui,c.mail.delivered.front()),ui.GREEN)
	if visits: ui.button(tools,"See the depot lamps",visit.bind(ui),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if visits: ui.button(tools,"L    Read replies",read_lamps.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(tools,"Back to council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
