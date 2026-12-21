extends RefCounted

# In charter order. A tag follows its shipment even if the passenger
# takes a later train. Older, undated deliveries can still be visited.
const TAGS := [
	["One stake needs to stand out on the canyon rim. What should the porter tie to it?",
	 "A little brass bell","A strip of white muslin",
	 "Marta loses the trail in the dusk. The wind rings the bell a few steps above her.",
	 "From the depot you can see the muslin flutter. Marta waves back with her hat."],
	["The tinsmith has slipped two offcuts under the cord. What shall he fold them into?",
	 "A tiny rain gutter","A rooster for the roof",
	 "Elena sets a jug beneath the spout. The first shower fills it to the blue stripe.",
	 "The rooster faces west all winter. Elena says he’s expecting family from California."],
	["The press comes with a box of spare type. Which ornament belongs at the top of the tray?",
	 "A pointing hand","A crescent moon",
	 "Edith prints a hand pointing to a lost dog notice. The dog sleeps under the sign.",
	 "Edith prints a moon beside the night timetable. The children color it in with yellow chalk."],
	["One post has a smooth face just wide enough for a name. What should the porter pencil there?",
	 "Ben’s gate","Visitors welcome",
	 "Ben swings on his gate until supper. Tomás adds a second hinge in the morning.",
	 "The first visitor is a calf from the next pasture. She brings two friends."],
	["The carpenter has left a little space beneath each desktop. What should he tuck inside?",
	 "A square of slate","A folded paper bird",
	 "Mrs. Reed asks for a sum. Nine slates rise together. One proudly reads five plus a horse.",
	 "By recess a whole flock hangs from the rafters. A breeze through the door sets it flying."],
	["The nursery sent a packet of seeds with the little trees. Which shall we slip into the sack?",
	 "Sunflowers","Sweet peas",
	 "Inés measures the trees against the sunflowers. By August the flowers are winning.",
	 "A pink vine climbs the orchard gate. Inés sends the first bunch back in the engineer’s cup."],
	["The music keeps curling up. What should the porter put inside the roll?",
	 "A spare drumstick","A length of cane",
	 "Mr. Bell hands the stick to a girl on the steps. She brings the band in on the very first beat.",
	 "The youngest player cuts a whistle from the cane. A quail answers from the arroyo."],
	["Ramón wants a mark on the pipe that goes nearest the spring. Which mark shall we paint?",
	 "A blue fish","A little arrow",
	 "A boy follows the fish uphill. Ramón gives him the first drink from the new line.",
	 "Ramón copies the arrow on every bend. You can follow the water all the way to the square."],
	["The nurse has room for one more bundle in the clinic crate. What should go on top?",
	 "Soft flannel","A stack of picture cards",
	 "Dr. Chen stitches a pocket in the flannel blanket. A small patient puts his wooden train to bed.",
	 "The waiting room falls quiet. A little girl is telling a story from the pictures, one card at a time."]
]
var choices := [-1,-1,-1,-1,-1,-1,-1,-1,-1]
var aboard := -1

func board(s, town: int):
	aboard = -1
	if not s.celebrated and s.stamps[town]<3 and s.charter.held[town]!=s.charter.GOODS:
		aboard = town*3+s.stamps[town]

func available(s, i: int) -> bool:
	if i not in range(9): return false
	return i%3<s.stamps[i/3] or (i%3==s.stamps[i/3] and s.charter.held[i/3]==s.charter.GOODS)

func choose(s, i: int, pick: int) -> bool:
	if not available(s,i) or choices[i]>=0 or pick not in [0,1]: return false
	choices[i] = pick
	return true

func restore(s, data: Variant):
	if not data is Array or data.size()!=9: return
	for i in 9:
		if data[i] is int: choose(s,i,data[i])

func page(ui, i: int):
	var s = ui.s
	var tag: Array = TAGS[i]
	var day: int = s.charter.freight_day(s,i)
	ui.heading("Freight tag    /    "+s.CARGO[i/3][i%3])
	var card = ui.panel(ui.sheet,"fff1d4",16)
	var row := HBoxContainer.new()
	card.add_child(row)
	row.add_theme_constant_override("separation",22)
	var image := TextureRect.new()
	image.texture = brand(i)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.custom_minimum_size = Vector2(176,176)
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(image)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation",10)
	row.add_child(words)
	ui.label(words,s.TOWNS[i/3]+("    /    Day %d"%day if day else "    /    Archives"),19,ui.RED,true)
	var note = ui.label(words,tag[0],18,ui.INK)
	note.custom_minimum_size.x = 400
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui.label(words,"For "+s.letters.WRITERS[i]+"    •    %d of 9 marked"%(9-choices.count(-1)),16,ui.GREEN,true)
	var pick: int = choices[i]
	if pick<0:
		ui.copy("Mark the tag now or come back later. Both choices travel free.")
		for n in 2: ui.button(ui.sheet,tag[n+1],ui.mark_tag.bind(n),ui.GREEN if n==0 else ui.RED)
	else:
		ui.label(ui.sheet,tag[pick+1],19,ui.GREEN,true)
		if i%3<s.stamps[i/3]: ui.copy(tag[pick+3])
		else: ui.copy("The porter has put your tag on the shipment. Bring "+s.PEOPLE[i/3][i%3]+" to "+s.TOWNS[i/3]+" to hear how it turns out.")
	if ui.tag_return in ["tag_album","boxcar"] and i%3==s.stamps[i/3]:
		ui.button(ui.sheet,"Preview connection    /    "+s.TOWNS[i/3],ui.preview_route.bind(s.charter.route(s,i/3)))
	if i==1 and pick>=0 and i%3<s.stamps[0] and ui.game.bluff and not ui.game.moving:
		ui.button(ui.sheet,"Visit the Ortegas",ui.view.bind(ui.game.ortega_view),ui.RED)
	ui.home_note_button(i)
	var back := "the train"
	if ui.tag_return=="west": back = "Red Bluff"
	if ui.tag_return=="depot_copy": back = "the depot copy"
	if ui.tag_return=="boxcar": back = "the boxcar"
	if ui.tag_return=="tag_album": back = "freight tags"
	if ui.tag_return=="note_index": back = "passenger notes"
	if ui.tag_return=="waybill": back = "the waybill"
	elif ui.tag_return=="answer": back = "the letter"
	ui.button(ui.sheet,"Back to "+back+"    /    Esc",ui.leave_tag,ui.INK)

