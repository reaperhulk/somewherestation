extends RefCounted

const NOTES := {
	"local":"The porter punched a circle out of my ticket. I held it up to the window and watched the whole valley go by through that little hole.",
	"bend":"Mr. Bell counted us in with his cornet. The lift squeaked on the third beat. He stopped us twice until it came in on time.",
	"east":"The pupils measured the train in desks. They got as far as the baggage door before the teacher asked for her classroom back.",
	"west":"A flour sack riding on the dock cart split at the seam. For an hour we could follow the porter’s white footprints all over Red Bluff.",
	"limited":"The children at Cottonwood asked what lay beyond the western bridge. I gave them the red dust on my cuffs for their collection.",
	"canyon":"A little girl at the Bluff asked me to take her whistle to Silver Bend. I whistled it at the lift. Somebody up there knew the second half.",
	"flyer":"Dr. Chen wrapped the garden seeds in a page from her ledger. Mrs. Reed planted them in the same neat columns, right down to the total.",
	"halt":"We stopped for a man with a pie on his knees. He wanted a ride as far as the first bend where his wife could see him from the porch.",
	"flats":"A robin took a bath in the spill from the spout. We waited for it to finish one wing. It waited for us to leave before it did the other."
}
const AGAIN := {
	"local":"The porter kept the little circles. His daughter glued them to a sheet of dark blue paper. She’s got the whole night sky above her bed.",
	"bend":"The lift ran silent today. Mr. Bell had to borrow a chair from the schoolhouse and lean back on it for the squeak.",
	"east":"They measured us again, this time in children holding hands. I asked how long we were. ‘Everyone but Tom.’ Tom was the engine.",
	"west":"I came upon white footprints again. This time the porter had walked through a chalk hopscotch court. He came back to finish his turn.",
	"limited":"The class sent back a stoppered bottle of rain. It was meant for the dust on my cuffs. I tipped it over a thirsty little pine by the bridge.",
	"canyon":"The girl came to the lift with us. Halfway through her whistle a canary in the hoist house took up the tune. She stayed for three more lifts.",
	"flyer":"Mrs. Reed handed me a row of radishes tied up with red thread. Dr. Chen entered them in her ledger under ‘Fees received.’",
	"halt":"The man’s wife met us at the bend with two forks. He passed out the pie. She passed in a slice and told me to mind the pits.",
	"flats":"The robin was waiting for us at the spout. A boy had put a chipped saucer under the drip. This time she brought the whole family."
}
const NEEDS := {
	"local":"The local circles the valley on any two tickets.",
	"bend":"Finish the Silver Bend bandstand to open the flag stop.",
	"east":"Finish the corral and schoolhouse at Cottonwood.",
	"west":"Build the general store to send freight over the western trestles.",
	"limited":"Build the general store and finish the Cottonwood schoolhouse.",
	"canyon":"Build the general store and finish the Silver Bend bandstand.",
	"flyer":"Light Main Street and attend the dedication.",
	"halt":"Open the five Bluff Street shops, then deliver all ten return parcels.",
	"flats":"Bring in all six varieties of apples on trains to Cottonwood."
}
var back := false
var order := []
var turn: Button
var tune: Button
var title: Label
var intro: Label
var cells := []
var note: Label
var advice: Label
var action: Button
var selected := -1
var key := -1

