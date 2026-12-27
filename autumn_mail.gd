extends RefCounted

const NAMES := ["Red Bluff","Cottonwood","Silver Bend","Depot"]
const JOBS := ["The night shift","Orchard catalogue","A touring bill"]
const REQUESTS := [
	"Marta needs signatures for a night crew. Collect all six stamps before her roster goes to press.",
	"Inés is collecting seed orders. Each conductor wants a copy for the families on his line.",
	"Mr. Bell wants a full house. Stamp his playbill for every route and gather the players’ signatures."
]
const REPLIES := [
	"Marta hung a second lamp in the shop. The new hands can read their names from the platform.",
	"Inés kept the envelopes. By spring each one will hold a different kind of seed.",
	"Mr. Bell printed the conductors’ names on the bill. They take their bows from the aisle."
]
const DEPOT := 3
# Low two bits hold the bag location, then six stamps, then signature count.
const START := 3
const END := (4<<8)|255
# Each bag keeps the lines open on its first departure, including
# on replays. Later tour awards cannot invalidate a gold run.
# The low three bits record two-way routes. Older bags lack the clerk
# flag, so restoring them preserves their stamp rules and gold targets.
const CLERK := 8
# Bits 4–6 are spring stamps. Bits 7–9 freeze the qualified wagon crews.
# Bits 10–15 keep the spring junctions that can sign this bag.
const Partners = preload("res://mail_partners.gd")
const Returns = preload("res://feeder_returns.gd")
# Bits 16–17 remember which founding passenger supplied a postmark.
# A depot painting travels only with a letter opened after its outing.
# The building order is permanent by autumn, so one bit fixes the rule.
const PANEL := 1<<18
const RULES := [
	"Both Red Bluff lines run both ways. Leave on either to stamp its local.",
	"Through trains into Cottonwood stamp the local where they started.",
	"Leave Silver Bend with three signatures to collect the fourth.",
	"On through trains the town you leave can sign if it’s next."
]
var special := -1

func extra_local(origin: int,dest: int) -> int:
	if origin==DEPOT or dest==DEPOT: return -1
	if (special==0 and origin==0) or (special==1 and dest==1): return origin
	return -1

func signs(at: int,dest: int) -> bool:
	var count := at>>8
	if special==2: return count==3 and (at&3)==2
	return special==3 and count<4 and dest!=DEPOT and (at&3)==signatures[count]

func special_signature(at: int,dest: int) -> bool:
	return signs(at,dest) and dest!=signatures[at>>8] and dest!=alternate(at) and not (dest==DEPOT and wagon(at)>=0)

var seals := [0,0,0]
var stamp_line := -1

func open_for_stamp(town: int) -> bool:
	return town in range(3) and job!=town and town not in delivered

func seal_line(c,seal: int,cards := 0) -> int:
	if seal==1: return c.built[0]
	if seal!=2: return -1
	var other: int = c.built[1] if c.built[0]!=c.built[1] else c.home
	var line: int = c.orders.corridor(c,c.built[0],other)
	# A postcard on the same line frees the pair to cover the other local.
	return other if cards&(1<<(line-3)) else line

func restore_seals(c,data):
	if not data is Array or data.size()!=3 or c.built.size()!=9: return
	var o = c.outings
	for i in 3:
		if not data[i] is int or data[i] not in [1,2]: continue
		if o.best[i] or (o.host==i and o.charter==o.Pass.ID and o.history): seals[i] = data[i]

var junctions := [-1,-1,-1]
var meets := [0,0,0]
var parcels := preload("res://parcel_routes.gd").new()
var contracts := [-1,-1,-1]
var clerk := -1
var riders := preload("res://post_riders.gd").new()
var receipts := preload("res://freight_receipts.gd").new()
var covers := [-1,-1,-1]
var networks := [0,0,0]
var links := 0
var delivered := []
var best := [0,0,0]
var gold := [false,false,false]
var job := -1
var state := START
var runs := 0
var target := 0
var signatures := []
var office := -1
var routes := []
var pending := -1
var hint := -1
const LIMIT := 16
var planning := false
var plan := []

func unlocked(c) -> bool:
	return c.water.served.size()==3 and c.outings.sponsor>=0 and c.winter.supplied.size()==3 and c.built.size()==9

