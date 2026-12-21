extends RefCounted

# One note per charter stamp. Each pair of lines follows one answer at
# the window, with the two freight marks in the same order as the tag.
const NOTES := [
	["The pass is a mile closer than I drew it. At that little dip in your line I heard my bell, just over my head.",
	"Look along your pencil line at noon. Right in the dip you’ll see a white speck. That’s where we start the road.",
	"I folded the map around the bell for the ride home. Every time I opened a mountain the whole coach looked up.",
	"I stitched a scrap of white cloth to the paper ridge. Blow across my desk and you can see which way the wind runs up there."],
	["The gutter drips onto the blue tile by the step. The dog comes home with four little blue reflections under his feet.",
	"The dog stands on the blue tile every morning and barks at the rooster. My boy says the bird will answer when it rains.",
	"The jug from the gutter sits under my blue tile by the stove. Tonight we made soup with a whole sky in it.",
	"The rooster’s shadow falls right on the kitchen tile at five. My boy has learned to tell supper by the tail."],
	["My apprentice printed a pointing hand beside the E on your ticket. She wants you to know exactly which letter is hers.",
	"We set a little moon above the E on your ticket. My apprentice calls it the evening edition, circulation one.",
	"Look under the eastbound times. The hand points to the first E my apprentice ever set straight. She’s saving that page.",
	"We put a moon beside the last eastbound E. At dusk the children come to see whether we printed the right shape."],
	["Ben left his hat of oats on the gatepost. The pony figured out how to swing the gate long before Ben did.",
	"Ben offered those three visiting calves a handful of oats. Now they read the welcome sign every morning at six.",
	"Ben whispers to the gate before he swings it open. The pony waits on the other side, one ear pressed to the boards.",
	"Ben whispered a welcome to our first visitor. The calf put her nose right up to his ear and gave him a very loud answer."],
	["Eight wheels on each of nine slates. I asked how many wheels altogether. ‘One mouse can’t drive all those trains.’",
	"The children folded a whole trainful of birds. The mouse who used to drive the coach has taken flying lessons.",
	"We tapped out the time between whistles on the new slates. By the second crossing the engineer was keeping time with us.",
	"A paper bird bobs at every tap of my pencil. The children say he can count all the way to the next whistle."],
	["I cut an apple across and held its star against a sunflower. Five rooms in one, a hundred in the other. Both full of tenants.",
	"I put a sweet pea in each little room of the apple star. The engineer carried it home in his cup, careful as a nest.",
	"The tallest sunflower took three whole ribbons of apple peel to measure. Next year we’ll need a taller ladder.",
	"The sweet peas curl round the gate just like that apple peel. I wore a tendril on my button all the way to market."],
	["We turned every chair to face the sunset. At one tap of the drumstick our little soloist played until the stars came out.",
	"The girl faced the window and played her solo. The cane whistle answered from the yard. Then the quail asked for a turn.",
	"Our conductor tapped your first two notes on the rail. Even the wrong one. That’s how the girl knows it’s time to come in.",
	"We tried your tune on the cane whistle. The quail has learned the wrong note too. We’ve decided to keep it."],
	["We painted a fish at each end of the green line on my map. My brother says that’s the shortest river he ever saw.",
	"The arrows run from one cottonwood to the next. In the afternoon you can follow the water without once leaving the shade.",
	"My brother’s mule will drink only from the pipe with the blue fish. He’s asked me to paint one in the bottom of her bucket.",
	"We followed the hoofprints and painted our arrows. At the last fork the mule took us straight to the feed store."],
	["Our nurse put a mint in the little train’s flannel pocket. This morning the engine had delivered it to the next bed.",
	"The nurse keeps the card with the peppermint stripes. She shows it to the new girls on their first day and opens the tin.",
	"Every pocket on the blanket has a name now. Our nurse calls the roll and the wooden train stops at each one.",
	"Our nurse knows every child by name. She deals out the pictures and they take turns telling her how they got here."]
]

static func ready(s, i: int) -> bool:
	return i in range(9) and i%3<s.stamps[i/3] and s.seats.choices[i]>=0 and s.tags.choices[i]>=0

static func message(s, i: int) -> String:
	if not ready(s,i): return ""
	return NOTES[i][2*s.seats.choices[i]+s.tags.choices[i]]

static func journey(s, i: int) -> String:
	var coach: int = s.seats.days[i]
	var van: int = s.charter.freight_day(s,i)
	if not coach or not van: return "From the archives"
	if coach==van: return "On the same train    /    Day %d"%coach
	if coach<van: return "Coach on Day %d    •    Freight on Day %d"%[coach,van]
	return "Freight on Day %d    •    Coach on Day %d"%[van,coach]

