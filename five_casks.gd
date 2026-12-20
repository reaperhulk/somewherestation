extends RefCounted

# One bit per cask, set for the engine end. The dunnage stays put.
const WEIGHTS := [[11,15,21,13,30],[29,18,15,41,16],[33,28,42,12,14]]
const FIXED := [[0,0],[5,0],[0,7]]
const PAIRS := [1,7,4]
const TITLES := ["The sandwich","A table for two","The Sunday train"]
const NOTES := [
	"“Remember that sandwich we shipped to Red Bluff? The fellow who found it is coming to lunch. Bring him and a car of cider for Cottonwood.”",
	"“He brought his own chair. His sister in Silver Bend has the other one. Leave the 5 lb stool at the engine end for her feet.”",
	"“They’ve invited the whole school. The 7 lb picnic basket is tied down at the brake end. Mind the pies.”"
]
const LETTERS := [
	"He handed me a scrap of wrapping paper. On the back, in pencil, he’d written down everything he thought was in the sandwich. He missed the mustard.",
	"His sister pulled her chair right up beside his. They used the little stool for a table and shared the first sandwich in thirty years.",
	"The children drew a long table on the platform in chalk. Every Sunday we set out two chairs at the head. The other places fill themselves."
]
var dates := []
var mask := 0

func loads(i: int, bits: int) -> Array:
	var pair: Array = FIXED[i].duplicate()
	for j in 5: pair[0 if bits & (1<<j) else 1] += WEIGHTS[i][j]
	return pair

func balanced() -> bool:
	if dates.size()==3: return false
	var pair := loads(dates.size(),mask)
	return pair[0]==pair[1]

func restore(s, previous: int, data: Variant):
	if not data is Array or data.size()!=2 or not data[0] is Array or data[0].size()>3: return
	if not data[1] is int or data[1] not in range(32) or (data[0].size()==3 and data[1]): return
	for i in data[0].size():
		var day = data[0][i]
		if not day is int or day<=previous or day>=s.day or not s.parcels.consistent(s,day,PAIRS[i]): return
		for entry in s.register.entries:
			if entry.day==day and entry.train!="flats": return
		previous = day
	dates = data[0].duplicate()
	mask = data[1]

func move(ui, j: int):
	if dates.size()==3: return
	mask ^= 1<<j
	ui.cask_focus = j
	ui.game.desk_sound(preload("res://audio/atlas_bell.wav") if balanced() else preload("res://audio/clack.wav"),1.15-WEIGHTS[dates.size()][j]*.009)
	ui.open("casks")
	ui.game.store_progress()

func page(ui):
	var i := dates.size()
	ui.heading("Five casks    /    %d of 3"%i)
	if i==3:
		for j in 3:
			ui.label(ui.sheet,"Day %d    •    %s"%[dates[j],TITLES[j]],19,ui.GREEN,true)
			ui.copy(LETTERS[j])
		ui.button(ui.sheet,"Visit the lunch counter",ui.view.bind(ui.game.counter_view_flats))
	else:
		if i: ui.copy(LETTERS[i-1])
		ui.copy(NOTES[i])
		ui.copy("Click a weight or press 1–5 to switch ends. Match the two totals in pounds.")
		var diagram := preload("res://cask_car.gd").new()
		diagram.bits = mask
		diagram.weights = WEIGHTS[i]
		diagram.fixed = FIXED[i]
		diagram.totals = loads(i,mask)
		diagram.custom_minimum_size.y = 123
		ui.sheet.add_child(diagram)
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for j in 5:
			var b = ui.button(row,"%d    %d lb"%[j+1,WEIGHTS[i][j]],move.bind(ui,j),ui.GREEN if mask & (1<<j) else ui.INK)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if balanced():
			if ui.s.album.selected>=0 or ui.s.district.pledge>=0: ui.copy("Finish your photograph or donation first.")
			else:
				for job in ui.branch_jobs.ranked(ui.s):
					if job.train=="flats":
						ui.button(ui.sheet,"Balanced    •    Book "+TITLES[i],ui.branch_jobs.choose.bind(ui,job),ui.RED)
						break
		else:
			var diff: int = diagram.totals[0]-diagram.totals[1]
			ui.label(ui.sheet,"Move %d lb toward the %s end."%[absi(diff)/2,"brake" if diff>0 else "engine"],18,ui.GREEN,true)
	var nav := HBoxContainer.new()
	ui.sheet.add_child(nav)
	if i: ui.button(nav,"Sunday lunch",ui.view.bind(ui.game.lunch_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(nav,"Packing house",ui.open.bind("packing"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