# Seasonal previews must keep the same cutoff between tour and later orders.
func copy_freight(c,trial):
	trial.tour.post = c.tour.post
	if c.built.size()<9: return
	trial.tour.linked = c.tour.linked.duplicate()
	trial.orders.sent = c.orders.sent.duplicate(true)

func network(c,town := -1) -> int:
	var cards: int = c.outings.cards.mailed[town] if town in range(3) else 0
	var signers: int = c.outings.signers[town] if town in range(3) else 0
	var seal: int = c.mail.seals[town] if town in range(3) else 0
	var panel: int = PANEL if town in range(3) and c.outings.panels&(1<<town) else 0
	return panel | (seal<<16) | (signers<<10) | (c.shift.school.crews<<7) | (cards<<4) | c.tour.post | c.orders.post_lines(c,town) | (CLERK if c.water.served and c.water.served[0]==c.outings.sponsor else 0)

func request(c,town: int) -> Array:
	# One workplace from each building round, then the requesting town.
	var order := []
	for i in 3: order.append(c.built[3*i+(town+i)%3])
	return order+[town]

func alternate(at: int) -> int:
	return junctions[signatures[at>>8]] if at>>8<4 else -1

func prepare(c,town: int,restoring := false):
	job = town
	parcels.handoff = 0
	riders.reset()
	if not restoring and town not in delivered: networks[town] = network(c,town)
	stamp_line = seal_line(c,(networks[town]>>16)&3,(networks[town]>>4)&7)
	special = c.outings.Special.kind(c) if networks[town]&PANEL else -1
	links = networks[town]&7
	if special==0: links |= 3
	meets.fill(0)
	for city in 3:
		junctions[city] = Returns.signer(networks[town]>>10,city)
		if networks[town]&(128<<city):
			meets[city] = 7^(1<<city) if c.built[0]==c.built[1] else 1<<(c.built[0]+c.built[1]-city)
	clerk = c.outings.sponsor if networks[town]&CLERK else -1
	planning = false
	plan = []
	state = START
	runs = 0
	pending = -1
	hint = -1
	office = delivered[0] if delivered and delivered[0]!=town else -1
	signatures = request(c,town)
	routes = [[],[],[],[]]
	for a in 4:
		for b in 4:
			if a==b: continue
			if a==DEPOT and b not in [c.water.served[0],c.outings.sponsor]: continue
			var line: int = c.MASK.find(((1<<a)|(1<<b))&7)
			if line>=3 and b!=(a+1)%3 and c.winter.supplied[2] in [a,b] and not links&(1<<(line-3)): continue
			routes[a].append([b,line])
	target = search(START)[0]

func restore_contracts(c,data):
	if not data is Array or data.size()!=3: return
	for city in 3:
		var town = data[city]
		if not town is int or town not in range(3) or town==city: continue
		if c.built.size()!=9 or (c.built[0]!=c.built[1] and town not in c.built.slice(0,2)): continue
		for i in 3:
			if (i==job or i in delivered) and networks[i]&(128<<city): contracts[city] = town

func wagon(at: int) -> int:
	var index := at>>8
	if index>=4: return -1
	var city: int = signatures[index]
	return city if meets[city]&(1<<(at&3)) else -1

func step(at: int,edge: Array) -> int:
	var town: int = edge[0]
	var stamp: int = 1<<(2+edge[1])
	if town==office or ((at&3)==clerk and town!=DEPOT): stamp |= 1<<(2+town)
	# Grant spring postmarks on departure, retaining START for old bags,
	# rider plans and the opening chart. The bag freezes its own mask.
	if at==START and job>=0:
		stamp |= ((networks[job]>>4)&7)<<5
		if stamp_line>=0: stamp |= 4<<stamp_line
	if special>=0:
		var local := extra_local(at&3,town)
		if local>=0: stamp |= 4<<local
	var next := (at & ~3)|town|stamp
	var index := at>>8
	if index<4 and (signatures[index]==town or junctions[signatures[index]]==town or (town==DEPOT and wagon(at)>=0) or (special>=0 and signs(at,town))): next += 256
	return next

# A state has at most three outgoing services. Keep the first train on
# each shortest path so detours can still get a useful suggestion.
func search(start: int,goal := END) -> Array:
	if start==goal: return [0,-1]
	var seen := {start:true}
	var queue := [[start,0,-1]]
	for item in queue:
		if item[0]==END: continue
		for edge in routes[item[0]&3]:
			var next := step(item[0],edge)
			if seen.has(next): continue
			var first: int = edge[1] if item[2]<0 else item[2]
			if next==goal: return [item[1]+1,first]
			seen[next] = true
			queue.append([next,item[1]+1,first])
	return [-1,-1]

