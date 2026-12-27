extends RefCounted

const Guide = preload("res://home_guide.gd")
const WORK = preload("res://booking_preview.gd").WORK
const CLOCK_YAW := [.38,PI-.29,.54]
const CLOCK_CENTER := Vector3.UP*1.32
const PRICE := 90
const FEE := 3
const LOAD := [[0],[3,5],[2]]
const UNLOAD := [[1,2],[0,2],[4,5]]
const ROUTES := [
	"Iron    /    Red Bluff alone, then another town alone",
	"Apples    /    Two stops via Cottonwood, then west or Bend alone",
	"Crew    /    Silver Bend alone, then two stops via the Bend"
]
const GOODS := ["iron","apples","the crew"]
var sisters := preload("res://sister_plan.gd").new()
var choices := preload("res://freight_choices.gd").new()
var target := -1
var pending := -1
var focus := -1
var partner := -1
var loaded := false
var candidate := -1
# Each pair uses the bit of the town it leaves out. Two positive
# project dates with a stage guest identify a completed double stop,
# even after the register turns over. Split orders have negative dates.
var links := 0
var pioneer := -1

var double_stage := 0
var stage_hub := -1
var loan_from := -1
# The preferred supplier followed by nine sites. A pin never grants a road.
var bay_draft := []

func restore_bay(data):
	bay_draft = []
	if partner<0 or not data is Array or data.size()!=10: return
	for town in data:
		if not town is int or town not in range(3): return
	if data[0]==partner: return
	for i in 9:
		if (data[i+1]==data[3])!=(i%3==2): return
	bay_draft = data.duplicate()

func pinned_home() -> int:
	return bay_draft[3] if bay_draft and loan_from==bay_draft[0] else -1

var driver_badges := 0
var road_pin := -1
var trained_road := -1
var express_from := -1
var express_to := -1

# The day-one party and freight can be recovered after the register rolls
# over. A same-town train or a missed flag has no shared coach.
func read_pioneer(s):
	pioneer = opening_line(s,true)

func opening_line(s,require_link := false) -> int:
	for a in 3:
		if s.charter.dates[a*3]!=1: continue
		for b in 3:
			if a==b or (require_link and not linked(a,b)): continue
			if s.charter.early_freight[3*b]==1 or (s.charter.stage_guests&(1<<(3*a)) and s.seats.days[3*b]==1):
				return s.council.orders.corridor(s.council,a,b)
	return -1

# Day-one freight travels independently of the stage and its reloads.
func pioneer_source(c,line: int) -> int:
	if pioneer<3 or c.built.size()>=9: return -1
	if pioneer==3 and (line==0 or line==1): return 1-line
	if pioneer==4 and line==4: return 1
	return -1

func pioneer_units(c,source: int) -> int:
	if pioneer==3: return 1+int(c.built.count(source)>=2)
	return 2+int(c.built.count(0)>=2)+int(c.built.count(2)>=2)

func pioneer_note(c,line: int) -> String:
	var source := pioneer_source(c,line)
	if source<0: return ""
	var name := "Fence trade" if pioneer==3 else "Band supper"
	return name+"    •    +%d "%pioneer_units(c,source)+c.GOODS[source]

# The source must have its own Pioneer bench. Only the six neighbouring
# works send school requests to the market.
func school_supplier(c,school: int,source: int) -> bool:
	return pioneer>=0 and school!=source and school!=c.home and school in c.built and c.MASK[pioneer]&(1<<source) and c.built.count(source)>=2

func school_town() -> int:
	if trained_road<0: return -1
	var town := trained_road%3
	if trained_road<3: return town if stage_hub==town else -1
	if trained_road<6: return town if double_stage and stage_source(town)>=0 else -1
	return town if express_to==town else -1

# On day two the reverse ticket finishes the split order and a second
# work for the town that lent its spare bay.
static func express_offer(book) -> int:
	for a in 3:
		if book.dates[3*a]!=1 or book.dates[3*a+1]!=2: continue
		if -2 in [book.dates[0],book.dates[3],book.dates[6]]: return a
	return -1

