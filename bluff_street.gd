extends RefCounted

# Planner keys, passenger row first. The store opens freight service,
# then the hotel makes the last two connections possible.
const TRAINS := [0,3,6,1,2]
const SHOPS := ["Map room","Feed store","Tin shop","Reading room","Bakery"]
const OWNERS := ["Marta","Tomás","Ramón","Edith","Elena"]
const INVITATIONS := [
	"“I’ve drawn the creek on the back of a flour sack. Bring both cars to Red Bluff and we’ll spread it out where everyone can see.”",
	"“The stage horses have found my empty shed. Could you send the Cottonwood folks along with the next load for Red Bluff? They know what a horse eats.”",
	"“I promised the Silver Bend folks a concert on opening day. Send them west with the freight. I’ll make the smallest whistle you ever saw.”",
	"“Two crates of papers and only one chair. Bring the Red Bluff passengers on the Cottonwood freight run. I’ll ask the hotel for a bench.”",
	"“The dough is rising. Send our passengers on the Silver Bend freight run and I’ll have a loaf cooling on each sill by the time they get here.”"
]
const WORDS := [
	"Marta spreads the survey across two desks. A boy runs his finger over the new line, right off the paper and up her sleeve. She fetches another sheet.",
	"Tomás hangs an oat sack on the door to show the store is open. The first customer walks in on four legs, still hitched to a cart.",
	"Ramón cuts a whistle from the last scrap of roof tin. Now the little ones along the fence can bring the whole procession to a halt.",
	"Edith has left space for one more reader at the table. A freight hand pulls up the chair and reads the weather aloud to his sleeping daughter.",
	"Elena sets a tray on the blue tile. The first five loaves are for the neighbors. The sixth rides back to the station in your hatbox."
]
const ENDINGS := [
	"Marta draws a square around the five doorways and writes ‘town’ inside it.",
	"Tomás leads the mare past five open doors. She knows which one keeps the oats.",
	"Ramón blows his little whistle. Five shopkeepers step out onto the walk.",
	"Edith sets five addresses in type. At last the Gazette has a street directory.",
	"Elena makes a sixth delivery. This time the crew brings their own plates."
]
var pipes := preload("res://dock_chimes.gd").new()
var papers := 0
var gold := false

func restore_round(data: Variant):
	if not data is int or data<0 or data>63: return
	for i in 5:
		if data&(1<<i) and not dates[i]: return
	papers = data&31
	gold = data==63

var dates := [0,0,0,0,0]

func count() -> int:
	return 5-dates.count(0)

func restore(s, data: Variant):
	if s.level<2 or not s.integers(data,5,0): return
	for i in 5:
		var day: int = data[i]
		if not day: continue
		if day>=s.day or day<4 or data.count(day)>1 or (i>=3 and (s.level<3 or day<7)): return
		for row in s.register.entries:
			if row.day==day and row.pair[0]*3+row.pair[1]!=TRAINS[i]: return
	dates = data.duplicate()

func pending(s) -> int:
	if s.done!=7 or s.level<2 or s.district.pledge>=0 or s.album.selected>=0: return -1
	var i := TRAINS.find(s.manifest[0]*3+s.manifest[1])
	if i<0 or dates[i] or (i>=3 and s.level<3): return -1
	return i

func deliver(s, notes: Array):
	var i := pending(s)
	if i<0: return
	dates[i] = s.day
	notes.append("Red Bluff    •    "+SHOPS[i]+" opened")

# A new coach service gets first choice once the hotel opens.
# Never suggest replacing a booking or displacing a penciled train.
func invitation(s) -> int:
	if s.level<2 or s.district.pledge>=0 or s.album.selected>=0: return -1
	var reminder: int = s.reminder() if not (s.done&3) else -1
	for i in ([3,4,0,1,2] if s.level>=3 else [0,1,2]):
		var key: int = TRAINS[i]
		if dates[i] or (reminder>=0 and reminder!=key): continue
		if s.manifest[0] in [-1,key/3] and s.manifest[1] in [-1,key%3]: return i
	return -1