func forecast(c,town: int) -> int:
	var trial = get_script().new()
	trial.delivered = [town]
	trial.networks[town] = network(c,town)
	var total := 0
	for i in 3:
		trial.prepare(c,i)
		total += trial.target
	return total

func fee(a: int,b: int) -> int:
	if not delivered or a==b or delivered.front() not in [a,b]: return 0
	var other: int = b if a==delivered.front() else a
	if other not in delivered: return 0
	return 4+2*int(gold[delivered.front()])+2*int(gold[other])

func pack() -> Array:
	var data := [delivered,best,job,state,runs,plan]
	if networks.max(): data.append(networks)
	if covers.max()>=0: data.append(covers)
	return data

func restore(c,data: Variant):
	if not unlocked(c) or not data is Array or data.size() not in [5,6,7,8]: return
	if not data[0] is Array or data[0].size()>3 or not data[1] is Array or data[1].size()!=3: return
	var check = get_script().new()
	if data.size()>=7:
		if not data[6] is Array or data[6].size()!=3: return
		for i in 3:
			var mask = data[6][i]
			if not mask is int or mask<0 or ((mask>>16)&3)>2 or mask&~network(c,i): return
		check.networks = data[6].duplicate()
	for town in data[0]:
		if not town is int or town not in range(3) or town in check.delivered: return
		check.delivered.append(town)
	for town in 3:
		var score = data[1][town]
		if not score is int: return
		if town not in check.delivered:
			if score!=0: return
			continue
		check.prepare(c,town)
		if score<check.target: return
		check.gold[town] = score==check.target
	networks = check.networks
	if data.size()==8 and data[7] is Array and data[7].size()==3:
		for i in 3:
			var stop = data[7][i]
			if not stop is int or stop not in range(3) or not (networks[i]&CLERK): continue
			if i not in check.delivered and data[2]!=i: continue
			check.prepare(c,i,true)
			for edge in check.routes[check.clerk]:
				if edge[0]==stop: covers[i] = stop
	delivered = check.delivered
	best = data[1].duplicate()
	gold = check.gold
	if not data[2] is int or data[2] not in range(3): return
	if not data[3] is int or data[3]<START or data[3]>=END or not data[4] is int or data[4]<0: return
	check.prepare(c,data[2],true)
	var distance: int = check.search(START,data[3])[0]
	if distance<0 or distance>data[4]: return
	prepare(c,data[2],true)
	state = data[3]
	runs = data[4]
	# Discard only the penciled route if it no longer fits the saved bag.
	if data.size()>=6 and data[5] is Array and data[5] and trace(data[5]):
		plan = data[5].duplicate()
		planning = true

# A line and the current bag location determine a unique destination.
# Build the preview with the very same stamps and signatures as dispatch.
func trace(lines: Array) -> Array:
	if lines.size()>LIMIT or job<0: return []
	var path := [state]
	for line in lines:
		var at: int = path.back()
		if not line is int or at==END: return []
		for edge in routes[at&3]:
			if edge[1]==line:
				path.append(step(at,edge))
				break
		if path.back()==at: return []
	return path

func revise(ui,keep: int):
	if keep<0 or keep>plan.size(): return
	plan.resize(keep)
	if keep<parcels.handoff: parcels.handoff = 0
	hint = -1
	ui.game.store_progress()
	ui.open("autumn_mail")

func send(ui,line: int):
	if job<0 or ui.s.done&3 or pending>=0 or not trace([line]): return
	pending = line
	ui.chapter.board.choose(ui,line)
	if not ui.game.driver: pending = -1