static func show_note(ui, i: int, back: String):
	var s = ui.s
	ui.heading("A note from "+s.letters.WRITERS[i])
	var paper = ui.panel(ui.sheet,"fff1d4",16)
	var row := HBoxContainer.new()
	paper.add_child(row)
	row.add_theme_constant_override("separation",18)
	var picture := TextureRect.new()
	picture.texture = illustration(i)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = Vector2(192,162)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(picture)
	var words := VBoxContainer.new()
	row.add_child(words)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation",12)
	ui.label(words,s.TOWNS[i/3],20,ui.RED,true)
	var text = ui.label(words,message(s,i),18,ui.INK)
	text.custom_minimum_size.x = 380
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui.label(ui.sheet,journey(s,i),18,ui.GREEN,true)
	ui.copy("Window seat    /    "+s.seats.STORIES[i][1][s.seats.choices[i]])
	ui.copy("Freight tag    /    "+s.tags.TAGS[i][1+s.tags.choices[i]])
	var label := "the window seat" if back=="seat" else "the freight tag"
	if back=="note_index": label = "passenger notes"
	if back=="": label = "the train"
	ui.button(ui.sheet,"Back to "+label+"    /    Esc",ui.leave_note,ui.INK)

# The index uses the same town columns and stamp rows as the freight album.
# A split trip may unlock either choice before its matching stamp arrives.
enum Action { READ, SEAT, TAG, TRAIN }

static func action(s, i: int) -> Action:
	if ready(s,i): return Action.READ
	if s.seats.choices[i]<0 and s.seats.available(s,i): return Action.SEAT
	if s.tags.choices[i]<0 and s.tags.available(s,i): return Action.TAG
	return Action.TRAIN

static func total(s) -> int:
	var count := 0
	for i in 9:
		if ready(s,i): count += 1
	return count

static func title(s) -> String:
	return "Passenger notes    /    %d of 9"%total(s)

# Each town’s third stamp is its last delivery. A connecting train
# can finish two towns on the same day, even with opposite manifests.
static func style(s) -> int:
	var dates := [absi(s.charter.dates[2]),absi(s.charter.dates[5]),absi(s.charter.dates[8])]
	if 0 in dates: return 4
	var last: int = dates.max()
	return 3 if dates.count(last)>1 else dates.find(last)

static func binding(s) -> String:
	match style(s):
		4: return "Nine notes tucked in an old timetable. A scrap of blue ribbon still marks the page for Somewhere Station."
		3: return "Two towns finished on the same train. The porter ties the nine notes with two ribbons, one from each end of the platform."
		0: return "Edith prints a cover for all nine notes. In tiny type at the foot of the page she gives you credit for the deliveries."
		1: return "Inés ties the nine notes in a bundle with orchard twine. A pressed apple blossom slips out when you loosen the knot."
		_: return "Dr. Chen sends a peppermint tin just wide enough for all nine notes. A child has painted your engine on the lid."

static func index_page(ui) -> Array:
	var s = ui.s
	ui.heading(title(s))
	if total(s)==9:
		ui.copy(binding(s))
	else:
		ui.copy("Choose a window seat reply and mark the freight tag for each writer. Preview a town’s next train to earn the stamp that brings them together.")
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
			var step := action(s,i)
			var status: String = ["Read note","Window seat","Mark tag","Preview stamp %d"%(s.stamps[town]+1)][step]
			var tint = ui.GREEN if step==Action.READ else (ui.INK if step==Action.TRAIN else ui.RED)
			var cell = ui.button(grid,s.letters.WRITERS[i]+"\n"+status,ui.note_cell.bind(i),tint)
			cell.custom_minimum_size = Vector2(210,82)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.add_theme_font_size_override("font_size",15)
			cell.icon = illustration(i)
			cell.expand_icon = true
			cell.add_theme_constant_override("icon_max_width",68)
			cells.append(cell)
	if total(s)==9 and not ui.notes_from_barrel:
		ui.button(ui.sheet,"See the notes by the water tower",ui.view.bind(ui.game.bundle_view),ui.RED)
	if ui.notes_from_barrel:
		ui.button(ui.sheet,"Back to the water tower    /    Esc",ui.close,ui.INK)
	else:
		ui.button(ui.sheet,"Back to freight tags    /    Esc",ui.open.bind("tag_album"),ui.INK)
	return cells

static func illustration(i: int) -> AtlasTexture:
	var art := AtlasTexture.new()
	art.atlas = preload("res://art/letters.png")
	art.region = Rect2(i%3*256,i/3*216,256,216)
	art.filter_clip = true
	return art
