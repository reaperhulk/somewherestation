extends RefCounted

const Register = preload("res://night_register.gd")
var mixed := preload("res://mixed_shift.gd").new()
var hospital := preload("res://valley_hospital.gd").new()
var week := preload("res://founders_week.gd").new()
const GOODS := ["Tin","Fruit","Cloth"]
const PAINT := ["893b2a","256150","374b6d"]
const PAIRS := [[0,1],[0,2],[1,2]]
const DAYS := ["School picnic","Travelling kitchen","Lantern parade","The county show","Harvest dance","Winter bazaar",
	"Glasshouse","Gazette","Group portrait","Paper birds","Brass band","Crew supper",
	"Receiving ward","Kitchen","Laundry","Dispensary","Children’s room","Night ward"]
const ORDERS := [
	["Lunch pails","Sun shades","Picnic baskets"],
	["Preserves","Camp stoves","Aprons"],
	["Candied pears","Tin lanterns","Bunting"],
	["Pie tins","Prize ribbons","Fruit hampers"],
	["Cider cups","Dance floor","Supper cloths"],
	["Gift tins","Toy trains","Pudding bags"],
	["Plant trays","Window shades","Seed sacks"],
	["Ink pots","Press belts","Paper rolls"],
	["Flash powder","Backdrop","Costumes"],
	["Paper dye","Wire wings","Silk tails"],
	["Brass polish","Drum straps","Uniforms"],
	["Supper pots","Table lamps","Picnic quilts"],
	["Wash bowls","Bed frames","Pillows"],
	["Cooking pots","Aprons","Tea towels"],
	["Soap kettles","Drying racks","Sheet sets"],
	["Medicine tins","Bandages","Cold packs"],
	["Lunch trays","Toy animals","Cot covers"],
	["Water cans","Lamp shades","Curtains"]
]
const LETTERS := [
	"Every child went home with a tin pail. One came back with a frog in it.",
	"The cook chalked tomorrow’s menu on the side of the freight car.",
	"The lanterns came all the way down the hill to meet the night train.",
	"The blue ribbon went to a peach that had crossed the valley twice.",
	"Nobody heard the last whistle. The fiddler played it back in tune.",
	"All three towns brought gifts. We left one little train in the ticket window."
]
# Each pair of digits gives the loads from the two stops, in town order.
const BILLS := [[12,11,21],[21,31,12],[13,22,13],[31,13,31],[22,31,13],[31,22,22],
	[13,31,22],[31,22,13],[22,13,31],[31,13,22],[13,22,31],[22,31,13],
	[12,31,21],[31,22,12],[22,13,31],[13,31,22],[31,13,22],[22,22,31]]
const TESTS := ["Coast across trestles","Keep fruit steady","Whistle for watchmen"]
# Market day, then the town whose workplace sponsored that day.
const SCHOOL := [
	[
		"The tinsmith made a little cup for each desk. When the teacher turned her back, six of them went down to the creek to catch minnows.",
		"Inés let each pupil name a seedling. The shortest row of trees has the longest names.",
		"Miss Abbott stitched a handle on each picnic cloth. On the walk back, the children carried home a collection of interesting stones."
	],[
		"They cut spoons from the tin and stamped a letter into each handle. Nobody sat down to supper until the alphabet was in order.",
		"The cook taught fractions with a peach. A boy in the back row asked if they could do the lesson again tomorrow.",
		"The children made a pocket for every spoon in the kitchen. One pocket holds a note asking the cook for more dumplings."
	],[
		"The children punched the constellations into tin. After supper the classroom ceiling filled with stars.",
		"Annie cut the apples across the middle. Each held a little star like the ones on the lanterns outside.",
		"The youngest class cut a moon out of muslin. Two tall girls held it up behind the fiddler all the way to the bridge."
	],[
		"The school entered a tin windmill in the show. The judge had to chase it across the yard to pin on its ribbon.",
		"The children weighed every peach on the parcel scale. The lightest won a prize for fitting inside a doll’s hand.",
		"Each pupil embroidered one square of the valley map. The river crosses three seams on its way to school."
	],[
		"The class hammered the tin into triangles. Mr. Bell gave the quietest boy the last note of the dance.",
		"Each pair of dancers took an apple to the press. At recess the whole school lined up for cider.",
		"Six bright sashes came off the school loom. By the second dance every sash had changed hands at least twice."
	],[
		"The children folded the tin into a station roof. They left a hole for the chimney and another for the cat.",
		"Inés hung rings of dried apple in the school window. By the last bell there was just enough garland left for the little tree.",
		"Every child sewed a mitten. The teacher spent the afternoon finding pairs and went home in two different reds."
	]
]
var requests := []
var books := 0
var returning_book := -1
# Row = school, column = supplier introduced during a spring outing.
var school_routes := 0
var pals := preload("res://school_pairs.gd").new()
var comparison := preload("res://school_routes.gd").new()

