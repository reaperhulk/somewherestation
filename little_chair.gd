extends RefCounted

const OPTIONS := [[1,7],[3,5],[4]]
const TITLES := ["Choose a carpenter","Choose the paint","Set one more place"]
const NAMES := {1:"Marta’s ladder back",7:"Ramón’s spindles",3:"Marigold",5:"Cornflower",4:"An enamel cup"}
const REQUESTS := [
	"Bring the carpenter in the coach. The pickers have saved a bundle of straight boards for the boxcar.",
	"The children can bring their brushes on the school train. Please wedge the paint tin upright between two crates.",
	"Mrs. Reed has a cup for our youngest guest. She’s packed it in straw, but you may hear a little rattle from the boxcar."
]
const NOTES := {
	1:"Marta lays the survey rods across her knees. “Two rungs will do. We’re making a chair for someone who likes to climb.”",
	7:"Ramón turns three spindles on the treadle lathe. His smallest apprentice holds a palm under the curls.",
	3:"They match the yellow of the marigolds along the ditch. A bee inspects the work before it dries.",
	5:"The painters borrow the blue from a china saucer. Inés holds it against the sky and nods.",
	4:"A little girl climbs up, pours half her cider into a saucer and pushes it under the table. Now the dog has a place too."
}
var keys := []
var dates := []
var choice := -1

func restore(s,data: Variant):
	if not data is Array or data.size()!=3 or not data[0] is Array: return
	var n: int = data[0].size()
	if n>3 or not s.integers(data[0],n,0) or not s.integers(data[1],n,1) or not data[2] is int: return
	if data[2]!=-1 and (n==3 or data[2] not in OPTIONS[n]): return
	var last: int = s.sundays.days.back()
	for i in n:
		var day: int = data[1][i]
		if day<=last or day>=s.day or data[0][i] not in OPTIONS[i]: return
		if not s.parcels.consistent(s,day,data[0][i]): return
		for entry in s.register.entries:
			if entry.day==day and entry.get("train","flats")!="flats": return
		last = day
	keys = data[0].duplicate()
	dates = data[1].duplicate()
	choice = data[2]

func choose(ui,key: int):
	choice = key
	ui.game.store_progress()
	if key>=0:
		for ticket in ui.branch_jobs.ranked(ui.s):
			if ticket.train=="flats" and ticket.key==key:
				ui.branch_jobs.choose(ui,ticket)
				return
	ui.open("joinery")

func page(ui):
	var s = ui.s
	var n := keys.size()
	ui.heading("The little chair    /    %d of 3"%n)
	if not n: ui.copy("“All nine of us found a seat,” writes Inés. “Then a child came in with a cup in both hands. Could you make a small chair to fit between ours?”")
	for i in n:
		ui.label(ui.sheet,"Day %d    •    "%dates[i]+NAMES[keys[i]],18,ui.GREEN,true)
		ui.copy(NOTES[keys[i]])
	if n<3:
		ui.label(ui.sheet,TITLES[n]+"    /    Via Cider Flats",19,ui.GREEN,true)
		if s.album.selected>=0 or s.district.pledge>=0:
			ui.copy("Finish the photograph or donation first.")
		else:
			ui.copy("Choose a ticket. The crew will fit your choice permanently when the train takes water at Cider Flats.")
			for key in OPTIONS[n]:
				var title: String = NAMES[key]+"    •    "+s.TOWNS[key/3]+" coach, "+s.TOWNS[key%3]+" freight"
				ui.button(ui.sheet,("Selected    /    " if key==choice else "")+title,choose.bind(ui,key),ui.RED if key==choice else ui.GREEN)
			if choice>=0: ui.button(ui.sheet,"Cancel the order",choose.bind(ui,-1),ui.INK)
	if n: ui.button(ui.sheet,"Visit the little chair",ui.view.bind(ui.game.little_chair_view),ui.RED)
	ui.button(ui.sheet,"One more place    /    Esc",ui.open.bind("sundays"),ui.INK)
