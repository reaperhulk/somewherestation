extends RefCounted

# The first circuit sends parts to the relay town. On the second,
# inspectors ride out there and the tools go back to the lending shop.
const ROUTES := [Vector2i(1,0),Vector2i(2,1),Vector2i(0,2),Vector2i(0,1),Vector2i(1,2),Vector2i(2,0)]
const JOBS := ["Switch points","Long ties","Target lamp","Gauge check","Load test","Night test"]
const REPORTS := [
	"Marta rubs chalk on the new points. A thin blue line shows where the steel still needs filing.",
	"Inés counts the rings on a cut end. The ties are older than the orchard.",
	"Mr. Bell holds a red lens against the sun. A little round sunset slides across his sleeve.",
	"The gauge slips into place. Marta erases the detour from her map and leaves a blue smudge.",
	"A car of windfalls rolls across without a wobble. Mrs. Reed lets the children divide the load.",
	"Dr. Chen watches the lamp turn. The engineer sees green all the way from the bridge."
]
const LAST := [
	"Edith prints the new timetable in blue. On the first copy Marta draws a little bird where the detour used to be.",
	"Three baskets go up to the cab. By the next stop there are six apple cores lined up along the sill.",
	"Mr. Bell calls the last train home with a low note on his horn. Three green lights answer in turn."
]
var dates := [0,0,0,0,0,0]

func ready(relays: int, job: int) -> bool:
	return job>=0 and job<mini(relays,6) and not dates[job] and (job<3 or dates[job-3]>0)

func pending(s, p: int, f: int) -> int:
	if not s.yard.relays or s.district.pledge>=0: return -1
	var job := ROUTES.find(Vector2i(p,f))
	return job if ready(s.yard.relays,job) else -1

func deliver(s, job: int) -> String:
	dates[job] = s.day
	return "Switch crew    /    "+s.TOWNS[job%3]+"    •    "+JOBS[job]

func restore(relays: int, day: int, data: Variant):
	if not data is Array or data.size()!=6: return
	for job in 6:
		var date = data[job]
		if not date is int or date<=0 or date>=day or date in dates: continue
		if ready(relays,job) and (job<3 or date>dates[job-3]): dates[job] = date

func next_job(s, town: int) -> int:
	var job := town+3 if dates[town] else town
	return job if s.district.pledge<0 and ready(s.yard.relays,job) else -1

func report(ui, town: int):
	var s = ui.s
	ui.heading(s.TOWNS[town]+"    /    Switch crew")
	for job in [town,town+3]:
		if dates[job]:
			ui.label(ui.sheet,JOBS[job]+"    •    Day %d"%dates[job],18,ui.GREEN,true)
			ui.copy(REPORTS[job])
		else:
			if s.yard.relays<=job:
				ui.copy("Solve relay %d to unlock the %s."%[job+1,JOBS[job].to_lower()])
			else:
				ui.copy("Finish or cancel the donation to send the %s."%JOBS[job].to_lower())
			break
	if 0 not in dates and dates[town+3]==dates.max(): ui.copy(LAST[town])
	ui.button(ui.sheet,"Back to the toy train    /    Esc",ui.close,ui.INK)

func title() -> String:
	return "Switch crew    /    %d of 6"%(6-dates.count(0))

func page(ui):
	var s = ui.s
	ui.heading(title())
	ui.copy("Send parts, then bring the inspectors. Each paid train carries the crew’s order with its usual load. Passengers come first on each line.")
	if s.district.pledge>=0 and 0 in dates:
		ui.copy("Finish or cancel the donation before carrying a crew order.")
	for town in 3:
		var job := town+3 if dates[town] else town
		var last := town+3 if dates[town+3] else town
		var heading: String = s.TOWNS[town]
		if dates[last]:
			heading += "    /    "+JOBS[last]+"    •    Day %d"%dates[last]
		ui.label(ui.sheet,heading,18,ui.GREEN,true)
		if dates[last]: ui.copy(REPORTS[last])
		if dates[job]: continue
		if job>=s.yard.relays:
			ui.label(ui.sheet,"Solve relay %d for the %s."%[job+1,JOBS[job].to_lower()],16,ui.INK)
			continue
		var pair: Vector2i = ROUTES[job]
		var line: String = JOBS[job]+"    /    "+s.TOWNS[pair.x]+" → "+s.TOWNS[pair.y]
		ui.button(ui.sheet,line,ui.preview_route.bind(pair.x*3+pair.y)).disabled = s.district.pledge>=0
	if 0 not in dates: ui.copy(LAST[dates.find(dates.max())%3])
	var visits := HBoxContainer.new()
	ui.sheet.add_child(visits)
	if dates.count(0)<6:
		ui.button(visits,"See the toy signals",ui.view.bind(ui.game.toy_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(visits,"Back to the "+("yard" if ui.repair_return=="yard" else "station notes")+"    /    Esc",ui.open.bind(ui.repair_return),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