func restore_roads(c,mask):
	if not c.finished() or not mask is int or mask not in range(512): return
	if c.outings.sponsor<0 and not c.outings.history: return
	var stage: int = c.outings.stage(c)
	# A later gold run can replace the store outing in the record book.
	var shop = c.shift.shop
	if shop.owner>=0:
		var bit := 1<<(3*int(c.built[shop.owner])+int(shop.spring_stop(c,shop.owner)))
		school_routes |= mask & bit
	for school in 3:
		if school==c.home or school not in c.built: continue
		for source in 3:
			if c.plans.school_supplier(c,school,source) or c.plans.linked(source,school) or (school==stage and source==c.outings.terminal(c)):
				school_routes |= mask & (1<<(3*school+source))

func accepts(town: int,source: int) -> bool:
	return town==source or bool(school_routes & (1<<(3*town+source)))

func options(town: int) -> String:
	var goods := [GOODS[town].to_lower()]
	for source in 3:
		if source!=town and accepts(town,source): goods.append(GOODS[source].to_lower())
	return " or ".join(goods) if goods.size()<3 else "any crate"

func parcel(at: Array,town: int) -> int:
	if at[0]!=7: return -1
	if at.find(town,1)>=1: return town
	for i in range(1,at.size()):
		if accepts(town,at[i]): return at[i]
	return -1

func parcel_note(at: Array,town: int) -> String:
	var spare := parcel(at,town)
	if spare<0: return "No school parcel"
	if spare==town: return "School parcel aboard"
	return "School accepts "+GOODS[spare].to_lower()+" in place of "+GOODS[town].to_lower()

var brakes := 0
var testing := false

func boost(goods: Array) -> int:
	var percent := 0
	for i in 3:
		if brakes&(1<<i) and i in goods: percent += 10
	return percent

var supplier := -1
var best := [0,0,0,0,0,0]
var job := -1
var state := [0]
var runs := 0
var pending := -1
var hint := -1
var direct := -1
var sizes := []
var targets := []
var last := -1
var gift := false
const LIMIT := 18
var plan := []
var editing := false

func forecast(actions: Array) -> Array:
	if job<0 or actions.size()>LIMIT: return []
	var at := state
	for line in actions:
		if not line is int: return []
		at = step(job,supplier,at,line)
		if not at: return []
	return at

func solved() -> bool:
	var at := forecast(plan)
	return not at.is_empty() and at[0]==7

func revise(ui,keep: int):
	if keep<0 or keep>plan.size(): return
	plan.resize(keep)
	hint = -1
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("market_days")

func send(ui,line: int):
	if pending>=0 or ui.s.done&3 or job<0 or not available(ui.s.council): return
	if plan and line!=plan.front(): return
	if not step(job,supplier,state,line): return
	if ui.page!="market_days": testing = false
	if testing and (line>=3 or brakes&(1<<line)): return
	pending = line
	ui.chapter.board.choose(ui,line)
	if not ui.game.driver: pending = -1

func available(c) -> bool:
	return c.coach.available(c) and c.coach.job<0 and not 0 in c.coach.best

# A final construction supplier leaves a standing order for market mornings.
# Freeze it with the warehouse so old route sheets and gold records stay valid.
var patron := -1
var opening := [0]

