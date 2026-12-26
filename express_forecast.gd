extends RefCounted

# The timetable is a sandbox. Use the actual mail and coach planners,
# but keep their search state away from live cargo and passenger tickets.
var draft := false
var trial
var towns := []
var fixed := []
var selected := -1
var results := []
var coach_cache := {}
const ROLES := ["Spring host","Water meter","Night office"]

func open(ui):
	var c = ui.s.council
	draft = ui.page=="works_plan"
	if not draft and (ui.page!="winter" or c.winter.job>=0 or c.winter.supplied.size()>=2): return
	var planner = ui.chapter.board.planner
	trial = c.get_script().new()
	trial.home = planner.base if draft else c.home
	trial.built = (planner.draft if draft else c.built).duplicate()
	var spring: int = c.outings.sponsor if c.outings.sponsor>=0 else c.outings.host
	fixed = [spring>=0,not c.water.served.is_empty(),not c.mail.delivered.is_empty()]
	towns = [spring if fixed[0] else trial.built[0],c.water.served[0] if fixed[1] else trial.home,c.mail.delivered[0] if fixed[2] else trial.built[1]]
	selected = -1
	compare(c)
	ui.open("express_forecast")

func compare(c):
	trial.outings.sponsor = towns[0]
	trial.water.served = [towns[1]]
	results.clear()
	for pair in trial.winter.PAIRS:
		if c.winter.supplied and c.winter.supplied[0] not in pair:
			results.append({})
			continue
		trial.winter.supplied = pair+[3-pair[0]-pair[1]]
		var mail := []
		trial.mail.delivered = [towns[2]]
		for town in 3:
			trial.mail.prepare(trial,town)
			mail.append(trial.mail.target)
		# Last coach depends on the three- and four-work thresholds only.
		var key := [pair]
		for town in 3: key.append(clampi(trial.built.count(town),2,4))
		if not coach_cache.has(key):
			var legs := []
			for evening in 6:
				trial.coach.begin(trial,evening)
				legs.append(trial.coach.par)
			coach_cache[key] = legs
		var coach: Array = coach_cache[key]
		var seats := [trial.coach.seats(trial,pair[0],pair[1]),trial.coach.seats(trial,pair[1],pair[0])]
		results.append({"seats":seats,"mail":mail,"coach":coach,"letters":mail[0]+mail[1]+mail[2],"trains":coach.reduce(func(a,b):return a+b)})

func change(ui,index: int):
	if fixed[index]: return
	towns[index] = (towns[index]+1)%3
	compare(ui.s.council)
	ui.open("express_forecast")

func select(ui,index: int):
	if index>=0 and not results[index]: return
	selected = index
	ui.open("express_forecast")

func back(ui):
	if selected>=0:
		select(ui,-1)
	else:
		ui.open("works_plan" if draft else "winter")

func key(ui,code: int):
	if code==KEY_ESCAPE: back(ui)
	elif code in [KEY_1,KEY_2,KEY_3]: select(ui,code-KEY_1)
	elif code in [KEY_S,KEY_W,KEY_N]: change(ui,[KEY_S,KEY_W,KEY_N].find(code))

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading("Winter express    /    "+("Draft" if draft else "Your railway"))
	ui.copy("The first two towns supplied in winter keep the $8 express. Mail runs both ways and Last Coach gains a seat each way, up to three.")
	var counts := []
	for town in 3: counts.append(c.NAMES[town]+"    "+str(trial.built.count(town)))
	ui.label(ui.sheet,"Works    /    "+"      •      ".join(counts),17,ui.GREEN,true)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	for i in 3:
		var name: String = ("Fixed" if fixed[i] else ["S","W","N"][i])+"    "+ROLES[i]+"\n"+c.NAMES[towns[i]]
		var b = ui.button(row,name,change.bind(ui,i),ui.INK)
		b.custom_minimum_size.x = 226
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = fixed[i]
		b.name = "Role"+str(i)
	ui.copy("Try different towns above. The host and meter open mail routes from the depot. The office stamps passing mail. These previews leave your choices open.")
	if selected<0:
		var mail_counts := []
		var coach_counts := []
		for plan in results:
			if plan:
				mail_counts.append(plan.letters)
				coach_counts.append(plan.trains)
		ui.label(ui.sheet,"Shortest schedules    /    Three mail relays and six coach evenings",17,ui.GREEN,true)
		for i in 3:
			var pair: Array = trial.winter.PAIRS[i]
			var text: String = "%d    %s    /    "%[i+1,c.NAMES[3+i]]+c.NAMES[pair[0]]+"  ↔  "+c.NAMES[pair[1]]
			if results[i]:
				var item: Dictionary = results[i]
				var best_mail: bool = mail_counts.min()!=mail_counts.max() and item.letters==mail_counts.min()
				var best_coach: bool = coach_counts.min()!=coach_counts.max() and item.trains==coach_counts.min()
				if best_mail and best_coach: text += "    •    Fewest for both"
				elif best_mail: text += "    •    Fewest mail trains"
				elif best_coach: text += "    •    Fewest coach trains"
				text += "\nMail    %d trains      •      Last Coach    %d trains      •      %d total"%[item.letters,item.trains,item.letters+item.trains]
			else: text += "\nFirst winter delivery already went to "+c.NAMES[c.winter.supplied[0]]
			var b = ui.button(ui.sheet,text,select.bind(ui,i),ui.GREEN)
			b.disabled = not results[i]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		ui.button(ui.sheet,"Esc    Back to "+("nine works" if draft else "winter freight"),back.bind(ui),ui.INK)
	else:
		detail(ui,c)

func detail(ui,c):
	var item: Dictionary = results[selected]
	var pair: Array = trial.winter.PAIRS[selected]
	var stops: String = c.NAMES[pair[0]]+"  →  "+c.NAMES[pair[1]]
	ui.label(ui.sheet,c.NAMES[selected+3]+"    /    "+stops+"    •    Seats    %d out, %d back"%item.seats,18,ui.GREEN,true)
	ui.copy("Three works add a seat on arrivals, four on departures. The express adds one more. Train counts below show mail in green and passengers in brown.")
	var table := GridContainer.new()
	table.columns = 3
	table.add_theme_constant_override("h_separation",22)
	ui.sheet.add_child(table)
	for i in 9:
		var title: String = trial.mail.JOBS[i] if i<3 else trial.coach.TITLES[i-3]
		var trips: int = item.mail[i] if i<3 else item.coach[i-3]
		var label = ui.label(table,title+"    /    "+str(trips),16,ui.GREEN if i<3 else ui.INK,true)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.copy("Supply these two towns first, in either order. The express then swaps two wagons at once during the third delivery." if not c.winter.supplied else "Your first stop is fixed. Supply the other town next to establish this express.")
	if not draft:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for town in pair:
			if town in c.winter.supplied: continue
			var caption := "Start freight    /    " if not c.winter.supplied else "Next freight    /    "
			ui.button(row,caption+c.NAMES[town],c.winter.accept.bind(ui,town),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Esc    Compare expresses",back.bind(ui),ui.INK)