func build(ui, from_counter := false):
	var book = ui.s.register
	title = ui.label(ui.sheet,"Conductor’s pass    /    %d of 9"%book.punches.size(),29,ui.INK,true)
	ui.copy("“Nine holes in my ticket. I put it against the lamp tonight and saw the valley full of stars.”" if book.punches.size()==9 else "Ride each service to punch its ticket and read a line from the conductor’s diary.")
	intro = ui.sheet.get_child(-1)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	ui.sheet.add_child(grid)
	for i in 9:
		var train: String = book.LINES[i]
		var date: int = book.punches.get(train,0)
		var text: String = ui.branch_jobs.TRAINS[train]+"\n"+("●    Day %d"%date if date else "○    Unpunched")
		var cell = ui.button(grid,text,choose.bind(ui,i),ui.GREEN if date else ui.INK)
		cell.custom_minimum_size = Vector2(238,66)
		cell.focus_entered.connect(choose.bind(ui,i))
		cells.append(cell)
	note = ui.label(ui.sheet,"",18,ui.INK,true)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.y = 84
	advice = ui.label(ui.sheet,"",16,ui.GREEN)
	action = ui.button(ui.sheet,"",plan.bind(ui),ui.RED)
	if book.punches:
		var bar := HBoxContainer.new()
		ui.sheet.add_child(bar)
		if not from_counter:
			ui.button(bar,"Inspect the paper pass",inspect.bind(ui)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if book.punches.size()==9:
			order = book.first_rides()
			order.reverse()
			turn = ui.button(bar,"Turn over    /    %d of 9"%book.crossings.size(),flip.bind(ui),ui.RED)
			turn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tune = ui.button(bar,"Play Nine Little Windows",listen.bind(ui))
		tune.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tune.disabled = ui.game.porch_music.unavailable(ui.game)
		if tune.disabled: tune.tooltip_text = "Check Sound and Station music or wait for the band."
	if from_counter:
		ui.button(ui.sheet,"Back to the counter    /    Esc",ui.close,ui.INK)
	else:
		ui.button(ui.sheet,"Back to the register    /    Esc",ui.open.bind("register"),ui.INK)

func flip(ui):
	var book = ui.s.register
	back = not back
	title.text = "Second crossings    /    %d of 9"%book.crossings.size() if back else "Conductor’s pass    /    9 of 9"
	turn.text = "First journeys" if back else "Turn over    /    %d of 9"%book.crossings.size()
	intro.text = "“Nine holes in my ticket. I put it against the lamp tonight and saw the valley full of stars.”"
	if back:
		intro.text = "Retrace your first journeys from last to first. Take other trains as often as you like between entries."
		if book.crossings.size()==9:
			intro.text = "“I came home with the same nine holes. Now when I look through one I know who’s looking back.”"
	tune.text = "Play the return journey" if back and book.crossings else "Play Nine Little Windows"
	for i in 9:
		var train: String = book.LINES[i]
		var j := order.find(train)
		var stamp := "●    Day %d"%book.punches[train]
		if back:
			stamp = "%d    /    "%(j+1)+("Day %d"%book.crossings[j] if j<book.crossings.size() else ("Next" if j==book.crossings.size() else "Later"))
		cells[i].text = ui.branch_jobs.TRAINS[train]+"\n"+stamp
		cells[i].add_theme_stylebox_override("normal",ui.box(ui.GREEN if not back or j<book.crossings.size() else ui.INK,6,11))
	var index := selected
	selected = -1
	if back: index = book.LINES.find(order[mini(8,book.crossings.size())])
	cells[index].grab_focus()
	choose(ui,index)

func listen(ui):
	var returning: bool = back and not ui.s.register.crossings.is_empty()
	ui.view(ui.game.pass_view.bind(selected,returning))
	ui.game.scenery.counter.play_pass(ui.game,returning)

func inspect(ui):
	ui.view(ui.game.pass_view.bind(selected,back))

# Try the same departure checks as the station desk. Prefer keeping a
# booking, then completing requests, then the highest fare.
func suggest(ui, train: String) -> int:
	var keys := fares(ui,train)
	return keys[0] if keys else -1

func fares(ui, train: String) -> Array:
	var s = ui.s
	if s.album.selected>=0 and train!="local": return []
	var trip := {"done":7,"council":s.council,"level":s.level,"stamps":s.stamps,"album":s.album,"seeds":s.seeds,
		"celebrated":s.celebrated,"district":s.district,"juniper":s.juniper,
		"parcels":s.parcels,"bluff_street":s.bluff_street}
	var scores := {}
	for k in 9:
		var p := k/3
		var f := k%3
		if not s.available_pair(p,f): continue
		trip.manifest = [p,f]
		if not ui.branch_jobs.stops(trip,ui.game.flats!=null).has(train): continue
		var kept := int(s.manifest[0]==p)+int(s.manifest[1]==f)
		var value: int = kept*10000+s.charter.awards(s,p,f).size()*1000+s.pair_quote(p,f)
		scores[k] = value
	var keys := scores.keys()
	keys.sort_custom(func(a,b): return scores[a]>scores[b] if scores[a]!=scores[b] else a<b)
	return keys

func choose(ui, i: int):
	if ui.page!="route_pass" or selected==i: return
	if selected>=0:
		var punched: bool = ui.s.register.punches.has(ui.s.register.LINES[selected])
		if back: punched = order.find(ui.s.register.LINES[selected])<ui.s.register.crossings.size()
		cells[selected].add_theme_stylebox_override("normal",ui.box(ui.GREEN if punched else ui.INK,6,11))
	selected = i
	var cell = cells[i]
	cell.add_theme_stylebox_override("normal",ui.box(ui.RED,6,11))
	action.focus_neighbor_top = action.get_path_to(cell)
	action.focus_previous = action.focus_neighbor_top
	var s = ui.s
	var train: String = s.register.LINES[i]
	key = suggest(ui,train)
	if back:
		var j := order.find(train)
		if j<s.register.crossings.size():
			note.text = "“"+AGAIN[train]+"”"
		elif j==s.register.crossings.size():
			note.text = "Preview the tickets, book and fill the tender. Press Shift 4 and choose "+ui.branch_jobs.TRAINS[train]+" to read the rest of this story."
		else:
			note.text = "This is journey %d. Next up is %s. You can still ride this train today."%[j+1,ui.branch_jobs.TRAINS[s.register.homeward()]]
	elif s.register.punches.has(train):
		note.text = "“"+NOTES[train]+"”"
	elif key<0 or train=="local":
		note.text = NEEDS[train]
	else:
		note.text = "Book the tickets below and fill the tender. Press Shift 4 and choose "+ui.branch_jobs.TRAINS[train]+" to punch this ticket."
	if key<0:
		advice.text = "Complete the photograph on the local." if s.album.selected>=0 else ("Finish the donation or cancel it in Town." if s.district.pledge>=0 else "See the railway map for town projects.")
		action.text = "Railway map"
	else:
		advice.text = "%s passengers    •    %s freight    •    %s seconds"%[s.TOWNS[key/3],s.TOWNS[key%3],ui.branch_jobs.TIMES[train]]
		action.text = "Preview tickets    /    "+ui.branch_jobs.TRAINS[train]

func plan(ui):
	if ui.page!="route_pass": return
	if key<0: ui.open("atlas")
	else: ui.preview_route(key)
