extends RefCounted

# The timetable is a sandbox. Use the actual mail and coach planners,
# but keep their search state away from live cargo and passenger tickets.
var draft := false
var trial
var towns := []
var fixed := []
var selected := -1
var loans := false
var results := []
var coach_cache := {}
const ROLES := ["Spring host","Water meter","Night office"]

func open(ui):
	var c = ui.s.council
	draft = ui.page=="works_plan"
	if not draft and (ui.page!="winter" or c.winter.job>=0 or c.winter.supplied.size()>=2): return
	var planner = ui.chapter.board.planner
	trial = c.get_script().new()
	c.mail.copy_freight(c,trial)
	trial.outings.panels = c.outings.panels
	trial.outings.signers = c.outings.signers.duplicate()
	trial.mail.seals = c.mail.seals.duplicate()
	trial.outings.cards.mailed = c.outings.cards.mailed.duplicate()
	trial.home = planner.base if draft else c.home
	trial.built = (planner.draft if draft else c.built).duplicate()
	trial.shift.school.restore(trial,c.shift.school.crews)
	var spring: int = c.outings.sponsor if c.outings.sponsor>=0 else c.outings.host
	fixed = [spring>=0,not c.water.served.is_empty(),not c.mail.delivered.is_empty()]
	towns = [spring if fixed[0] else trial.built[0],c.water.served[0] if fixed[1] else trial.home,c.mail.delivered[0] if fixed[2] else trial.built[1]]
	selected = -1
	loans = false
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
		trial.mail.networks[towns[2]] = trial.mail.network(trial,towns[2])
		for town in 3:
			trial.mail.prepare(trial,town)
			mail.append(trial.mail.target)
		var coach := schedule(pair,0)
		var seats := [trial.coach.seats(trial,pair[0],pair[1]),trial.coach.seats(trial,pair[1],pair[0])]
		results.append({"seats":seats,"mail":mail,"coach":coach,"letters":mail[0]+mail[1]+mail[2],"trains":coach.reduce(func(a,b):return a+b)})

# Schedules only change at the third and fourth works. The sandbox
# may be looking at a different pair after computing the mail routes.
func schedule(pair: Array,fleet: int) -> Array:
	var cache_key := [pair,fleet]
	for town in 3: cache_key.append(clampi(trial.built.count(town),2,4))
	if not coach_cache.has(cache_key):
		var w = trial.coach
		var prior: Array = trial.winter.supplied
		trial.winter.supplied = pair+[3-pair[0]-pair[1]]
		w.fleet = fleet
		var legs := []
		for evening in 6:
			w.begin(trial,evening)
			legs.append(w.par)
		w.fleet = 0
		w.begin(trial,-1)
		trial.winter.supplied = prior
		coach_cache[cache_key] = legs
	return coach_cache[cache_key]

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
	if loans:
		toggle(ui)
	elif selected>=0:
		select(ui,-1)
	else:
		ui.open("works_plan" if draft else "winter")

func toggle(ui):
	if selected<0: return
	loans = not loans
	ui.open("express_forecast")