func arrive(c,line: int,notes: Array):
	if job<0 or pending<0: return
	var booked := pending
	pending = -1
	if line!=booked: return
	for edge in routes[state&3]:
		if edge[1]!=line: continue
		if plan:
			if plan.front()==line:
				plan.pop_front()
				parcels.handoff = maxi(0,parcels.handoff-1)
			else:
				plan.clear()
				parcels.handoff = 0
		planning = not plan.is_empty()
		if (state&3)==clerk and line>=3 and not (state&(4<<edge[0])):
			notes.append("The "+NAMES[clerk]+" clerk stamped the "+NAMES[edge[0]]+" local aboard "+c.NAMES[line]+".")
		if edge[0]==alternate(state):
			notes.append("The "+NAMES[signatures[state>>8]]+" party from "+c.outings.EVENTS[job]+" signed at "+NAMES[edge[0]]+".")
		if edge[0]==DEPOT and wagon(state)>=0:
			notes.append("The "+NAMES[wagon(state)]+" wagon crew met the "+NAMES[state&3]+" local and signed at the depot.")
		if special>=0:
			var local := extra_local(state&3,edge[0])
			if local>=0 and not (state&(4<<local)):
				notes.append(c.outings.Special.TITLES[special]+" stamped the "+NAMES[local]+" local.")
			if special_signature(state,edge[0]):
				notes.append(c.outings.Special.TITLES[special]+" collected the "+NAMES[signatures[state>>8]]+" signature.")
		var after := step(state,edge)
		riders.arrive(self,line,after,notes)
		state = after
		runs += 1
		hint = -1
		c.report = "Mail at "+NAMES[state&3]+"    •    %d/4 signed"%(state>>8)
		if state==END:
			if job not in delivered: delivered.append(job)
			if not best[job] or best[job]>runs: best[job] = runs
			gold[job] = best[job]==target
			c.report = JOBS[job]+"    •    %d trains"%runs+("    •    Gold" if runs==target else "")
			if job==delivered[0]: c.report += "    •    Night office at "+NAMES[job]
			notes.append(REPLIES[job])
			job = -1
			state = START
			runs = 0
		notes.append(c.report)
		return

func start(ui,town: int):
	var c = ui.s.council
	if job>=0 or not c.finished() or not unlocked(c) or town not in range(3): return
	prepare(c,town)
	riders.book(self)
	ui.game.store_progress()
	ui.open("autumn_mail")

func key(ui,code: int):
	if job<0: return
	if code==KEY_F:
		parcels.open(ui)
		return
	if code==KEY_R:
		if routes[DEPOT].size()==2 and not (riders.earned&(1<<job)): ui.open("post_riders")
		return
	if code==KEY_C:
		var crew = ui.s.council.dispatcher
		crew.start(ui,crew.Duty.MAIL)
		return
	if code==KEY_P:
		if plan: return
		planning = not planning
		hint = -1
		ui.open("autumn_mail")
		return
	if code==KEY_Z:
		if plan: revise(ui,plan.size()-1)
		return
	if code==KEY_D:
		if plan: send(ui,plan.front())
		return
	var at: int = trace(plan).back()
	if at==END or plan.size()==LIMIT: return
	if code==KEY_H:
		hint = search(at)[1]
		if riders.first>=0:
			var next: int = riders.search(self,riders.first,at,riders.preview(self,trace(plan)))[1]
			if next>=0: hint = next
		ui.open("autumn_mail")
		return
	var i := code-KEY_1
	if i<0 or i>=routes[at&3].size(): return
	var line: int = routes[at&3][i][1]
	if planning:
		plan.append(line)
		revise(ui,plan.size())
	else: send(ui,line)