func invite(ui, shop: int):
	if ui.page!="west" or shop!=invitation(ui.s): return
	for row in ui.branch_jobs.ranked(ui.s):
		if row.train=="west" and row.key==TRAINS[shop]:
			ui.branch_jobs.choose(ui,row)
			return

func latest(day: int) -> int:
	return dates.find(day-1) if day>1 else -1

func book(ui):
	var s = ui.s
	ui.heading("Bluff Street    /    %d of 5"%count())
	if count()==5:
		ui.copy(ENDINGS[dates.find(dates.max())])
	else:
		ui.copy("Choose a shop to preview its train. Book both fares and fill the tender, then choose 6 and Run west. Local trains and donations leave the lot open.")
		if s.district.pledge>=0: ui.copy("Finish or cancel the donation to plan a shop.")
		elif s.album.selected>=0: ui.copy("Finish the photograph on the local line first.")
	for i in 5:
		var key: int = TRAINS[i]
		if dates[i]:
			ui.button(ui.sheet,"%s    /    Day %d    •    Read"%[SHOPS[i],dates[i]],read.bind(ui,i))
		else:
			var route := "%s passengers    •    %s freight"%[s.TOWNS[key/3],s.TOWNS[key%3]]
			var locked: bool = i>=3 and s.level<3
			if locked: route = "Build the Copper Hotel"
			if pending(s)==i:
				ui.button(ui.sheet,SHOPS[i]+"    /    Ready to run west",ui.open.bind("west"),ui.RED)
			else:
				ui.button(ui.sheet,SHOPS[i]+"    /    "+route,ui.preview_route.bind(key),ui.RED).disabled = locked or s.district.pledge>=0 or s.album.selected>=0
	if count():
		var visits := HBoxContainer.new()
		ui.sheet.add_child(visits)
		ui.button(visits,"Walk Bluff Street",ui.view.bind(ui.game.bluff_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(visits,"Paper route",ui.paper_route).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if dates[2]:
			ui.button(visits,"The dock chimes    /    %d of 3"%pipes.count(),ui.open.bind("pipes")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Back to the line",ui.open.bind("west"),ui.INK)

func read(ui, i: int):
	ui.bluff_shop = i
	ui.open("bluff_letter")

func opening_count(i: int) -> int:
	# The dated letter keeps the arrangement from the night it opened.
	var doors := 0
	for day in dates:
		if day and day<=dates[i]: doors += 1
	return doors

func note(ui, i: int):
	ui.heading(SHOPS[i]+"    /    Day %d"%dates[i])
	ui.label(ui.sheet,"Red Bluff    •    "+OWNERS[i],19,ui.GREEN,true)
	ui.copy(WORDS[i])
	ui.s.parcels.replies(ui,i)
	var doors := HBoxContainer.new()
	ui.sheet.add_child(doors)
	ui.button(doors,"Visit the "+SHOPS[i].to_lower(),ui.view.bind(ui.game.bluff_view.bind(i)),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var count := int(ui.s.parcels.stamp(i,1)>0)+int(ui.s.parcels.stamp(i,2)>0)
	var yard = ui.button(doors,"Delivery door    %d/2"%count,ui.view.bind(ui.game.delivery_door_view.bind(i)),ui.GREEN)
	yard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yard.tooltip_text = "Green diamond    •    Cottonwood reply\nBlue diamond    •    Silver Bend reply"
	var music = ui.game.porch_music
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	var title: String = "Five Doors West    /    "+music.DOORS[i]
	var play: Button = ui.button(row,title,music.depart.bind(ui.game,opening_count(i),false,i))
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.disabled = music.unavailable(ui.game)
	ui.button(row,"Stop music",music.silence)
	ui.button(ui.sheet,"Back to Bluff Street",ui.open.bind("bluff_book"),ui.INK)