func pledge(c) -> String:
	return c.NAMES[patron]+" sends %d "%(opening.size()-1)+GOODS[patron].to_lower()+(" crate" if opening.size()==2 else " crates")+" before each market."

func prepare(c,allow_direct := true,allow_patron := true):
	if sizes: return
	if allow_patron and c.contract:
		patron = c.Contract.supplier(c)
		for i in c.Contract.rate(c,patron): opening.append(patron)
	for i in 3:
		var works: int = c.built.count(i)
		if allow_direct and works==6: direct = i
		sizes.append(1+int(works>=2)+int(works>=5))
	for slot in [0,1,3,4,6,7]: requests.append(c.built[slot])
	for source in 3:
		var times := []
		for day in 6: times.append(search(day,source,opening)[0])
		targets.append(times)

# First element is the delivered mask. Remaining entries run from
# oldest to newest. Taking an order removes its oldest matching crates.
func step(day: int,source: int,at: Array,line: int,removed = null) -> Array:
	if at[0]==7 or line not in range(6): return []
	var after := at.duplicate()
	if line<3:
		for k in sizes[line]:
			if after.size()==6:
				if removed!=null: removed.append(removed.size())
				after.remove_at(1)
			after.append(line)
		if after==at: return []
	else:
		if day>=12:
			var final := 1<<(hospital.final_line(day)-3)
			if line==hospital.final_line(day) and at[0]!=(7^final): return []
		elif day>=6 and not at[0] and not week.priority[day-6]&(1<<(line-3)): return []
		var i := line-3
		if at[0]&(1<<i): return []
		var bill: int = BILLS[day][i]
		for j in 2:
			var needed: int = bill/10 if j==0 else bill%10
			for k in needed:
				var idx := after.find(PAIRS[i][j],1)
				if idx<0:
					if PAIRS[i][j]==direct and k==needed-1: break
					return []
				if removed!=null:
					# Convert the shrinking manifest index back to the original bay.
					var bay := idx-1
					for gone in removed:
						if gone<=bay: bay += 1
					removed.append(bay)
					removed.sort()
				after.remove_at(idx)
		after[0] |= 1<<i
		if after[0]!=7:
			if day>=12: after.append_array(hospital.returns[line-3])
			elif day>=6: after.append_array(week.returns_for(line))
			else: after.append(source)
	return after

func donated(at: Array,town: int) -> bool:
	return parcel(at,town)>=0

func search(day: int,source: int,start: Array,school := -1) -> Array:
	var queue := [[start,0,-1]]
	var seen := {start:true}
	for item in queue:
		for line in [3,4,5,0,1,2]:
			var next := step(day,source,item[0],line)
			if not next or seen.has(next): continue
			var first: int = line if item[2]<0 else item[2]
			if next[0]==7:
				if school<0 or donated(next,school): return [item[1]+1,first]
				continue
			seen[next] = true
			queue.append([next,item[1]+1,first])
	return [-1,-1]

func pack() -> Array:
	var data := [supplier,best,job,state,runs,last,gift,plan,direct,brakes,patron,books]
	if job>=6 or week.best.max(): data.append([week.best,week.last])
	if job>=12 or hospital.best.max(): data.append(hospital.pack())
	return data