func read_waybills(book):
	links = 0
	double_stage = 0
	stage_hub = -1
	loan_from = -1
	express_from = -1
	express_to = -1
	var origin := express_offer(book)
	var last := 0
	var guest := -1
	var skipped := -1
	var dates := {}
	for i in 9:
		if not book.stage_guests&(1<<i) or book.dates[i]<3: continue
		for j in 9:
			if j/3!=i/3 and book.dates[j]==book.dates[i]:
				var bit := 1<<(3-i/3-j/3)
				# A second service date on the same road pays for two places.
				if dates.has(bit) and dates[bit]!=book.dates[i]: double_stage |= bit
				if origin>=0 and j==3*origin+2:
					express_from = origin
					express_to = i/3
				dates[bit] = book.dates[i]
				links |= bit
				if book.dates[i]>last:
					last = book.dates[i]
					guest = i/3
					skipped = 3-i/3-j/3
	# On a complete triangle, the last roadside party keeps the stage.
	if links==7: stage_hub = guest
	elif skipped>=0 and book.dates[3*skipped]==1:
		# Both flags served after the absent third town finished its work.
		# This identifies the loan without another field in the save.
		var done := absi(book.dates[3*skipped+2])
		if done and done<last: loan_from = guest

func copy_roads(other):
	driver_badges = other.driver_badges
	links = other.links
	pioneer = other.pioneer
	double_stage = other.double_stage
	stage_hub = other.stage_hub
	loan_from = other.loan_from
	express_from = other.express_from
	express_to = other.express_to

# A large stage meets the through train which skips its own town.
# A doubled road instead brings each local goods from the opposite end.
func stage_source(line: int) -> int:
	if express_from>=0 and line==express_to: return express_from
	if line in range(3,6) and stage_hub==5-line: return stage_hub
	if double_stage and line in range(3):
		for other in 3:
			if other!=line and double_stage & (1<<(3-line-other)): return other
	return -1

func stage_line(source: int) -> int:
	for line in 6:
		if stage_source(line)==source: return line
	return -1

func stage_load(c,line: int) -> Array:
	var cargo := [0,0,0]
	var source := stage_source(line)
	if source>=0 and c.built.size()<9:
		cargo[source] = 4 if c.built.count(source)>=2 else 2
		if driver_badges & (1<<line): cargo[source] += 1
	return cargo

func stage_note(c,line: int) -> String:
	var source := stage_source(line)
	if source<0 or c.built.size()>=9: return ""
	return c.NAMES[source]+" stage    •    +"+c.quantities(stage_load(c,line))

func linked(a: int,b: int) -> bool:
	return a>=0 and b>=0 and a!=b and bool(links&(1<<(3-a-b)))

func roadside_crew(line: int) -> bool:
	# Lines 3–5 skip towns 2–0 respectively. Links use the skipped town bit.
	return line in range(3,6) and bool(links&(1<<(5-line)))

func reloads(town: int) -> bool:
	return host<0 and linked(partner,town) and not visits[town]

func neighbors(c,source: int) -> String:
	var names := []
	for i in 3:
		if linked(source,i) and not visits[i]: names.append(c.NAMES[i])
	return " or ".join(names)

var visits := [0,0,0]
var host := -1
const NOTES := [
	["","Inés sent back a pattern for an iron post. She measured it in stacked apple crates.","Mr. Bell wants a dial large enough to read from the back of the bandstand."],
	["Marta put the first apple crate under the forge clock so the apprentices would remember to stop for dinner.","","The players have taken to sharing an apple before the curtain. Half each, on the stroke of ten."],
	["Two stagehands stayed behind to help Marta hoist the bell. Someone will have to fetch them.","The crew painted numbers on twelve empty crates to try out a clock face for Inés.",""]
]
const REPLIES := [
	["","The clock stands six crates high. Inés winds it with the same key she uses on the cider press.","Mr. Bell lowered his baton. The clock struck ten and the drummer came in exactly on the beat."],
	["At noon the apprentices shut the forge doors together. Marta had already set the pies out to cool.","","The company has a new rule. The curtain waits for the last apple to be cut."],
	["The stagehands asked to stay. You can hear the bell they hung all the way down the canyon.","Inés saved the crate marked twelve. The smallest picker stands on it to wind the clock.",""]
]

