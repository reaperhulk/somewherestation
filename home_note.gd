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
	var art := AtlasTexture.new()
	art.atlas = preload("res://art/letters.png")
	art.region = Rect2(i%3*256,i/3*216,256,216)
	art.filter_clip = true
	picture.texture = art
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
	ui.button(ui.sheet,("Back to the window seat" if back=="seat" else "Back to the freight tag")+"    /    Esc",ui.open.bind(back),ui.INK)