func restore(c,data):
	if 0 in c.coach.best or not data is Array or data.size() not in range(6,15): return
	if not data[0] is int or data[0] not in range(3) or not data[1] is Array or data[1].size()!=6: return
	prepare(c,data.size()>=9 and data[8] is int and data[8] in range(3) and c.built.count(data[8])==6,
		data.size()>=11 and data[10] is int and c.contract and data[10]==c.Contract.supplier(c))
	for i in 6:
		var n = data[1][i]
		if not n is int or n<0 or (n and n<targets[data[0]][i]): return
	supplier = data[0]
	if data.size()>=10 and data[9] is int and data[9] in range(8): brakes = data[9]
	best = data[1].duplicate()
	if data.size()>=12 and data[11] is int and data[11] in range(64):
		for i in 6:
			if best[i]: books |= data[11]&(1<<i)
	if data[5] is int and data[5] in range(6) and best[data[5]]: last = data[5]
	if data.size()>=13: week.restore(c,self,data[12])
	if data.size()==14: hospital.restore(c,self,data[13])
	if not data[2] is int or data[2] not in range(18 if hospital.targets else 12 if week.targets else 6): return
	if not data[3] is Array or data[3].size() not in range(1,7) or not data[4] is int or data[4]<0: return
	for i in data[3].size():
		if not data[3][i] is int or data[3][i] not in range(7 if not i else 3): return
	if data[3][0]==7: return
	if data[2]>=6:
		var ward: bool = data[2]>=12
		if not data[4] and data[3]!=(opening if ward else week.opening): return
		if ward:
			if not hospital.ready(data[2]-12) or data[3][0]&(1<<(hospital.final_line(data[2])-3)): return
		elif data[3][0] and not data[3][0]&week.priority[data[2]-6]: return
		if data[6]:
			var valid := false
			for line in range(3,6):
				if data[3][0]&(1<<(line-3)) and data[3].slice(-2)==(hospital.returns[line-3] if ward else week.returns_for(line)): valid = true
			if not valid: return
	var distance: int = search(data[2],supplier,data[3])[0]
	if distance<0 or data[4]+distance<par(data[2]): return
	job = data[2]
	state = data[3].duplicate()
	runs = data[4]
	gift = data.size()>=7 and data[6] is bool and data[6] and state.size()>1 and (job>=6 or state.back()==supplier) and state[0]>0
	if data.size()>=8 and data[7] is Array and data[7] and forecast(data[7]):
		plan = data[7].duplicate()
		editing = true

func par(index: int) -> int:
	if index>=12: return hospital.targets[index-12]
	return week.targets[index-6] if index>=6 else targets[supplier][index]

func begin(index: int):
	testing = false
	job = index
	plan = []
	editing = false
	gift = false
	runs = 0
	state = week.opening.duplicate() if job in range(6,12) else opening.duplicate() if job>=0 else [0]
	pending = -1
	hint = -1

func arrive(c,line: int,notes: Array):
	returning_book = -1
	if pending<0: return
	var booked := pending
	pending = -1
	if booked!=line or job<0: return
	var after := step(job,supplier,state,line)
	if not after: return
	if plan:
		if plan.front()==line: plan.pop_front()
		else: plan.clear()
		editing = not plan.is_empty()
	state = after
	gift = line>=3
	runs += 1
	hint = -1
	c.report = ("Loaded "+GOODS[line] if line<3 else ORDERS[job][line-3]+" delivered")+"    •    "+DAYS[job]
	if state[0]==7 and job>=12:
		hospital.record(c,self,notes)
	elif state[0]==7 and job>=6:
		week.record(c,self,notes)
	elif state[0]==7:
		if not best[job] or runs<best[job]: best[job] = runs
		last = job
		c.report = DAYS[job]+"    /    %d trains"%runs+("    •    Gold" if runs==targets[supplier][job] else "")
		notes.append(LETTERS[job])
		if donated(after,requests[job]):
			returning_book = requests[job]
			pals.record(c,self,line,notes)
			var spare := parcel(after,returning_book)
			if spare!=returning_book:
				notes.append(c.NAMES[returning_book]+" school    •    "+parcel_note(after,returning_book)+".")
			var invite := " Invite this class on a mixed shift in the Night register." if not (books&(1<<job)) else ""
			books |= 1<<job
			c.report += "    •    School "+GOODS[returning_book].to_lower()
			notes.append(SCHOOL[job][returning_book]+invite)
		begin(-1)
	notes.append(c.report)

func choose(ui,index: int):
	var c = ui.s.council
	if not available(c): return
	if supplier<0:
		if index not in range(3): return
		supplier = index
	else:
		if index not in range(-1,6): return
		begin(index)
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("market_days")

