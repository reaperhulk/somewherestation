extends RefCounted

# Three editions per buyer: a shared depot, or either neighbour's return
# coach. The two spare station bits in the route solver hold the bench.
const FIRST := 12
const FOUNDERS := 21
const END := 24
const RULES := [
	"Visit Red Bluff to hitch the forge coach. Three can leave together. Every other departure seats one.",
	"Call at Cottonwood, then run one trip to unload the fruit. The next trip seats three. Returning to the orchard restarts the count.",
	"Three can ride to the next show. Each time you reach it, the company moves on to the next town, even if you ran empty."
]
var previous_fleet := 0
var best := [0,0,0,0,0,0,0,0,0,0,0,0]
var gold := [false,false,false,false,false,false,false,false,false,false,false,false]
const REQUEST := [
	"The forge is printing a directory. Take the proofs to both neighbours before the ink sets.",
	"Bring the orchard baskets to the foundry. The night shift has never tasted a peach straight off the tree.",
	"Ada has a bell for the stage. Nell knows who can tune it before the curtain rises.",
	"The orchard owes both towns a harvest supper. Take the borrowed tables back before dawn.",
	"The company is touring the orchard. Fetch the scenery and find a stage between the rows.",
	"Carry the first steel span to the packing shed. Three people want to walk across together.",
	"The river lights are ready. Deliver invitations on both lines and bring the singers home.",
	"Nell has made a little press. Take it to the theatre to print tonight’s playbills.",
	"Bring the fruit sellers to the last show. Their children have saved them the front row."
]

static func index(c,buyer: int) -> int:
	var source: int = c.outings.terminal(c)
	return FIRST+buyer*3+(0 if c.outings.stage(c)>=0 else posmod(source-buyer,3))

static func unlocked(c,job: int) -> bool:
	if job not in range(FIRST,END): return false
	if job>=FOUNDERS: return c.built.size()==9 and job==FOUNDERS+c.built[0]
	var buyer := (job-FIRST)/3
	return index(c,buyer)==job and c.orders.post_lines(c,buyer)!=0

static func initial(job: int) -> int:
	if job>=FOUNDERS: return 2 if job==FOUNDERS+2 else 0
	return 0 if job%3==0 else ((job-FIRST)/3+job%3)%3

static func spoke(job: int,phase: int) -> int:
	return 3 if phase==2 else ((job-FIRST)/3+1+phase)%3

static func carries(job: int,phase: int,a: int,b: int) -> bool:
	if job>=FOUNDERS: return b==phase if job==FOUNDERS+2 else phase==1
	var buyer := (job-FIRST)/3
	if job%3==0:
		var end := spoke(job,phase)
		return (a==buyer and b==end) or (a==end and b==buyer)
	return a==phase and b==(initial(job) if phase==buyer else buyer)

static func advance(job: int,phase: int,a: int,b: int) -> int:
	if job==FOUNDERS: return int(b==0)
	if job==FOUNDERS+1: return 2 if b==1 else maxi(0,phase-1)
	if job==FOUNDERS+2: return (phase+1)%3 if b==phase else phase
	if job%3==0: return (phase+1)%3
	return b if carries(job,phase,a,b) else phase

static func rule(w,phase: int) -> String:
	if w.job==FOUNDERS+2: return "3 seats to "+w.STOPS[phase]+"    /    Next show in "+w.STOPS[(phase+1)%3]
	if w.job>=FOUNDERS:
		if phase==1: return "3 seats on this trip    /    Choose a destination"
		if phase==2: return "1 seat    /    Unloading fruit    •    3 seats next trip"
		return "1 seat    /    Call at "+w.STOPS[w.job-FOUNDERS]+" for the extra coach"
	var buyer: int = (w.job-FIRST)/3
	if w.job%3==0:
		return "3 seats    "+w.STOPS[buyer]+" ⇄ "+w.STOPS[spoke(w.job,phase)]+"    •    Next    "+w.STOPS[buyer]+" ⇄ "+w.STOPS[spoke(w.job,(phase+1)%3)]
	var other: int = initial(w.job) if phase==buyer else buyer
	return "Extra coach at "+w.STOPS[phase]+"    •    3 seats to "+w.STOPS[other]+" from there"

