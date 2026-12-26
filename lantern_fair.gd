extends RefCounted

# The six fair errands are independent trips, but the same volunteers
# cannot cover more than two nights. Keep actual trips for finished rows.
var nights := []
var best := 0
var winners := []
var goal := 0
var times := []
var crews := []
var hint := -1
const REQUESTS := [
	"The school is printing a songbook. Take the proofs round for corrections before the ink dries.",
	"Three towns have lent their bells. The ringers need to hear them together before the procession.",
	"Ada wants the children to see the moon rise indoors. Fetch the painted moon and find its missing star.",
	"Every kitchen has a different peach recipe. Carry the judges round before the pies go cold.",
	"The lantern arch must fit the bridge. Bring the carpenters back with the last measurements.",
	"All three towns have lit their windows. Take the lantern bearers along the line and bring them home."
]

func ready(c) -> bool:
	return c.winter.supplied.size()==3 and not 0 in c.water.drills and not 0 in c.coach.best

func permits(c,index: int,fleet: int) -> bool:
	return ready(c) and index==6+nights.size() and index<12 and fleet in range(6,9) and remaining()[fleet-6]>0

func prepare(c):
	if times: return
	var trial = c.coach.get_script().new()
	for i in 6: times.append([])
	for town in 3:
		trial.fleet = 6+town
		for i in 6:
			trial.begin(c,6+i)
			times[i].append(trial.par)
		crews.append([trial.shuttle.route[2],trial.shuttle.room])
	goal = fewest(0,[2,2,2])

func fewest(index: int,left: Array) -> int:
	if index==6: return 0
	var cost := 999
	for town in 3:
		if not left[town]: continue
		left[town] -= 1
		cost = mini(cost,times[index][town]+fewest(index+1,left))
		left[town] += 1
	return cost

func remaining() -> Array:
	var left := [2,2,2]
	for row in nights: left[row[0]] -= 1
	return left

func total() -> int:
	var sum := 0
	for row in nights: sum += row[1]
	return sum

func finish_with(town: int) -> int:
	var left := remaining()
	if not left[town]: return -1
	left[town] -= 1
	return total()+times[nights.size()][town]+fewest(nights.size()+1,left)

func fee() -> int:
	return 0 if not best else 5 if best==goal else 3

func record(town: int,trips: int):
	nights.append([town,trips])
	if nights.size()==6 and (not best or total()<best or (total()==best and not winners)):
		best = total()
		winners = nights.duplicate(true)
	hint = -1

func display() -> Array:
	if not winners or nights.size()==6: return nights
	return nights+winners.slice(nights.size())

func pack() -> Array:
	return [nights,best,winners] if winners else [nights,best]

func checked_total(rows) -> int:
	if not rows is Array or rows.size()>6: return -1
	var left := [2,2,2]
	var sum := 0
	for i in rows.size():
		var row = rows[i]
		if not row is Array or row.size()!=2 or not row[0] is int or row[0] not in range(3) or not left[row[0]]: return -1
		if not row[1] is int or row[1]<times[i][row[0]] or row[1]>1000000: return -1
		left[row[0]] -= 1
		sum += row[1]
	return sum

func restore(c,data) -> bool:
	if not ready(c) or not data is Array or data.size() not in [2,3] or not data[1] is int: return false
	prepare(c)
	var sum := checked_total(data[0])
	if sum<0 or (data[1] and (data[1]<goal or data[1]>6000000)): return false
	if data[0].size()==6 and (not data[1] or data[1]>sum): return false
	nights = data[0].duplicate(true)
	best = data[1]
	# Old saves kept only the record total. Recover the crew list only
	# when the completed roster actually earned that total.
	winners = []
	if data.size()==3 and best and checked_total(data[2])==best and data[2].size()==6:
		winners = data[2].duplicate(true)
	elif nights.size()==6 and sum==best: winners = nights.duplicate(true)
	return true