func key(ui,code: int):
	var c = ui.s.council
	if not available(c): return
	var line := code-KEY_1
	if code==KEY_R and pals.available(self) and not testing:
		ui.open("school_pairs")
		return
	if job<0 and code==KEY_S:
		comparison.open(ui)
		return
	if job>=6 and code==KEY_S: return
	if job<0 and code==KEY_F and week.unlocked(self):
		ui.open("founders_week")
		return
	if job<0:
		if line>=0: choose(ui,line)
	elif (code==KEY_W or (code==KEY_B and brakes)) and ui.game.market_car:
		var g = ui.game
		ui.close()
		g.leave_porch()
		g.reset_view()
		g.focus = g.market_car.transform*Vector3(-.15,.79,0)
		g.yaw = g.market_car.rotation.y+.19
		g.pitch = .59
		g.distance = 4.86*maxf(1.,1.68/g.get_viewport().get_visible_rect().size.aspect())
		if code==KEY_B:
			g.focus = g.market_car.transform*Vector3(-.19,1.01,.514)
			g.pitch = .345
			g.yaw = g.market_car.rotation.y+.065
			g.distance = 3.17*maxf(1.,1.68/g.get_viewport().get_visible_rect().size.aspect())
		g.update_view()
	elif code==KEY_G and not editing and brakes!=7:
		testing = not testing
		ui.open("market_days")
	elif code==KEY_P and not plan:
		testing = false
		editing = not editing
		hint = -1
		ui.open("market_days")
	elif editing and code==KEY_C:
		c.dispatcher.start(ui,c.dispatcher.Duty.MARKET)
	elif editing and plan and code==KEY_D: send(ui,plan.front())
	elif editing and plan and code in [KEY_Z,KEY_X]:
		revise(ui,0 if code==KEY_X else plan.size()-1)
	elif testing:
		if line in range(3): send(ui,line)
	elif code in [KEY_H,KEY_S] or line in range(6):
		var at := forecast(plan)
		if at[0]==7 or plan.size()>=LIMIT: return
		if code in [KEY_H,KEY_S]:
			hint = search(job,supplier,at,requests[job] if code==KEY_S else -1)[1]
			ui.open("market_days")
		elif editing:
			if step(job,supplier,at,line):
				plan.append(line)
				revise(ui,plan.size())
		else: send(ui,line)

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading(("Valley Hospital    /    " if job>=12 else "Founders’ Week    /    " if job>=6 else "Market days    /    ")+(DAYS[job] if job>=0 else "The valley warehouse" if supplier<0 else c.NAMES[supplier]))
	if not available(c):
		ui.copy("Finish all six Last Coach evenings and return from active services first.")
	else:
		prepare(c)
		if patron>=0 and job<0: ui.label(ui.sheet,pledge(c),17,ui.GREEN,true)
		if supplier<0:
			ui.copy("Choose a permanent warehouse. It sends a free crate after each of the first two deliveries. Each market you finish adds $1 to freight from that town.")
			ui.copy("Two works let a local collect two crates. Five works give three. Compare the fewest trains needed for each market on your railway.")
			if direct>=0: ui.label(ui.sheet,direct_note(c),16,ui.RED,true)
			var grid := GridContainer.new()
			grid.columns = 8
			grid.add_theme_constant_override("h_separation",12)
			ui.sheet.add_child(grid)
			for title in ["Warehouse","Picnic","Kitchen","Parade","Show","Dance","Bazaar","Total"]:
				ui.label(grid,title,16,ui.INK,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			for i in 3:
				var total: int = targets[i].reduce(func(a,b):return a+b)
				ui.label(grid,c.NAMES[i],16,PAINT[i],true)
				for d in 6:
					var n: int = targets[i][d]
					var fewest: int = mini(targets[0][d],mini(targets[1][d],targets[2][d]))
					var cell = ui.label(grid,str(n),16,ui.GREEN if n==fewest else ui.INK)
					cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				ui.label(grid,str(total),17,PAINT[i],true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			for i in 3:
				var pickup := "1 crate" if sizes[i]==1 else "%d crates"%sizes[i]
				ui.button(ui.sheet,"%d    Settle in %s    /    Free %s    •    %s per local    /    %s"%[i+1,c.NAMES[i],GOODS[i].to_lower(),pickup,TESTS[i]],choose.bind(ui,i),PAINT[i])
		elif job<0:
			ui.copy(LETTERS[last] if last>=0 else "Load five crates at most. Fill all three orders each day. Take the markets in any order.")
			ui.label(ui.sheet,"Free "+GOODS[supplier].to_lower()+" after deliveries    •    Freight +$%d at "%(6-best.count(0))+c.NAMES[supplier],17,ui.RED,true)
			for i in 6:
				var target: int = targets[supplier][i]
				var score := "Best %d    /    "%best[i] if best[i] else ""
				var mark := "Gold    /    %d trains"%target if best[i]==target else score+"Gold in %d"%target
				var school: String = ("✓ " if books&(1<<i) else "")+"School "+options(requests[i])
				if school_routes&(7<<(3*requests[i])): school += "    •    Pen pals"
				var b = ui.button(ui.sheet,"%d    %s    •    %s    /    %s"%[i+1,DAYS[i],mark,school],choose.bind(ui,i),ui.RED if i==best.find(0) else ui.GREEN)
				b.tooltip_text = SCHOOL[i][requests[i]] if books&(1<<i) else "Keep "+options(requests[i])+" after the last order to earn a schoolbook."
		else: board(ui,c)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if job<0 and available(c): ui.button(row,"S    Schools",comparison.open.bind(ui),ui.GREEN)
	if job<0 and ui.game.headgate and ui.game.headgate.toys.selected>=0:
		var train := "Toy train    /    %d of 6"%(6-best.count(0))
		if pals.earned: train = "Toy train    /    School letters"
		ui.button(row,train,ui.game.headgate.toys.visit.bind(ui),ui.GREEN if week.unlocked(self) else ui.RED)
	if job<0 and Register.ready(c):
		ui.button(row,"N    Night register",ui.open.bind("night_register"),ui.RED).name = "NextChapter"
	elif job<0 and hospital.unlocked(self):
		ui.button(row,"V    Hospital   /   %d of 6"%(6-hospital.best.count(0)),ui.open.bind("valley_hospital"),ui.RED).name = "NextChapter"
	elif job<0 and week.unlocked(self):
		ui.button(row,"F    Founders’ Week",ui.open.bind("founders_week"),ui.RED).name = "NextChapter"
	if job in range(6) and not testing:
		var town: int = requests[job]
		var title: String = "S    School "+options(town)
		var at := forecast(plan)
		var remaining: int = 0 if at[0]==7 else search(job,supplier,at,town)[0]
		if remaining>0: title += "   /   %d trains"%(runs+plan.size()+remaining)
		if remaining<0: title += "   /   Retry"
		if books&(1<<job): title += " ✓"
		var help = ui.button(row,title,key.bind(ui,KEY_S),PAINT[town])
		help.disabled = remaining<=0 or plan.size()>=LIMIT
		help.tooltip_text = "Keep "+options(town)+" after the last order for "+c.NAMES[town]+" school. S suggests the next train. H favours gold."
	if job>=0: ui.button(row,"Leave day and clear load",choose.bind(ui,-1),ui.INK)
	ui.button(row,"Last coach",ui.open.bind("last_coach"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Back to railway",ui.close,ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func direct_note(c) -> String:
	return "★    "+c.WORKS[direct][5]+"    /    Through stops cover one missing "+GOODS[direct].to_lower()+" crate."

func covers(day: int,at: Array,line: int) -> bool:
	if direct<0 or line<3: return false
	var side: int = PAIRS[line-3].find(direct)
	if side<0: return false
	var bill: int = BILLS[day][line-3]
	return at.slice(1).count(direct)<(bill/10 if side==0 else bill%10)

func board(ui,c):
	var at := forecast(plan)
	var rack = preload("res://market_wagon.gd").new()
	var done: bool = at[0]==7
	var full := plan.size()>=LIMIT
	var left: int = 0 if done else search(job,supplier,at)[0]
	var target := par(job)
	var notice := ""
	if job>=12:
		notice = "Save "+c.NAMES[hospital.final_line(job)]+" for last. The first two deliveries bring back the goods shown."
	elif job>=6:
		notice = (week.first_label(c,job-6) if not at[0] else "Either order")+"    /    "
		notice += "Guild returns two from the skipped town." if week.guild() else "Co-op returns "+week.cargo(self,3)+"."
	if job>=12: ui.sheet.add_theme_constant_override("separation",3)
	if editing:
		ui.sheet.add_theme_constant_override("separation",3 if job>=12 else 4)
		var finish := runs+plan.size()+left
		ui.label(ui.sheet,"%d run   +   %d planned   +   %d to go    /    Best finish %d   •   Gold in %d"%[runs,plan.size(),left,finish,target],17,ui.RED if finish>target else ui.GREEN,true)
		if done:
			var school := parcel_note(at,requests[job]) if job<6 else "All three orders planned"
			if pals.partner(self,job,at,plan.back())>=0: school = "Pen pals  +$2    •    School parcel aboard"
			ui.copy(school+". Click a ticket to undo. Esc stops the crew at the depot.")
		elif full: ui.copy("Sheet full. Drive the first train or click a ticket to undo from there.")
		elif notice: ui.copy(notice)
		else: ui.copy("Drag pickups onto the wagon or crates to orders. Or press 1–6. Click a ticket to undo. Returns bring "+GOODS[supplier].to_lower()+".")
		tickets(ui,c,rack)
	else:
		ui.label(ui.sheet,"%d trains run    •    %d to go    /    Gold in %d"%[runs,left,target]+("" if notice else "    •    Free "+GOODS[supplier].to_lower()+" after delivery"),17,ui.RED,true)
		if testing:
			ui.copy(TESTS[supplier]+". Choose a local, clear the blue bands and brake on gold. Earn 10% more braking power whenever that cargo rides aboard. The load arrives either way.")
		elif notice: ui.copy(notice+" H suggests a train.")
		elif school_routes & (7<<(3*requests[job])):
			var school: int = requests[job]
			ui.copy(c.NAMES[school]+" school needs "+GOODS[school].to_lower()+". A spring trade can swap a spare crate. Keep "+options(school)+" after three orders. S hints for school, H for gold.")
		else: ui.copy("Locals push old crates off the left. Deliver three orders in any order. Keep one "+GOODS[requests[job]].to_lower()+" after the last delivery for a schoolbook. S hints for school, H for gold.")
	if direct>=0 and not done and not full: ui.label(ui.sheet,direct_note(c),16,ui.RED,true)
	rack.setup(ui,c,at)
	if full or done:
		rack.inspect(0)
		for i in plan.size():
			var train: int = plan[i]
			if train<3: continue
			var order: String = ORDERS[job][train-3]
			var crate: String = "    •    Return with "+(hospital.cargo(self,train) if job>=12 else week.cargo(self,train) if notice else GOODS[supplier].to_lower()) if i<plan.size()-1 or not done else "    •    Market closes"
			ui.label(ui.sheet,"Train %d    /    %s    •    %s%s"%[i+1,c.NAMES[train],order,crate],16,ui.GREEN,true)
	for group in (0 if done or full else 2):
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for i in 3:
			var line := group*3+i
			var after := step(job,supplier,at,line)
			var title: String = "%d    "%(line+1)+c.NAMES[line]
			if group:
				var bill: int = BILLS[job][i]
				title += "\n"+ORDERS[job][i]+("  ★" if after and covers(job,at,line) else "")+"\n"+("Delivered" if at[0]&(1<<i) else "%d %s + %d %s"%[bill/10,GOODS[PAIRS[i][0]],bill%10,GOODS[PAIRS[i][1]]])
				if job>=12 and not at[0]&(1<<i):
					title += "\n"+("Deliver last" if line==hospital.final_line(job) else "Bring "+hospital.cargo(self,line))
				elif job<12 and notice and not at[0] and not week.priority[job-6]&(1<<(line-3)): title += "   •   Later"
			else:
				var lost: int = maxi(0,at.size()+sizes[i]-6)
				title += "\nLoad %d "%sizes[i]+GOODS[i]+("  /  Lose %d"%lost if lost else "")
			var b = ui.button(row,title,key.bind(ui,KEY_1+line),ui.RED if hint==line else (ui.INK if group else PAINT[i]))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = not after or (testing and (group>0 or bool(brakes&(1<<line))))
			if editing and not b.disabled: rack.connect_train(b,line)
			if not group and brakes&(1<<line): b.text += "  ✓"
			if hint==line: b.name = "MarketHint"
			if after:
				b.mouse_entered.connect(rack.preview.bind(line))
				b.focus_entered.connect(rack.preview.bind(line))
				var loadout := []
				for town in after.slice(1): loadout.append(GOODS[town])
				b.tooltip_text = "Market complete" if after[0]==7 else "Next load    •    "+" / ".join(loadout)
				if covers(job,at,line): b.tooltip_text += "\n"+direct_note(c)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	if pals.available(self) and not testing:
		ui.button(tools,"R    Pen pals",key.bind(ui,KEY_R),ui.RED)
	if not editing and brakes==7:
		ui.label(tools,"Brakes +%d%%"%boost(state.slice(1)),16,ui.GREEN,true)
	if not editing and brakes!=7:
		ui.button(tools,"G    Cancel test" if testing else "G    Brake tests",key.bind(ui,KEY_G),ui.RED)
	if not plan and not testing:
		ui.button(tools,"P    Direct drive" if editing else "P    Plan day",key.bind(ui,KEY_P),ui.GREEN)
		if ui.game.market_car: ui.button(tools,"W    Inspect wagon",key.bind(ui,KEY_W),ui.GREEN)
		if ui.game.market_car and brakes: ui.button(tools,"B    Plates",key.bind(ui,KEY_B),ui.GREEN)
	if editing:
		if not done and not full: ui.button(tools,"H    Hint",key.bind(ui,KEY_H),ui.INK)
		if plan:
			var undo = ui.button(tools,"Z    Undo",key.bind(ui,KEY_Z),ui.INK)
			# Keep the latest wagon visible instead of focusing the first historical ticket.
			if hint<0 and not done and not full: undo.name = "MarketHint"
			ui.button(tools,"X    Clear",key.bind(ui,KEY_X),ui.INK)
			var drive = ui.button(tools,"D    Drive first   /   "+c.NAMES[plan.front()],key.bind(ui,KEY_D),ui.RED)
			drive.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if done or full: drive.name = "MarketHint"
			if done: ui.button(tools,"C    Crew 3×",key.bind(ui,KEY_C),ui.GREEN)
	elif testing:
		ui.label(tools,"10%% per ✓ cargo aboard    /    +%d%% now"%boost(state.slice(1)),16,ui.GREEN,true)
	else:
		ui.button(tools,"H    Suggest a train" if hint<0 else "H    Try "+c.NAMES[hint]+" next",key.bind(ui,KEY_H),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func tickets(ui,c,rack):
	var row: HBoxContainer
	var at := state
	for i in plan.size():
		if i%9==0:
			row = HBoxContainer.new()
			ui.sheet.add_child(row)
		var line: int = plan[i]
		at = step(job,supplier,at,line)
		var goods := []
		for kind in at.slice(1): goods.append(GOODS[kind])
		var label: String = GOODS[line] if line<3 else c.tour.ABBR[line]
		var b = ui.button(row,"%d %s"%[i+1,label],revise.bind(ui,i),PAINT[line] if line<3 else ui.INK)
		b.mouse_entered.connect(rack.inspect.bind(i))
		b.focus_entered.connect(rack.inspect.bind(i))
		b.custom_minimum_size = Vector2(78,32)
		for style in ["normal","pressed","hover","focus","disabled"]:
			var box = b.get_theme_stylebox(style)
			box.set_content_margin_all(4.)
		b.add_theme_font_size_override("font_size",14)
		b.tooltip_text = c.NAMES[line]+("   /   "+ORDERS[job][line-3] if line>=3 else "")+"\n"+("Orders complete" if at[0]==7 else " • ".join(goods))+"\nUndo from here"
