extends RefCounted

# One shared dispatch frees the baggage crew for a paper theatre.
# Keep its date even after the receipt falls out of the rolling register.
var invitation := 0
var started := false
var dates := []
var choices := []
const PARTS := ["The backdrop","The little courier","The weather"]
const NAMES := ["The orchard","The canyon","An owl","A jackrabbit","The rain","The wind"]
const ASK := [
	"Edith has saved the long ends of the Gazette paper. Send her tracing to a neighbour who can fill in the view.",
	"Mrs. Reed needs a messenger small enough to slip under a locked station door. Her pupils have two patterns.",
	"Mr. Bell can make a whole storm behind a bedsheet. He needs one last parcel for his band."
]
const SEND := [
	"Inés lays apple leaves on the tracing and rubs the veins through with charcoal.",
	"The Diaz brothers score a row of sandstone ledges with the back of a pocketknife.",
	"Mr. Bell cuts two wings from a ruined score. Each feather has a note at the tip.",
	"Edith folds a spring into the hind legs. The first leap clears the ink bottle.",
	"Edith fills a tin with loose type. Turn it slowly and the first drops hit the roof.",
	"The pupils notch a reed from the creek. A breath across it rattles every pane."
]
const HOME := [
	"Edith hangs the orchard upside down. Inés turns it round and a paper apple falls off.",
	"The canyon stands in four folds. From the aisle you can see all the way to the river.",
	"The children hinge the wings with thread. The owl bows twice before it takes off.",
	"Mrs. Reed pins a cotton tail on the rabbit so the back row can follow it.",
	"The band rehearses a shower so convincing that the porter brings in the washing.",
	"The youngest horn player blows the reed. Six hats go sailing down the aisle."
]

func pack() -> Array:
	return [invitation,started,dates,choices]

func restore(data: Variant, today: int, entries: Array):
	invitation = 0
	started = false
	dates = []
	choices = []
	for i in range(entries.size()-1,-1,-1):
		if entries[i].get("errands",[]).size()>=2:
			invitation = entries[i].day
			break
	if not data is Array or data.size()!=4: return
	if not data[0] is int or data[0]<1 or data[0]>=today or not data[1] is bool: return
	if not data[2] is Array or not data[3] is Array or data[2].size()>6: return
	if not data[1] and data[2].size()>0: return
	if data[3].size()!=(data[2].size()+1)/2: return
	var prior: int = data[0]
	for date in data[2]:
		if not date is int or date<=prior or date>=today: return
		prior = date
	for pick in data[3]:
		if not pick is int or pick not in [0,1]: return
	invitation = data[0]
	started = data[1]
	dates = data[2].duplicate()
	choices = data[3].duplicate()

func route(part: int, pick: int, returning: bool) -> int:
	var other := (part+1+pick)%3
	return other*3+part if returning else part*3+other

func job(s,p: int,f: int) -> String:
	if not started or dates.size()==6 or s.district.pledge>=0: return ""
	var part := dates.size()/2
	if dates.size()%2:
		if route(part,choices.back(),true)==3*p+f:
			return "Bring back "+NAMES[2*part+choices.back()].to_lower()
	else:
		for pick in 2:
			if route(part,pick,false)==3*p+f: return "Shadow play    /    "+NAMES[2*part+pick]
	return ""

func deliver(s, p: int, f: int, notes: Array):
	if job(s,p,f).is_empty(): return
	var part := dates.size()/2
	var returning := dates.size()%2==1
	if not returning: choices.append((f-p+2)%3)
	dates.append(s.day)
	var i: int = part*2+choices[part]
	notes.append("Shadow play    •    "+(HOME[i] if returning else SEND[i]))

func begin(ui):
	if not invitation or started: return
	started = true
	ui.open("shadow_play")
	ui.game.store_progress()

func back(s) -> String:
	for entry in s.register.entries:
		if entry.has("errands"): return "errand_week"
	return "register"

func page(ui):
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading("An hour to spare")
	ui.label(ui.sheet,"THE BAGGAGE CREW’S SHADOW PLAY     /     %d of 6 trips"%dates.size(),15,ui.RED,true)
	var stage := preload("res://shadow_stage.gd").new()
	stage.picks = choices.slice(0,dates.size()/2)
	ui.sheet.add_child(stage)
	if not started:
		ui.copy("“On day %d we put two errands on one train. Know what we did with the hour we saved? Stretched a sheet between two baggage carts. Now we need a story.”"%invitation)
		ui.copy("Choose a backdrop, a messenger and a storm. Each takes a pair of trips. Other trains can run between them.")
		ui.button(ui.sheet,"Help the crew",begin.bind(ui))
	elif dates.size()==6:
		var place: String = ["the last apple tree","a ledge above the river"][choices[0]]
		var hero: String = ["owl","jackrabbit"][choices[1]]
		var storm: String = ["the rain blurs every word","the wind blows the ink away"][choices[2]]
		ui.copy("At %s a little %s finds a letter for the night porter. Just then %s."%[place,hero,storm])
		ui.copy(["The owl holds the paper to the lamp. The pen has pricked a row of tiny holes. The letters shine on the wall.","The rabbit jumps into the beam. Two long ears spell out the message in the old signal code."][choices[1]])
		ui.copy("“Come home early.” The porter turns round. His children are holding the lamp.")
	else:
		var part := dates.size()/2
		var returning := dates.size()%2==1
		ui.label(ui.sheet,(ui.s.TOWNS[part]+"    /    "+PARTS[part]),18,ui.GREEN,true)
		if returning: ui.copy(SEND[part*2+choices.back()])
		else: ui.copy(ASK[part])
		if ui.s.district.pledge>=0:
			ui.copy("The crew waits until the donated trip is over.")
		else:
			ui.label(ui.sheet,"Passengers   →   Freight     •     Dispatch to choose",15,ui.RED)
			for pick in [choices.back()] if returning else [0,1]:
				var key := route(part,pick,returning)
				var title: String = ("Bring back "+NAMES[part*2+pick].to_lower()) if returning else NAMES[part*2+pick]
				ui.button(ui.sheet,"%s    /    %s   →   %s"%[title,ui.s.TOWNS[key/3],ui.s.TOWNS[key%3]],ui.preview_route.bind(key))
	for i in dates.size()/2:
		ui.label(ui.sheet,"Day %d    •    %s    /    %s"%[dates[2*i+1],ui.s.TOWNS[i],NAMES[i*2+choices[i]]],15,ui.GREEN,true)
	var destination := back(ui.s)
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	if dates.size()==6:
		stage.controls(ui,footer)
		ui.button(footer,"Visit the window",ui.view.bind(ui.game.theatre_view))
	ui.button(footer,"Back to errands aboard    ·    Esc" if destination=="errand_week" else "Back to register    ·    Esc",ui.open.bind(destination),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