# The porter's last round follows the three packages sent to each town.
# Reconstruct it from the nine marks so older saves need no extra flags.
const ROUND := [
	["The bell on the rim rings me into Red Bluff.", "A white pennant shows me the last turn into Red Bluff."],
	["Elena fills my cup from the rain jug.", "Elena’s tin rooster points me down the street."],
	["A printed hand directs me to the press, where Edith has my paper folded.", "Edith has saved me a night timetable with a yellow moon."],
	["At Ben’s gate I have to wait for the swing to stop.", "The gate says visitors are welcome. A calf comes along to make sure."],
	["The children lend me a slate for my sums.", "A paper bird comes sailing out of the schoolhouse."],
	["I find Inés by following a row of sunflowers taller than my hat.", "Inés pins a sweet pea to my lapel for the ride home."],
	["At Silver Bend a drumstick taps twice for the last dance.", "At Silver Bend the cane whistle calls us in for the last dance."],
	["A blue fish marks the spot where I stop to wash the dust off my boots.", "I follow the painted arrows to the fountain and wash my boots."],
	["At the clinic a child wakes his wooden train. Time we both went home.", "At the clinic a girl deals me a picture card. It shows a train coming home."]
]

func finished(s) -> bool:
	return -1 not in choices and s.stamps.min()>=3

func round_story(town: int) -> String:
	var lines := []
	for i in range(town*3,town*3+3):
		lines.append(ROUND[i][choices[i]])
	return " ".join(lines)

func title() -> String:
	return "Freight tags    /    %d of 9 marked"%(9-choices.count(-1))

func first(s) -> int:
	for i in 9:
		if choices[i]<0 and available(s,i): return i
	for town in 3:
		if s.charter.held[town]: return town*3+s.stamps[town]
	for town in 3:
		if s.stamps[town]<3: return town*3+s.stamps[town]
	return 0

func album(ui) -> Array:
	var s = ui.s
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading(title())
	if finished(s):
		var book = s.sketchbook
		if book.packed>=0:
			ui.copy("Sketchbook page %d    •    %s passengers and %s freight. Open the porter’s last round to preview the train."%[book.pages.size()+1,s.TOWNS[book.packed],s.TOWNS[book.route(s,book.packed)%3]])
		elif book.pages.size()==3:
			ui.copy("Your depot copy is bound. Open the porter’s last round to read the traveling sketchbook.")
		else:
			ui.copy("The porter has painted all nine choices on the boxcar. Follow him on his last round to send the traveling sketchbook.")
	else:
		ui.copy("Open a tag to mark it or read its story. Choose a shipment still due to preview a train. Each town fills its column from the top.")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	ui.sheet.add_child(grid)
	for name in s.TOWNS:
		var town = ui.label(grid,name,18,ui.GREEN,true)
		town.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cells := []
	for row in 3:
		for town in 3:
			var i := town*3+row
			var status := "Preview train"
			var color = ui.RED
			if available(s,i):
				status = "Mark tag"
				if choices[i]>=0:
					status = "Read story" if row<s.stamps[town] else "Needs passengers"
					color = ui.GREEN
			elif row>s.stamps[town]:
				status = "After stamp %d"%row
				color = ui.INK
			var cell = ui.button(grid,s.CARGO[town][row]+"\n"+status,ui.tag_cell.bind(i),color)
			cell.custom_minimum_size = Vector2(210,74)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.add_theme_font_size_override("font_size",15)
			cell.icon = brand(i)
			cell.expand_icon = true
			cell.add_theme_constant_override("icon_max_width",44)
			cells.append(cell)
	if finished(s): ui.button(ui.sheet,"The porter’s last round",ui.open.bind("porter_round"),ui.RED)
	ui.button(ui.sheet,ui.HomeNote.title(s),ui.open.bind("note_index"))
	if choices.count(-1)<9: ui.button(ui.sheet,"See the boxcar paintings",ui.view.bind(ui.game.marks_view))
	ui.button(ui.sheet,"Back to the train    /    Esc",ui.close,ui.INK)
	return cells

func brand(i: int) -> AtlasTexture:
	var badge := AtlasTexture.new()
	badge.atlas = preload("res://art/brands.png")
	badge.region = Rect2(i/3*256,i%3*256,256,256)
	badge.filter_clip = true
	return badge