func key(ui,code: int):
	if code==KEY_ESCAPE: back(ui)
	elif code in [KEY_1,KEY_2,KEY_3]: select(ui,code-KEY_1)
	elif code==KEY_B: ui.open("brigade_forecast")
	elif code==KEY_R: toggle(ui)
	elif not loans and code in [KEY_S,KEY_W,KEY_N]: change(ui,[KEY_S,KEY_W,KEY_N].find(code))

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",7)
	if loans:
		loan_page(ui,c)
		return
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
	ui.copy("Tour mail already runs both ways on "+trial.tour.post_names(trial.tour.post)+". Try an express on a different route." if trial.tour.post else "Try different towns above. The host and meter open mail routes from the depot. The office stamps passing mail. These previews leave your choices open.")
	if selected<0:
		var mail_counts := []
		var coach_counts := []
		for plan in results:
			if plan:
				mail_counts.append(plan.letters)
				coach_counts.append(plan.trains)
		ui.label(ui.sheet,"Shortest schedules    /    Three mail relays and six evenings with one coach",17,ui.GREEN,true)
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
		var links := HBoxContainer.new()
		ui.sheet.add_child(links)
		ui.button(links,"B    Winter order and brigade",ui.open.bind("brigade_forecast"),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(links,"Esc    Back to "+("nine works" if draft else "winter freight"),back.bind(ui),ui.INK)
	else:
		detail(ui,c)

func detail(ui,c):
	var item: Dictionary = results[selected]
	var pair: Array = trial.winter.PAIRS[selected]
	var stops: String = c.NAMES[pair[0]]+"  →  "+c.NAMES[pair[1]]
	ui.label(ui.sheet,c.NAMES[selected+3]+"    /    "+stops+"    •    Seats    %d out, %d back"%item.seats,18,ui.GREEN,true)
	ui.copy("Three works add a seat on arrivals, four on departures. The express adds one more. Green counts mail trains. Brown assumes one coach.")
	var table := GridContainer.new()
	table.columns = 3
	table.add_theme_constant_override("h_separation",22)
	ui.sheet.add_child(table)
	for i in 9:
		var title: String = trial.mail.JOBS[i] if i<3 else trial.coach.TITLES[i-3]
		var trips: int = item.mail[i] if i<3 else item.coach[i-3]
		var label = ui.label(table,title+"    /    "+str(trips),16,ui.GREEN if i<3 else ui.INK,true)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var jobs: Array = trial.winter.trials.JOBS
	ui.copy("Supply these towns first to swap two wagons at once. After winter, drive "+jobs[pair[0]]+" and "+jobs[pair[1]]+". The final trial follows supply order.")
	if not draft:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for town in pair:
			if town in c.winter.supplied: continue
			var caption := "Start freight    /    " if not c.winter.supplied else "Next freight    /    "
			ui.button(row,caption+c.NAMES[town],c.winter.accept.bind(ui,town),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	ui.button(links,"B    Brigade",ui.open.bind("brigade_forecast"),ui.GREEN)
	ui.button(links,"R    Compare relief coaches",toggle.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(links,"Esc    Compare expresses",back.bind(ui),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func loan_page(ui,c):
	var pair: Array = trial.winter.PAIRS[selected]
	ui.heading("Relief coaches    /    "+c.NAMES[selected+3])
	ui.copy("Supply these two towns first. Pass a town’s express trial to borrow its coach for an evening. Three works give it a third seat.")
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	for i in 3:
		var b = ui.button(links,"%d    "%(i+1)+c.NAMES[i+3],select.bind(ui,i),ui.RED if selected==i else ui.INK)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not results[i]
	var plans := [results[selected].coach,schedule(pair,1),schedule(pair,2)]
	var sums := [0,0,0]
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",20)
	grid.add_theme_constant_override("v_separation",7)
	ui.sheet.add_child(grid)
	var headers := ["Last Coach","Main only"]
	for town in pair:
		var seats := 3 if trial.built.count(town)>=3 else 2
		headers.append("+ "+c.NAMES[town]+"\n%d seats"%seats)
	for title in headers:
		var cell = ui.label(grid,title,17,ui.GREEN,true)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if title!="Last Coach": cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 6:
		ui.label(grid,trial.coach.TITLES[i],17,ui.INK)
		var best := mini(plans[1][i],plans[2][i])
		for j in 3:
			var n: int = plans[j][i]
			sums[j] += n
			var wins: bool = n==best and n<plans[0][i]
			ui.label(grid,str(n),17,ui.GREEN if wins else ui.INK,wins).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for row in ["Total trains","Trains saved"]:
		ui.label(grid,row,17,ui.GREEN,true)
		for j in 3:
			var amount: int = sums[j] if row=="Total trains" else sums[0]-sums[j]
			ui.label(grid,str(amount),17,ui.GREEN,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.copy("Green marks the shortest trips that beat the main coach alone. Each loan starts in its own town. Your main coach starts at the depot.")
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	ui.button(footer,"B    Winter order and brigade",ui.open.bind("brigade_forecast"),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(footer,"Esc    Back to "+c.NAMES[selected+3],back.bind(ui),ui.INK)
