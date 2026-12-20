extends RefCounted

# Rows on the proof are coaches, columns are freight. The compositor
# can only set services that run with that pair in a completed valley.
const SERVICES := {
	"local":[0,1,2,3,4,5,6,7,8],"bend":[2,5,6,7,8],"east":[1,3,4,5,7],
	"west":[0,1,2,3,6],"limited":[1,3],"canyon":[2,6],"flyer":[5,7],
	"halt":[4,5,7,8],"flats":[1,3,4,5,7]
}
const NEWS := [
	"The printer put a copy in the barber’s window. By noon half the Bluff had a new haircut and the other half knew when to catch the train.",
	"Mrs. Reed pinned the sheet above the water bucket. Every child who came up for a drink went back knowing when the freight was due.",
	"The nurses folded our timetable into a fan. The lady in the last bed can tell you the next train with her eyes shut.",
	"Tomás pasted the timetable inside his hat. At the dock today he took it off to consult it and three ladies bowed back.",
	"The school bell rang just as we pulled in. The children have appointed a committee to see which of us was early.",
	"Dr. Chen marked the quiet trains in blue. One little boy marked all the others in red and asked to sit outside.",
	"The band copied the departure times onto its music stands. Mr. Bell says this is the first rehearsal that ever finished on time.",
	"The twins cut the page into nine little strips. By supper they had put it together again, with the last train first.",
	"The night nurse set a lamp behind the paper. From the lift, each little square of type looked like a window in a house."
]
var lines := ["","","","","","","","",""]
var days := [0,0,0,0,0,0,0,0,0]
var printed := false
var press := preload("res://traveling_press.gd").new()
var selected := 0
var hint := ""

func ready() -> bool:
	for train in SERVICES:
		if not lines.has(train): return false
	return true

func count() -> int:
	return 9-days.count(0)

func deliver(s,train: String,notes: Array):
	if not printed: return
	if count()==9:
		press.deliver(s,train,notes)
		return
	var key: int = s.manifest[0]*3+s.manifest[1]
	if days[key] or lines[key]!=train: return
	days[key] = s.day
	if count()==9: notes.append("Nico lost three tickets    •    Shift A, N for The Traveling Press.")
	selected = key
	notes.append("The Printer’s Nine    •    %d of 9    /    Shift A"%count())

func restore(s,data: Variant):
	if s.register.crossings.size()!=9 or not data is Array or data.size()!=3: return
	if not data[0] is Array or data[0].size()!=9 or not data[1] is bool or not s.integers(data[2],9,0): return
	var seen := {}
	for key in 9:
		var line = data[0][key]
		if not line is String: return
		if line!="":
			if not SERVICES.has(line) or key not in SERVICES[line]: return
			seen[line] = true
		var day: int = data[2][key]
		if not day: continue
		if not data[1] or day<=s.register.crossings.back() or day>=s.day or data[2].count(day)!=1: return
		for row in s.register.entries:
			if row.day==day and (row.get("train")!=line or row.pair!=[key/3,key%3]): return
	if data[1] and seen.size()!=9: return
	lines = data[0].duplicate()
	printed = data[1]
	days = data[2].duplicate()
	selected = days.find(days.max())

# Search only on request. Prefer a solution that keeps the most type
# already in place. A single suggested change never alters the proof.
func closest() -> Array:
	var best := [10,[]]
	search([],0,best)
	return best[1]

func search(row: Array,cost: int,best: Array):
	if cost>=best[0]: return
	var key := row.size()
	if key==9:
		best[0] = cost
		best[1] = row.duplicate()
		return
	for train in SERVICES:
		if train in row or key not in SERVICES[train]: continue
		row.append(train)
		search(row,cost+int(lines[key]!="" and lines[key]!=train),best)
		row.pop_back()

func suggest(ui):
	if ui.page!="proof" or printed or ready(): return
	var solution := closest()
	if lines[selected]!="": selected = lines.find("")
	for key in 9:
		if lines[key]!="" and lines[key]!=solution[key]:
			selected = key
			break
	hint = "Try %s for %s."%[ui.branch_jobs.TRAINS[solution[selected]],pair(ui.s,selected)]
	ui.open("proof")

func pair(s,key: int) -> String:
	return "%s coach, %s freight"%[s.TOWNS[key/3],s.TOWNS[key%3]]

func pick(ui,key: int):
	if ui.page!="proof": return
	selected = key
	if printed:
		if days[key]: ui.open("proof")
		else: ui.resume_pass(lines[key],key)
		return
	var available := [""]
	for train in SERVICES:
		if key in SERVICES[train]: available.append(train)
	var old: String = lines[key]
	lines[key] = available[(available.find(old)+1)%available.size()]
	if not ui.game.store_progress():
		lines[key] = old
		return
	hint = ""
	ui.game.desk_sound(preload("res://audio/clack.wav"),.9+.04*key)
	ui.open("proof")

func print_sheet(ui):
	if ui.page!="proof" or printed or not ready(): return
	printed = true
	if not ui.game.store_progress():
		printed = false
		return
	ui.game.desk_sound(preload("res://audio/punch.wav"))
	ui.open("proof")

func page(ui,cells: Array):
	var s = ui.s
	var title := "Set the type"
	if printed: title = "%d of 9 trains"%count() if count()<9 else "Valley edition"
	ui.heading("The Printer’s Nine    /    "+title)
	if not printed:
		ui.copy("“One train for every square, please. I’ve only got one piece of type for each name.”    — Edith")
		ui.copy("Rows are coaches. Columns are freight. Click or press 1–9 to cycle through suitable trains. Red names repeat.")
	else:
		ui.copy("Choose a train to run its printed fares. Select a dated square to read the news." if count()<9 else "“Every window in town has a copy. I saved the first one off the press for you.”    — Edith")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	ui.sheet.add_child(grid)
	for key in 9:
		var train: String = lines[key]
		var mark := "Day %d"%days[key] if days[key] else str(key+1)
		var text := "%s    •    %s → %s\n%s"%[mark,s.TOWNS[key/3],s.TOWNS[key%3],ui.branch_jobs.TRAINS.get(train,"—")]
		var color = ui.INK if not train or days[key] else (ui.RED if lines.count(train)>1 else ui.GREEN)
		var b = ui.button(grid,text,pick.bind(ui,key),color)
		b.custom_minimum_size = Vector2(284,76)
		b.tooltip_text = pair(s,key)
		cells.append(b)
	if printed:
		if days[selected]: ui.copy(NEWS[selected])
		else: ui.copy("The date goes on the sheet when the train leaves. Other trips can run in between.")
		ui.button(ui.sheet,"See the timetable at the depot"+("    •    Space to hear Set in Type" if count() else ""),ui.view.bind(ui.game.timetable_view),ui.RED)
		if count()==9:
			var status := "Read The Penny Whistle" if press.dates.size()==3 else "%d of 3 tickets"%press.dates.size()
			ui.button(ui.sheet,"The Traveling Press    •    "+status+"    /    N",ui.open.bind("press_run"))
	elif ready():
		ui.button(ui.sheet,"Print this timetable    •    Keep these nine assignments",print_sheet.bind(ui),ui.RED)
	else:
		ui.copy(hint if hint else "Try the three through trains first. Each has just two possible squares.")
		ui.button(ui.sheet,"Ask Edith for a hint    /    H",suggest.bind(ui))
	ui.button(ui.sheet,"Back to the station    /    Esc",ui.close,ui.INK)