func restore(s,data):
	read_waybills(s.charter)
	read_pioneer(s)
	if not data is Array or data.size() not in [3,4,5] or s.day<2: return
	if not data[0] is int or not data[1] is int or not data[2] is bool: return
	if data[0] in range(3) and s.stamps[data[0]]<3: focus = data[0]
	if data[1] in range(3) and s.stamps[data[1]]==3:
		partner = data[1]
		loaded = data[2] and s.council.built.size()<9
		if loaded and s.council.home<0:
			# An advance load requires a roadside project after signing.
			loaded = false
			for i in 9:
				if i/3!=partner and s.charter.dates[i]>absi(s.charter.dates[partner*3+2]) and not s.charter.stage_guests&(1<<i):
					loaded = true
					break

		if data.size()>=4 and s.council.home>=0 and s.integers(data[3],3,0):
			var counts: Array = data[3]
			if counts[partner]==0 and counts.max()<=2 and counts.count(2)<=1 and counts[0]+counts[1]+counts[2]<s.day:
				visits = counts.duplicate()
				host = visits.find(2)

	var source := partner if partner>=0 else focus
	if data.size()==5 and source>=0 and data[4] is int and data[4] in range(3) and data[4]!=source and host<0 and s.council.built.size()<9:
		target = data[4]

func return_load(s,pair: Array) -> bool:
	return (partner>=0 and not loaded and s.council.home<0 and not s.celebrated
		and pair[1]==partner and pair[0] in range(3) and pair[0]!=partner
		and s.stamps[pair[0]]<3 and not s.charter.held[pair[0]])

func route_to(town: int) -> Array:
	if partner<0 or town<0 or town==partner or host>=0: return []
	var route := []
	var drop := town+4 if partner==2 else town
	for delivery in range(visits[town],2):
		if delivery==visits[town]:
			if not loaded: route.append(LOAD[partner][0])
		elif not reloads(town): route.append(LOAD[partner][0])
		route.append(drop)
	return route

func complete(s,town: int,notes: Array):
	if s.stamps[town]==2:
		sisters.restore(s,sisters.pinned)
		var line: int = s.charter.sister_line(s.council)
		if line>=3 and s.council.MASK[line]&(1<<town):
			notes.append("Sister towns    /    "+s.council.NAMES[line]+"    •    After choosing home, stop on gold twice for supplies.")
	if focus!=town or s.stamps[town]!=3: return
	focus = -1
	if partner<0:
		partner = town
		notes.append(s.TOWNS[town]+" signed a permanent freight contract.")

func choose(ui,i: int):
	var s = ui.s
	if s.stamps[i]<3:
		focus = -1 if i==focus else i
		target = -1
	else: return
	ui.close()
	ui.game.store_progress()

func hire(ui,i: int):
	var s = ui.s
	if partner>=0 or s.stamps.min()!=3 or s.funds<PRICE: return
	s.funds -= PRICE
	target = pending
	partner = i
	ui.close()
	ui.game.store_progress()

func picks_up(line: int) -> bool:
	return partner>=0 and line in LOAD[partner]

func destination(line: int) -> int:
	if not loaded or line not in UNLOAD[partner]: return -1
	return line-4 if partner==2 else line

func loan_source(c,line: int) -> int:
	return loan_from if c.home>=0 and c.built.size()<9 and partner>=0 and loan_from>=0 and line==5-loan_from else -1

func loan_note(c) -> String:
	return c.NAMES[loan_from]+" sends +2 "+c.GOODS[loan_from]+" on every "+c.NAMES[5-loan_from]+" during construction."

