extends RefCounted

# Each writer sends two different sheets around the triangle. The first
# reader determines which way a sheet travels. The last leg takes it home.
const TITLES := ["The spare key","One blank column","A parcel of shade","The first frost","Three rests","The short bench"]
const WRITERS := ["Edith","Inés","Mr. Bell"]
const OPENINGS := [
	"Edith has found a little brass key in the type drawer. She presses it into the paper and asks who remembers the lock.",
	"Edith saves one column of the Sunday paper for news too small to fit anywhere else.",
	"Inés draws the shadow of her oldest tree at noon. Can the others find a use for a crooked patch of shade?",
	"Inés sends a white apple blossom pressed last spring. Tonight the fruit comes in before the frost.",
	"Mr. Bell leaves three rests in a new piece. He asks the others what they hear in the gaps.",
	"Mr. Bell needs a bench short enough for a child at the piano. He draws a pair of dangling boots."
]
const LINES := [
	["Inés recognizes the nick. Her father used that key to wind the clock in the old schoolroom.",
	"Mr. Bell finds the clock under a pile of scores. He sends it back with the hands set to recess.",
	"Edith hangs it over the press. Every day at ten the apprentices go outside for a game of jacks."],
	["Mr. Bell writes that a boy in the back row has learned to whistle through the gap in his teeth.",
	"Inés adds that the orchard orioles have started whistling the same three notes.",
	"Edith prints a staff across the column. By Monday the whole street knows the tune."],
	["Mr. Bell turns the sheet sideways. The outline looks just like the roof of an outdoor stage.",
	"Edith prints invitations in the white spaces between the branches. Admission is one folding chair.",
	"Inés sets her own chair in the sun. Every last inch of shade is full of fiddlers."],
	["Edith slips a warning into every paper. The orchard needs hands before the moon clears the ridge.",
	"Mr. Bell sends the whole brass section. They line their instrument cases with clean flour sacks.",
	"Inés collects the last apple from the bell of a tuba. Next spring she saves six blossoms."],
	["Edith hears a loose letter rattling in the press. She tapes the little lead E to the sheet.",
	"Inés hears a ladder knock twice on a branch. She draws two stems against the E.",
	"Mr. Bell asks the players to put down their horns. For three beats, the town plays by itself."],
	["Inés measures the boots against a picking crate and sends a pattern for two little steps.",
	"Edith asks the joiner for a second set. She has seen the apprentice reaching for the high shelves.",
	"Mr. Bell finds both children at the piano. They have put the steps together to play a duet."]
]
var active := -1
var dates := [[],[],[],[],[],[]]

func stars() -> int:
	var mask := 0
	for i in 6:
		if dates[i].size()==3: mask |= 1<<i
	return mask

func count() -> int:
	var n := 0
	for row in dates:
		if row.size()==3: n += 1
	return n

func town(i: int, step: int) -> int:
	return (i/2+step*(1+i%2))%3

func leg(i: int, step: int) -> int:
	return town(i,step)*3+town(i,step+1)

func next(i: int, bag: int) -> int:
	var step: int = dates[i].size()
	if step==3 or bag not in range(3): return -1
	var from := town(i,step)
	return leg(i,step) if from==bag else bag*3+from

func note(i: int, step: int) -> String:
	return "%s    •    %d of 3    /    %s"%[TITLES[i],step+1,LINES[i][step]]

func pending(s, p: int, f: int) -> bool:
	return active>=0 and s.postmarks.mask==511 and s.carries_mail(p) and next(active,p)==p*3+f

func current(day: int) -> int:
	if active>=0: return active
	for i in 6:
		if dates[i].size()==3 and dates[i].back()==day-1: return i
	return -1

func transfer(bag: int) -> bool:
	return active>=0 and town(active,dates[active].size())!=bag

func hint() -> String:
	var step: int = dates[active].size()
	return TITLES[active]+"    /    %d of 3"%(step+1)

func deliver(s, notes: Array):
	if not pending(s,s.manifest[0],s.manifest[1]): return
	var step: int = dates[active].size()
	if town(active,step)!=s.mail_town:
		notes.append("Bag ready    •    "+hint())
		return
	notes.append(note(active,step))
	dates[active].append(s.day)
	if step==2: active = -1

func restore(s, data: Variant):
	if s.postmarks.mask!=511 or not data is Array or data.size()!=7: return
	if not data[0] is int or data[0] not in range(-1,6): return
	var seen := {}
	for i in 6:
		var row = data[i+1]
		if not row is Array or row.size()>3 or (row.size()==3 and data[0]==i): return
		var last := 0
		for step in row.size():
			var day = row[step]
			if not day is int or day<=last or day>=s.day or seen.has(day): return
			var key := leg(i,step)
			for record in s.register.entries:
				if record.day==day and (record.pair!=[key/3,key%3] or note(i,step) not in record.notes): return
			seen[day] = true
			last = day
	active = data[0]
	dates = data.slice(1,7,1,true)

func index(ui):
	ui.heading("Round-robin letters    /    %d of 6"%count())
	ui.copy("Each letter visits all three towns. Choose one to put in the mailbag. Switch at any time. Each letter keeps its place." if count()<6 else "Six gold points around Edith’s seal. The writers send the sheets back for the waiting room, where anyone can read them.")
	for i in 6:
		var status := "Read" if dates[i].size()==3 else ("In the bag" if i==active else "%d of 3"%dates[i].size())
		ui.button(ui.sheet,"%s    /    %s    •    %s"%[WRITERS[i/2],TITLES[i],status],read.bind(ui,i),ui.RED if active==i else ui.GREEN)
	ui.button(ui.sheet,"Back to the album",ui.open.bind("postmarks"),ui.INK)

func read(ui, i: int):
	ui.round_page = i
	ui.open("round_letter")

func carry(ui, i: int):
	active = -1 if i==active else i
	ui.game.store_progress()
	read(ui,i)

func page(ui):
	var s = ui.s
	var i: int = ui.round_page
	var step: int = dates[i].size()
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading(TITLES[i])
	ui.sheet.add_child(preload("res://picnic_print.gd").new(i/2))
	var route := PackedStringArray()
	for n in 4: route.append(s.TOWNS[town(i,n)])
	ui.label(ui.sheet,"  →  ".join(route),16,ui.GREEN,true)
	ui.copy(OPENINGS[i])
	for n in step:
		ui.copy("Day %d    •    "%dates[i][n]+LINES[i][n])
	if step<3:
		var key := next(i,s.mail_town)
		if s.district.pledge>=0:
			ui.copy("The mail waits until the donation is finished.")
		elif key>=0:
			var move := key!=leg(i,step)
			ui.copy(("Move the bag first" if move else "Next train")+"    /    %s passengers, %s freight."%[s.TOWNS[key/3],s.TOWNS[key%3]])
			if active==i: ui.button(ui.sheet,"Preview the bag transfer" if move else "Preview the next train",ui.preview_route.bind(key),ui.RED)
		ui.button(ui.sheet,"Set this letter aside" if active==i else ("Switch to this letter" if active>=0 else "Put in the mailbag"),carry.bind(ui,i),ui.GREEN if active==i else ui.RED)
	else:
		if not ui.game.porch_music.unavailable(ui.game) and not ui.game.moving:
			ui.button(ui.sheet,"Play Post Office Nocturne    /    %d of 6"%count(),ui.view.bind(ui.game.play_nocturne),ui.RED)
		ui.button(ui.sheet,"Visit the gold seal",ui.view.bind(ui.game.seal_view))
	ui.button(ui.sheet,"Back to round-robin letters",ui.open.bind("round_letters"),ui.INK)
