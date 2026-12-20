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

# The original production remains intact. Each new bill changes just one
# bit of a prior show, and travels out and back before it takes the stage.
const TITLES := ["Wet feathers","The high ledge","Under the apple","A muddy paw",
	"Leaves aloft","Updraft","The runaway hat","A mile in a leap"]
const REVIEWS := [
	"Inés leaves a saucer under the screen to catch the drops from the owl’s wings.",
	"The owl folds its wings and drops straight down. For a second the whole room falls with it.",
	"The rabbit shelters under one enormous apple. A boy in the front row offers it a bite.",
	"A brown thumbprint on the letter brings a cry from the balcony. “That’s my rabbit!”",
	"Apple leaves whirl past the lamp. The smallest one sails out over the audience.",
	"The owl rides a gust without a single flap. Even the fiddle holds its breath.",
	"The rabbit chases the porter’s hat up a tree. He has to borrow a ladder after the show.",
	"A gust catches the rabbit in midair. It lands on the opposite wall of the station."
]
var bills := {}
var current := -1
var part_order := -1
var sent := 0

func premiere():
	current = choices[0]+2*choices[1]+4*choices[2]
	bills[current] = dates.back()

func cast_for(mask: int) -> Array:
	return [mask&1,(mask>>1)&1,mask>>2]

func on_stage() -> Array:
	return cast_for(current) if current>=0 else choices.slice(0,dates.size()/2)

func restore_bills(data: Array, today: int):
	premiere()
	if data.size()!=8 or not data[4] is Dictionary: return
	# ConfigFile writes dictionary keys in numeric order. Validate the
	# chain of one-piece changes in premiere order instead.
	var history: Dictionary = data[4]
	var prior: int = dates.back()
	if history.size()>8 or history.get(current)!=prior: return
	var earned := bills.duplicate()
	var sequence := history.keys()
	for mask in sequence:
		if not mask is int or mask<0 or mask>7 or not history[mask] is int: return
	sequence.sort_custom(func(a,b): return history[a]<history[b])
	for mask in sequence:
		if mask==current: continue
		var day: int = history[mask]
		if day<prior+2 or day>=today: return
		if not earned.has(mask^1) and not earned.has(mask^2) and not earned.has(mask^4): return
		earned[mask] = day
		prior = day
	if not data[5] is int or not earned.has(data[5]): return
	bills = earned
	current = data[5]
	if not data[6] is int or data[6] not in [0,1,2] or bills.has(current^(1<<data[6])): return
	if not data[7] is int or (data[7]!=0 and (data[7]<=prior or data[7]>=today)): return
	part_order = data[6]
	sent = data[7]

func next_piece() -> int:
	return part_order*2+1-cast_for(current)[part_order]

func order_route() -> int:
	return route(part_order,next_piece()%2,sent>0)

func change(ui, part: int):
	if sent or current<0 or (part>=0 and bills.has(current^(1<<part))): return
	part_order = part
	ui.open("paper_bills")
	ui.game.store_progress()

func stage_bill(ui, mask: int):
	if part_order>=0 or not bills.has(mask): return
	current = mask
	ui.game.refresh()
	ui.open("shadow_play")
	ui.game.store_progress()