func visit(ui):
	var game = ui.game
	game.build_night_office()
	var booth = game.night_office
	if not booth: return
	ui.close()
	game.leave_porch()
	game.reset_view()
	game.focus = booth.to_global(booth.TARGET)
	game.yaw = booth.ANGLE[booth.host]
	game.pitch = .19
	game.distance = 4.22
	game.update_view()
	ui.chapter.sync()

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",5)
	var offers := Partners.options(c)
	if job<0:
		ui.heading("Autumn mail    /    %d of 3"%delivered.size())
		var opening = ui.copy("Your first town opens a night office. Arrive there on any line to collect its local stamp on the other two jobs." if not delivered else NAMES[delivered[0]]+" stamps its local on any arrival. Replay the first job under its original rules.")
		if offers or seals.max(): opening.custom_minimum_size.x = 820
		if offers:
			ui.label(ui.sheet,"Opening a letter fixes its routes. Press F to compare freight shortcuts first.",16,ui.RED,true)
		ui.copy("Through bookings between the office and a finished town earn $4 plus $2 per gold end. Totals show the shortest three-job route." if not delivered else "Through bookings from the office to a finished town earn $4 plus $2 per gold end.")
		if network(c)&CLERK and delivered.size()<3:
			ui.copy("On new jobs a clerk rides through trains out of "+NAMES[c.outings.sponsor]+" and stamps the destination’s local too.")
		if c.tour.post and delivered.size()<3:
			ui.label(ui.sheet,"New jobs    •    Tour crews carry mail both ways on "+c.tour.post_names(c.tour.post),16,ui.RED,true)
		for town in 3:
			ui.copy(REPLIES[town] if best[town] else REQUESTS[town])
			var title: String = NAMES[town]+"    /    "+JOBS[town]
			if not delivered: title += "    •    %d trains total"%forecast(c,town)
			if (networks[town] if best[town] else network(c,town))&PANEL:
				title += "    •    "+c.outings.Special.TITLES[c.outings.Special.kind(c)]
			if not best[town] and c.outings.cards.mailed[town]:
				title += "    •    %d spring stamps"%c.outings.cards.count(c.outings.cards.mailed[town])
			var post: String = c.orders.post_offer(c,town)
			if post: title += "\n"+post
			if not best[town] and seals[town]:
				title += ("    •    " if post else "\n")+"Pass stamp    •    "+c.NAMES[seal_line(c,seals[town],c.outings.cards.mailed[town])]
			if not best[town] and c.outings.signers[town]: title += "    •    Spring signers"
			if riders.requests&(1<<town): title += "    •    Riders booked"
			if riders.earned&(1<<town): title += "    •    Wire crew"
			if best[town]: title += "    •    Replay    /    Best %d"%best[town]+("    •    Gold" if gold[town] else "")
			ui.button(ui.sheet,title,start.bind(ui,town),ui.INK if best[town] else ui.GREEN).name = "Bag%d"%town
	else:
		var path := trace(plan)
		var at: int = path.back()
		var complete := at==END
		var editable := not complete and plan.size()<LIMIT
		if special>=0: ui.sheet.add_theme_constant_override("separation",3)
		var phase: int = riders.preview(self,path) if riders.first>=0 else -1
		var left: int = riders.search(self,riders.first,at,phase)[0] if phase>=0 else -1
		if planning:
			ui.heading("Plan    /    "+JOBS[job])
			var remaining: int = left if left>=0 else search(at)[0]
			var total: int = runs+plan.size()+remaining
			var score := "On gold" if total==target else "%d over gold"%(total-target)
			ui.label(ui.sheet,"%d run    +    %d planned    +    %d to go    •    %s    /    Gold in %d"%[runs,plan.size(),remaining,score,target],17,ui.RED,true)
			if parcels.handoff and complete:
				ui.copy("C    Crew to train %d    •    Drive %s    •    K in cab to pack"%[runs+parcels.handoff,NAMES[plan[parcels.handoff-1]]])
			elif plan.size()>8:
				ui.sheet.add_theme_constant_override("separation",3)
			else:
				ui.copy("Route complete. Drive one train or let the crew run the plan at 3× speed. Esc stops the crew after the current trip." if complete else "Add a stop by number or click. Click a ticket to undo. Only driving moves the bag.")
		else:
			ui.heading(JOBS[job]+"    /    %d %s    •    Gold in %d"%[runs,"train" if runs==1 else "trains",target])
			ui.copy("Collect six stamps and four signatures in order, one per train. Return to the depot.")
			ui.label(ui.sheet,"Depot to "+NAMES[c.outings.sponsor]+(" and "+NAMES[c.water.served[0]] if c.water.served[0]!=c.outings.sponsor else " only")+"    •    Both ways    "+c.tour.post_names(links|(1<<(c.winter.supplied[0]+c.winter.supplied[1]-1))),16,ui.RED,true)
		if special>=0:
			ui.label(ui.sheet,c.outings.Special.TITLES[special]+"    /    "+RULES[special],16,ui.GREEN,true)
		if (networks[job]&112 or stamp_line>=0) and not runs and not plan:
			var stamps := []
			for line in 6:
				if line==stamp_line or (line>=3 and networks[job]&(2<<line)): stamps.append(c.NAMES[line])
			ui.label(ui.sheet,"First departure    •    Spring stamps    /    "+", ".join(stamps),16,ui.GREEN,true)
		if clerk>=0:
			ui.label(ui.sheet,"Through from "+NAMES[clerk]+"    •    Extra local stamp    •    K in the cab to meet the clerk",16,ui.GREEN,true)
		if routes[DEPOT].size()==2 and not (riders.earned&(1<<job)):
			var detail: String = "Post riders    •    Earn a wire crew at "+NAMES[job]+"    /    Choose before driving"
			if riders.first>=0:
				detail = riders.status(self,phase)
				if complete and phase==4: detail = "Both connections planned    •    Deliver for a crew at "+NAMES[job]
				elif left<0: detail = "Riders missed    •    Undo a leg or replay for the crew"
				elif not planning: detail += "    /    %d trains left"%left
			elif runs: detail = "Post riders    •    Choose before the first train on a replay"
			ui.button(ui.sheet,"R    "+detail,key.bind(ui,KEY_R),ui.GREEN if riders.first>=0 else ui.INK)
		var chart := preload("res://mail_chart.gd").new()
		chart.setup(ui,self,path)
		ui.sheet.add_child(chart)
		if editable:
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			var i := 0
			for edge in routes[at&3]:
				var line: int = edge[1]
				var title := "%d    %s %s\n%s"%[i+1,"Add" if planning else "To",NAMES[edge[0]],c.NAMES[line]+" local" if line<3 else c.NAMES[line]]
				var b: Button = ui.button(row,title,key.bind(ui,KEY_1+i),ui.RED if hint==line else ui.GREEN)
				if (at&3)==clerk and line>=3 and not (at&(4<<edge[0])): b.text += "  + local"
				if edge[0]==alternate(at):
					b.text = "%d    %s\nSigns for %s"%[i+1,NAMES[edge[0]],NAMES[signatures[at>>8]]]
					b.tooltip_text = c.NAMES[line]+"    •    "+c.outings.EVENTS[job]
				if edge[0]==DEPOT and wagon(at)>=0:
					if contracts[wagon(at)]<0: b.tooltip_text = "Drive and press K to pack parcels. Earn +$4 for "+NAMES[at&3]+" riders with "+NAMES[wagon(at)]+" freight."
					b.text = "%d    Depot    /    %s\nSigns for %s"%[i+1,"K in cab" if contracts[wagon(at)]<0 else "Wagon",NAMES[wagon(at)]]
				var extra := extra_local(at&3,edge[0])
				if extra>=0 and not (at&(4<<extra)): b.text += "  + "+NAMES[extra]+" stamp"
				if special_signature(at,edge[0]):
					b.text = "%d    %s\nSigns for %s"%[i+1,NAMES[edge[0]],NAMES[signatures[at>>8]]]
				if receipts.offer(c,line):
					b.text += "    •    I  Receipt"
					b.tooltip_text = "Drive this train and press I to match the freight stamp. Earn +$%d per smooth stop on this line."%receipts.TIP
				if line==hint: b.name = "MailHint"
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				i += 1
		var actions := HBoxContainer.new()
		ui.sheet.add_child(actions)
		if editable:
			ui.button(actions,"H    Suggest a train" if hint<0 else "Try "+c.NAMES[hint],key.bind(ui,KEY_H),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if complete:
			ui.button(actions,"C    Crew 3×",key.bind(ui,KEY_C),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if plan:
			ui.button(actions,"Z    Undo",key.bind(ui,KEY_Z),ui.INK)
			ui.button(actions,"Clear",revise.bind(ui,0),ui.INK)
			ui.button(actions,"D    Drive "+c.NAMES[plan.front()],key.bind(ui,KEY_D),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			ui.button(actions,"P    Direct drive" if planning else "P    Plan a route",key.bind(ui,KEY_P),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	if job<0 and not delivered and unlocked(c) and c.water.served[0]!=c.outings.sponsor:
		ui.button(tools,"R    Compare post crews",riders.roster.offer.bind(ui),ui.GREEN)
	if offers:
		ui.button(tools,"F    Freight before mail",ui.open.bind("mail_partners"),ui.RED).name = "MailPartners"
	if job>=0 and meets.max(): ui.button(tools,"F    Parcels",parcels.open.bind(ui),ui.RED)
	if covers.max()>=0: ui.button(tools,"K    Envelopes",ui.open.bind("mail_covers"),ui.GREEN)
	if delivered: ui.button(tools,"Visit "+NAMES[delivered[0]]+" night office",visit.bind(ui),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(tools,"Back to council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