func apply(c,line: int,cargo: Array):
	if loan_source(c,line)>=0: cargo[loan_from] += 2
	var town := destination(line)
	if town<0: return
	cargo[partner] += 2
	cargo[town] += 2

func arrive(c,line: int,notes: Array):
	if loan_source(c,line)>=0: notes.append(loan_note(c))
	var town := destination(line)
	if town>=0:
		loaded = reloads(town)
		if loaded: notes.append(c.NAMES[town]+" reloaded the spare bay. Deliver again to win the clock here, or take the load to the other town.")
		if host<0:
			visits[town] += 1
			if visits[town]==2:
				host = town
				target = -1
			notes.append(NOTES[partner][town] if host<0 else REPLIES[partner][town])
		notes.append("Freight exchange with "+c.NAMES[town]+"    /    +2 "+c.GOODS[partner]+" and +2 "+c.GOODS[town])
	elif not loaded and picks_up(line):
		loaded = true
		notes.append("Aboard from "+c.NAMES[partner]+"    /    "+GOODS[partner])

func tip(c,line: int) -> String:
	if partner<0 or c.built.size()>=9: return ""
	if loan_source(c,line)>=0: return loan_note(c)
	if picks_up(line) and not loaded: return "Collect "+GOODS[partner]+" for "+c.NAMES[partner]
	var town := destination(line)
	if reloads(town): return c.NAMES[town]+"    •    First delivery + free reload"
	if town>=0 and host<0: return ("Win the clock for " if visits[town] else "First clock delivery to ")+c.NAMES[town]
	if town>=0: return "Freight exchange    •    +2 "+c.GOODS[partner]+" and +2 "+c.GOODS[town]
	return ""