func playbills(ui):
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("The paper theatre    /    %d of 8"%bills.size())
	ui.label(ui.sheet,"ON STAGE    /    "+TITLES[current]+"    •    Day %d"%bills[current],17,ui.RED,true)
	ui.copy(REVIEWS[current])
	if part_order>=0:
		var key := order_route()
		ui.copy(SEND[next_piece()] if sent else "The crew will keep the old show on stage until the new piece comes home.")
		if ui.s.district.pledge<0:
			ui.label(ui.sheet,"Passengers   →   Freight",16,ui.GREEN,true)
			ui.button(ui.sheet,"%s    /    %s   →   %s"%["Bring back "+NAMES[next_piece()].to_lower() if sent else "Send for "+NAMES[next_piece()].to_lower(),ui.s.TOWNS[key/3],ui.s.TOWNS[key%3]],ui.preview_route.bind(key))
		else:
			ui.copy("The crew waits until the donated trip is over.")
		if not sent: ui.button(ui.sheet,"Set aside the request",change.bind(ui,-1),ui.RED)
	else:
		if bills.size()==8:
			ui.copy("Eight playbills fill the frame. The porter’s children have pencilled in a ninth. “Tonight Papa tells the story.”")
		else:
			ui.copy("Change one piece in two trips, or stage an earlier show to try a different combination.")
			for part in 3:
				var target := current^(1<<part)
				if not bills.has(target):
					var piece: String = NAMES[part*2+cast_for(target)[part]]
					ui.button(ui.sheet,"Make    /    "+piece+"    •    "+TITLES[target],change.bind(ui,part))
		if bills.size()>1:
			ui.label(ui.sheet,"STAGE A SAVED SHOW",15,ui.RED,true)
			var row: HBoxContainer
			var count := 0
			for mask in bills:
				if mask==current: continue
				if count%2==0:
					row = HBoxContainer.new()
					ui.sheet.add_child(row)
				ui.button(row,TITLES[mask]+"   ·   Day %d"%bills[mask],stage_bill.bind(ui,mask)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				count += 1
	ui.button(ui.sheet,"Back to the play    ·    Esc",ui.open.bind("shadow_play"),ui.INK)

func pack() -> Array:
	return [invitation,started,dates,choices,bills,current,part_order,sent]

func restore(data: Variant, today: int, entries: Array):
	bills = {}
	current = -1
	part_order = -1
	sent = 0
	invitation = 0
	started = false
	dates = []
	choices = []
	for i in range(entries.size()-1,-1,-1):
		if entries[i].get("errands",[]).size()>=2:
			invitation = entries[i].day
			break
	if not data is Array or data.size() not in [4,8]: return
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
	if dates.size()==6: restore_bills(data,today)

func route(part: int, pick: int, returning: bool) -> int:
	var other := (part+1+pick)%3
	return other*3+part if returning else part*3+other

func job(s,p: int,f: int) -> String:
	if not started or s.district.pledge>=0: return ""
	if dates.size()==6:
		if part_order<0 or order_route()!=3*p+f: return ""
		return ("Bring back " if sent else "Send for ")+NAMES[next_piece()].to_lower()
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
	if part_order>=0:
		if sent:
			current = current^(1<<part_order)
			bills[current] = s.day
			sent = 0
			part_order = -1
			notes.append("Shadow play    •    "+TITLES[current]+" opens at the freight window.")
		else:
			sent = s.day
			notes.append("Shadow play    •    "+SEND[next_piece()])
		return
	var part := dates.size()/2
	var returning := dates.size()%2==1
	if not returning: choices.append((f-p+2)%3)
	dates.append(s.day)
	if dates.size()==6: premiere()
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
	var caption := "THE BAGGAGE CREW’S SHADOW PLAY     /     %d of 6 trips"%dates.size()
	if dates.size()==6: caption = "THE BAGGAGE CREW’S SHADOW PLAY     /     %d of 8 shows"%bills.size()
	ui.label(ui.sheet,caption,15,ui.RED,true)
	var stage := preload("res://shadow_stage.gd").new()
	stage.picks = on_stage()
	ui.sheet.add_child(stage)
	if not started:
		ui.copy("“On day %d we put two errands on one train. Know what we did with the hour we saved? Stretched a sheet between two baggage carts. Now we need a story.”"%invitation)
		ui.copy("Choose a backdrop, a messenger and a storm. Each takes a pair of trips. Other trains can run between them.")
		ui.button(ui.sheet,"Help the crew",begin.bind(ui))
	elif dates.size()==6:
		var place: String = ["the last apple tree","a ledge above the river"][stage.picks[0]]
		var hero: String = ["owl","jackrabbit"][stage.picks[1]]
		var storm: String = ["the rain blurs every word","the wind blows the ink away"][stage.picks[2]]
		ui.copy("At %s a little %s finds a letter for the night porter. Just then %s."%[place,hero,storm])
		ui.copy(["The owl holds the paper to the lamp. The pen has pricked a row of tiny holes. The letters shine on the wall.","The rabbit jumps into the beam. Two long ears spell out the message in the old signal code."][stage.picks[1]])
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
	if dates.size()==6:
		var title: String = TITLES[current]+"    /    Day %d"%bills[current]
		if part_order>=0: title = ("Collect " if sent else "Request ")+NAMES[next_piece()].to_lower()
		ui.button(ui.sheet,"Playbills    •    "+title,ui.open.bind("paper_bills"))
	for i in 0 if dates.size()==6 else dates.size()/2:
		ui.label(ui.sheet,"Day %d    •    %s    /    %s"%[dates[2*i+1],ui.s.TOWNS[i],NAMES[i*2+choices[i]]],15,ui.GREEN,true)
	var destination := back(ui.s)
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	if dates.size()==6:
		stage.controls(ui,footer)
		ui.button(footer,"Visit the window",ui.view.bind(ui.game.theatre_view))
	ui.button(footer,"Back to errands aboard    ·    Esc" if destination=="errand_week" else "Back to register    ·    Esc",ui.open.bind(destination),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
