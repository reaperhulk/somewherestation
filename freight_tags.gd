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
	var print := AtlasTexture.new()
	print.atlas = preload("res://art/brands.png")
	print.region = Rect2(i/3*256,i%3*256,256,256)
	print.filter_clip = true
	image.texture = print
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
	var back := "the train"
	if ui.tag_return=="waybill": back = "the waybill"
	elif ui.tag_return=="answer": back = "the letter"
	ui.button(ui.sheet,"Back to "+back+"    /    Esc",ui.leave_tag,ui.INK)