func page(ui):
	var s = ui.s
	var c = s.council
	ui.sheet.add_theme_constant_override("separation",6)
	var hiring: bool = partner<0 and s.stamps.min()==3
	ui.heading("Town plans" if partner<0 else "Freight partner    /    "+s.TOWNS[partner])
	if hiring:
		ui.copy("All three towns are built. Choose one permanent freight partner for $%d. You have $%d."%[PRICE,s.funds])
	elif partner<0:
		ui.copy("Put a town’s train first. Finish its third project while prioritized to sign it as your permanent freight partner for free. Switch anytime until then.")
	else:
		ui.copy("Send freight to "+s.TOWNS[partner]+" with passengers for another town to earn $%d extra. In winter its local shunts are free."%FEE)
	if partner<0:
		var first := preload("res://flag_stops.gd").sponsor(s)
		if first>=0 and s.stamps[first]<3 and s.stamps.max()<3:
			ui.copy("Sign "+s.TOWNS[first]+" first to lend its spare bay to the other two towns. Keep both neighbours unfinished.")
		else: ui.copy("Partner freight with other passengers pays +$%d. Your partner shunts its wagons free in winter."%FEE)
	elif loan_from>=0 and c.built.size()<9:
		ui.copy(loan_note(c))
	if c.built.size()<9:
		if loaded:
			ui.copy("Aboard    /    "+GOODS[partner]+"    →    "+c.NAMES[UNLOAD[partner][0]]+" or "+c.NAMES[UNLOAD[partner][1]]+". Earn two supplies from each town.")
		elif sisters.available(s):
			var label := "S    Sister towns    /    Open two projects together for supplies and a winter crew"
			if sisters.pinned>=3:
				var trips: int = sisters.itinerary(s).size()
				label = "S    ♥    Continue "+c.NAMES[sisters.pinned]+("    /    Open together today" if trips==1 else "    /    %d trips left"%trips)
			ui.button(ui.sheet,label,sisters.begin.bind(ui),ui.RED if sisters.pinned>=3 else ui.GREEN)
		elif s.charter.sister_line(c)>=3:
			var line: int = s.charter.sister_line(c)
			var step := "Choose home, then stop on gold twice" if c.home<0 else "Two gold stops earn extra supplies"
			ui.button(ui.sheet,"♥    View "+c.NAMES[line]+" nameboard    /    "+step,ui.view.bind(ui.game.sister_view),ui.GREEN)
		else:
			ui.copy("Choose a home separately. Each partner route then earns +2 supplies per town.")
	for i in 3:
		var n: int = s.stamps[i]
		var title: String = s.TOWNS[i]+"    /    %d of 3"%n
		var next: String = "   •   ".join(WORK[i])
		var action := "Freight partner" if partner==i else "Complete"
		if n<3:
			next = WORK[i][n]+"    →    "+ui.chapter.REWARDS[i][n]
			action = "Clear priority" if focus==i else "Prioritize"
		elif hiring: action = "Review contract    /    $%d"%PRICE
		if c.built.size()<9 and (partner==i or (partner<0 and (hiring or n<3))):
			next += "\n"+ROUTES[i]
			if host<0 and neighbors(c,i): next += "\nFree first reload at "+neighbors(c,i)
		if target>=0 and i in [partner,focus]: action += "    ★ "+s.TOWNS[target]
		var callback := confirm.bind(ui,i) if hiring else choose.bind(ui,i)
		var clock: bool = partner==i and (s.celebrated or Guide.Early.active(s)) and c.home>=0 and (host>=0 or c.built.size()<9)
		if clock:
			action = ("Clock letter" if s.level<4 else "Visit the clock") if host>=0 else "Run for the clock"
			callback = ui.open.bind("exchange")
		var b: Button = ui.button(ui.sheet,title+"    •    "+action+"\n"+next,callback,ui.GREEN if i in [focus,partner] else ui.INK)
		b.disabled = n==3 and not hiring and not clock
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("h_separation",18)
		b.add_theme_constant_override("icon_max_width",150)
		var photo := AtlasTexture.new()
		photo.atlas = load("res://art/home_"+Guide.PHOTOS[i]+".jpg")
		photo.region = Guide.CROPS[i]
		b.icon = photo
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	if partner<0 and c.built.size()<9:
		ui.button(footer,"F    Compare partners and clock towns",choices.begin.bind(ui)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ui.game.stage_stop:
		ui.button(footer,"D    Drive stage",ui.game.take_reins)
		ui.button(footer,"V    Stage road",ui.game.stage_stop.visit.bind(ui.game),ui.RED)
	ui.button(footer,"Back to the railway",ui.close,ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func confirm(ui,i: int,town := -1):
	pending = town
	candidate = i
	ui.open("freight_contract")

func contract(ui):
	var i := candidate
	ui.heading("Sign with "+ui.s.TOWNS[i]+"?")
	ui.copy("This permanent partner shunts its siding free in winter. Only freight for "+ui.s.TOWNS[i]+" with passengers for another town earns the extra $%d."%FEE)
	if pending>=0: ui.copy("Aim for the clock in "+ui.s.TOWNS[pending]+". Your deliveries decide the winner.")
	if neighbors(ui.s.council,i):
		ui.copy("Before the clock is won, your first delivery to "+neighbors(ui.s.council,i)+" reloads the spare bay for free.")
	ui.button(ui.sheet,"Sign permanently    /    $%d"%PRICE,hire.bind(ui,i),ui.RED).disabled = ui.s.funds<PRICE
	ui.button(ui.sheet,"Compare towns",ui.open.bind("town_plans"),ui.INK)

func forecast(c,town: int) -> Array:
	# Keep all booked orders, engine qualifications and the transfer yard.
	# Only the two towns sharing the post clock change.
	var v = preload("res://works_plan.gd").new().projected(c)
	return schedule(v,town)

func schedule(v,town: int) -> Array:
	var original: int = v.plans.host
	v.plans.host = town
	var t = v.tour.get_script().new()
	t.linked = v.tour.linked.duplicate()
	t.prepare(v)
	v.plans.host = original
	var regular: int = t.remaining([0,0])
	t.select_schedule(true)
	return [regular,t.remaining([0,0])]

func change_target(ui):
	if partner<0 or host>=0 or ui.s.council.built.size()>=9: return
	var options := [-1,(partner+1)%3,(partner+2)%3]
	target = options[(options.find(target)+1)%3]
	ui.game.store_progress()
	ui.open("exchange")

func journal(ui):
	var c = ui.s.council
	ui.heading("The post clock    /    "+c.NAMES[partner])
	if host>=0:
		var line: int = c.orders.corridor(c,partner,host)
		ui.copy(NOTES[partner][host])
		ui.copy(REPLIES[partner][host]+" The clock gives "+c.NAMES[host]+" a free wagon pull on every winter job.")
		ui.copy("On the closing tour, "+c.NAMES[line]+" takes the single stops for "+c.NAMES[partner]+" and "+c.NAMES[host]+". Booked work orders keep their routes.")
		var time := "    /    %d o’clock"%(12-c.clocks.left[host]) if c.clocks.active>=0 or c.clocks.awards else ""
		ui.button(ui.sheet,"See the clock in "+c.NAMES[host]+time,visit.bind(ui))
	else:
		ui.sheet.add_theme_constant_override("separation",4)
		ui.copy("Deliver twice before work nine. The winner gets a free wagon pull each winter job and pairs its locals with "+c.NAMES[partner]+" on the tour.")
		ui.copy("Fewest trains with today’s orders. "+("Using your nine works plan." if c.sites else "Keeping the next work and balancing later sites."))
		for line in UNLOAD[partner]:
			var town: int = line-4 if partner==2 else line
			var trips := forecast(c,town)
			var shared: int = c.orders.corridor(c,partner,town)
			ui.label(ui.sheet,c.NAMES[town]+"   %d / 2    •    "%visits[town]+c.NAMES[shared]+"    /    Tour %d    •    Charter %d"%trips,17,ui.RED,true)
			if visits[town]: ui.copy(NOTES[partner][town])
			elif reloads(town): ui.copy(c.NAMES[line]+"    •    Free reload. Repeat this train to win or deliver elsewhere.")
			else: ui.copy("Deliver on the "+c.NAMES[line]+" service.")
	if host<0 and c.built.size()<9:
		var aim := "No town pinned" if target<0 else "%s    •    %d trains left"%[c.NAMES[target],route_to(target).size()]
		ui.button(ui.sheet,"P    Change clock plan    /    "+aim,change_target.bind(ui),ui.INK)
	if c.winter.job<0 and not c.winter.supplied:
		ui.button(ui.sheet,"W    Compare winter trains and save a delivery order",ui.open.bind("clock_study"),ui.INK)
	if c.built.size()<9:
		ui.label(ui.sheet,("Deliver " if loaded else "Collect ")+GOODS[partner],18,ui.INK,true)
		for line in (UNLOAD[partner] if loaded else LOAD[partner]):
			var action: String = "Drive "+c.NAMES[line]
			if loaded:
				var town := destination(line)
				action += "    /    "+("Award clock to " if host<0 and visits[town] else "Deliver to ")+c.NAMES[town]
				if reloads(town): action += " + free reload"
			var lock: String = Guide.Early.blocked(ui.s,line) if Guide.Early.active(ui.s) else ""
			if lock: action = c.NAMES[line]+"    /    "+lock
			if target>=0 and line==route_to(target).front(): action += "    ★"
			ui.button(ui.sheet,action,drive.bind(ui,line)).disabled = not lock.is_empty()
	ui.button(ui.sheet,"Back to town plans",ui.open.bind("town_plans"),ui.INK)

func drive(ui,line: int):
	if Guide.Early.active(ui.s):
		Guide.Early.drive(ui,line)
		return
	ui.close()
	ui.chapter.board.choose(ui,line)

func visit(ui):
	var game = ui.game
	game.build_exchange_clock()
	ui.close()
	game.leave_porch()
	game.reset_view()
	game.focus = game.exchange_clock.position+CLOCK_CENTER
	game.yaw = CLOCK_YAW[host]
	game.pitch = .27 if host==2 else .18
	game.distance = 5.65
	game.update_view()