func record(job: int,n: int,par: int):
	var i := job-FIRST
	if not best[i] or n<best[i]: best[i] = n
	gold[i] = best[i]==par

func premium(i: int) -> int:
	if not best[i]: return 0
	return (2 if gold[i] else 1)*(2 if i%3 else 1)

func local_fee(town: int) -> int:
	var i := FOUNDERS-FIRST+town
	return (6 if gold[i] else 3) if town in range(3) and best[i] else 0

func fee(a: int,b: int) -> int:
	if a not in range(3) or b not in range(3) or a==b: return 0
	var amount := 0
	for town in [a,b]:
		var other: int = b if a==town else a
		for edition in [0,posmod(other-town,3)]:
			var i: int = town*3+edition
			amount += premium(i)
	return amount

func restore(c,w,data):
	if not data is Array or data.size() not in [9,END-FIRST]: return
	for i in data.size():
		if not data[i] is int or data[i]<=0 or not unlocked(c,FIRST+i): continue
		w.begin(c,FIRST+i)
		if data[i]>=w.par: record(FIRST+i,data[i],w.par)
		w.begin(c,-1)

func key(ui,code: int):
	if code in [KEY_ESCAPE,KEY_T]: ui.open("last_coach")
	elif code==KEY_4:
		var c = ui.s.council
		if c.built.size()==9: c.coach.start(ui,FOUNDERS+c.built[0])
	elif code==KEY_O: ui.open("freight_links")
	elif code in range(KEY_1,KEY_4):
		var c = ui.s.council
		var buyer := code-KEY_1
		if c.outings.stage(c)<0 and c.outings.terminal(c)==buyer: return
		c.coach.start(ui,index(c,buyer))

func page(ui):
	var c = ui.s.council
	var w = c.coach
	var shared: bool = c.outings.stage(c)>=0
	ui.heading("Works evenings    /    "+("Shared depots" if shared else c.NAMES[c.outings.terminal(c)]+" return coach"))
	ui.copy("The three-seat service rotates every trip, even on an empty run. Other lines have one seat. Through bookings on either partner line earn $1 extra, or $2 for gold." if shared else "The extra coach starts at the supplier. It carries three between the partners and stays where you leave it. Other trips seat one. Through bookings on this line earn $2 extra, or $4 for gold.").custom_minimum_size.x = 800
	var trial = w.get_script().new()
	for row in c.orders.Links.routes(c):
		var job := index(c,row.buyer)
		var i := job-FIRST
		var title: String = "%d    "%(row.buyer+1)+c.NAMES[row.buyer]+"    /    "+w.TITLES[job]
		var ready := unlocked(c,job)
		if ready:
			trial.begin(c,job)
			title += "    •    Gold in %d"%trial.par
			if best[i]: title += "    /    "+("Gold" if gold[i] else "Best %d"%best[i])
			ui.copy(w.LETTERS[job] if best[i] else REQUEST[i])
		elif row.blocked>=0: title += "    •    No orders left at "+c.NAMES[row.blocked]
		else: title += "    •    Send "+c.orders.shipment(row.next,c.orders.sent[row.next].size())+" from "+c.NAMES[row.next]
		ui.button(ui.sheet,title,key.bind(ui,KEY_1+row.buyer),ui.GREEN).disabled = not ready
	var town: int = c.built[0]
	var night := FOUNDERS+town
	trial.begin(c,night)
	var title: String = "4    First work    /    "+c.NAMES[town]+"    •    "+w.TITLES[night]+"    /    Gold in %d"%trial.par
	if local_fee(town): title += "    •    Best %d    /    Local +$%d"%[best[night-FIRST],local_fee(town)]
	else: title += "    •    Local +$3 or +$6 for gold"
	ui.copy(w.LETTERS[night] if local_fee(town) else RULES[town])
	var invite = ui.button(ui.sheet,title,key.bind(ui,KEY_4),ui.RED)
	invite.tooltip_text = RULES[town]+" Finish for +$3 on the local, or +$6 for gold."
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	ui.button(links,"O    Review freight partnerships",key.bind(ui,KEY_O),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(links,"Esc    Last coach",key.bind(ui,KEY_ESCAPE),ui.INK)