func key(ui,code: int):
	var c = ui.s.council
	var w = c.coach
	if code==KEY_ESCAPE:
		ui.open("last_coach")
		return
	if not ready(c) or not w.available(c) or w.job>=0: return
	if code==KEY_V and display():
		ui.game.headgate.cabinet.visit(ui)
		return
	if code==KEY_Z and nights:
		nights.pop_back()
		hint = -1
		ui.game.store_progress()
	elif code==KEY_R and nights.size()==6:
		nights.clear()
		ui.game.store_progress()
	elif code==KEY_H and nights.size()<6:
		var low := 9999999
		for town in 3:
			var n := finish_with(town)
			if n>=0 and n<low:
				hint = town
				low = n
	elif code in range(KEY_1,KEY_4) and nights.size()<6:
		var town := code-KEY_1
		if not remaining()[town]: return
		hint = -1
		w.separate_records()
		w.fleet = 6+town
		w.start(ui,6+nights.size())
		return
	else: return
	if code in [KEY_Z,KEY_R]: ui.game.refresh()
	ui.open("lantern_fair")

func page(ui):
	var c = ui.s.council
	var w = c.coach
	var index := nights.size()
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Lantern Fair    /    "+("Closing night" if index==6 else w.TITLES[6+index]))
	if not ready(c):
		ui.copy("Each town sends its volunteers twice. Finish all six original evenings and the three summer brigade drills to open the fair.")
		for i in 3:
			if not c.water.drills[i]: ui.copy(w.STOPS[i]+"    /    "+c.water.JOBS[i+3])
		if 0 in c.water.drills: ui.button(ui.sheet,"Summer water    /    Volunteer brigade",ui.open.bind("fire_drills"),ui.GREEN)
		ui.button(ui.sheet,"Esc    Back to evenings",key.bind(ui,KEY_ESCAPE),ui.INK)
		return
	prepare(c)
	ui.copy(REQUESTS[index] if index<6 else "The last coach carries the empty lanterns. At the depot the children have left a light in every window for the volunteers.")
	if index<6:
		ui.copy("Each crew takes two nights. Compare their fastest trips below. All stop at the depot. Finish for $3 extra per passenger booking, or $5 for gold.")
	else:
		ui.copy(("Gold! " if total()==goal else "You finished %d trains over gold. "%(total()-goal))+"Your best fair earns $%d extra on every passenger booking."%fee())
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation",20)
	ui.sheet.add_child(grid)
	for label in ["Evening","Red Bluff","Cottonwood","Silver Bend","Trains run"]:
		ui.label(grid,label,17,ui.GREEN,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in 6:
		ui.label(grid,w.TITLES[i+6],17,ui.RED if i==index else ui.INK,i==index)
		for town in 3:
			var done: bool = i<index and nights[i][0]==town
			var label: String = str(times[i][town])+("    ✓" if done else "")
			ui.label(grid,label,17,ui.GREEN if done else ui.INK,done).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ui.label(grid,str(nights[i][1]) if i<index else "Tonight" if i==index else "—",17,ui.RED if i==index else ui.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var score := "%d trains run    /    Gold in %d"%[total(),goal]
	if best: score += "    •    Best %d    /    +$%d fares"%[best,fee()]
	ui.label(ui.sheet,score,18,ui.GREEN,true)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if index<6:
		for town in 3:
			var left: int = remaining()[town]
			var label: String = "%d    "%(town+1)+w.STOPS[town]+"    /    "+("Off duty" if not left else "Two nights" if left==2 else "One night")
			if left and hint>=0:
				label += "\nBest finish    %d trains"%finish_with(town)
			elif left:
				label += "\n+ "+w.STOPS[crews[town][0]]+("    /    Two seats" if crews[town][1]==2 else "    /    One seat")
			var b = ui.button(row,label,key.bind(ui,KEY_1+town),ui.RED if town==hint else ui.GREEN)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = not left
			if town==hint: b.name = "FairHint"
		row = HBoxContainer.new()
		ui.sheet.add_child(row)
		ui.button(row,"H    Suggest crew",key.bind(ui,KEY_H),ui.INK)
	else: ui.button(row,"R    New fair",key.bind(ui,KEY_R),ui.GREEN)
	if display(): ui.button(row,"V    Lamps",key.bind(ui,KEY_V),ui.GREEN)
	if index: ui.button(row,"Z    Redo last night",key.bind(ui,KEY_Z),ui.INK)
	ui.button(row,"Esc    Back to evenings",key.bind(ui,KEY_ESCAPE),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
