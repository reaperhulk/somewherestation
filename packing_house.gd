extends RefCounted

# Inés saves enough from the bruised apples for three improvements.
const PAIRS := [1,3,4]
const TITLES := ["The long counter","A patch of shade","Three tin cups"]
const REQUESTS := [
	"Inés writes, “The pickers keep eating lunch on the upturned crates. Yesterday we shipped a perfectly good sandwich to Red Bluff. Could your freight crew spare a few boards?”",
	"“We have a counter now. At noon the planks get hot enough to toast bread. Is anyone coming our way who can sew a length of striped canvas?”",
	"“Every child in Cottonwood wants to try the first pressing. Send the children and a box of tin cups. I’ll put the small ones up front.”"
]
const STORIES := [
	"The freight crew saved the straightest boards for a counter. Someone carved a little sandwich into the end grain.",
	"The sewing circle cut a scalloped edge in the canvas. The pickers take turns sitting in the stripe of red light.",
	"Three cups went missing before the first pour. Inés found the children tapping them against the rail, playing the tune they heard on the way out."
]
var dates := []
var verses := 0

func restore(s, data: Variant):
	if s.orchard.count()!=6 or not data is Array or data.size()>3 or not s.integers(data,data.size(),1): return
	var last: int = s.orchard.dates.max()
	for i in data.size():
		if data[i]<=last or data[i]>=s.day or not s.parcels.consistent(s,data[i],PAIRS[i]): return
		last = data[i]
	dates = data.duplicate()

func ready(s) -> bool:
	return dates.size()<3 and s.orchard.count()==6 and s.done==7 and s.district.pledge<0 and s.album.selected<0 and s.manifest[0]*3+s.manifest[1]==PAIRS[dates.size()]

func deliver(s, notes: Array):
	if not ready(s): return
	notes.append("Cider Flats    •    "+TITLES[dates.size()])
	dates.append(s.day)

func page(ui):
	var s = ui.s
	var n := dates.size()
	ui.heading("The packing house    /    %d of 3"%n)
	if n<3:
		var key: int = PAIRS[n]
		ui.copy(REQUESTS[n])
		ui.copy("Take passengers for %s and freight for %s via Cider Flats. The crew will help while the tender fills."%[s.TOWNS[key/3],s.TOWNS[key%3]])
		if s.district.pledge>=0 or s.album.selected>=0:
			ui.copy("Finish the donation or photograph first.")
		elif ready(s):
			ui.button(ui.sheet,"Via Cider Flats    •    "+TITLES[n],ui.game.run_east.bind(false,true),ui.RED)
		else:
			ui.button(ui.sheet,"Plan the train    /    "+TITLES[n],ui.preview_route.bind(key),ui.RED)
	for i in n:
		ui.copy("Day %d    /    %s\n%s"%[dates[i],TITLES[i],STORIES[i]])
	if n==3: ui.button(ui.sheet,"Three tin cups    /    %d of 3"%verses,ui.play_cups,ui.RED)
	if n: ui.button(ui.sheet,"Visit the counter",ui.view.bind(ui.game.counter_view_flats))
	ui.button(ui.sheet,"Back to the east line",ui.open.bind("east"),ui.INK)
