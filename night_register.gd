extends RefCounted

# The dedication and garden tickets stay in the Sunday book. These
# twelve entries come from actual records, including in older saves.
const GUIDE = preload("res://home_guide.gd")
const COUNT := 54
const OPENING := [
	"At dusk Marta came to the platform with a little iron key. The lock it fitted was two towns away.",
	"Inés was counting the last crates when a girl in a blue apron came running down the orchard road.",
	"Mr. Bell stopped the orchestra halfway through a reel. Someone was knocking on the stage door."
]
const NOTES := [
	[
		"The foundry had made a tiny cradle for the hospital. Both shifts came to see it loaded. Nobody thought to grease the rockers until the baby woke up.",
		"A tin kettle from Red Bluff went out full of nails. It came back from Cottonwood full of soup for the night nurse.",
		"The smith sent a little iron horse. In Silver Bend the players fitted it with a velvet saddle and a mane of black thread."
	],[
		"The orchard sent peaches in a box with a broken hinge. At Red Bluff the apprentices fixed it and made a music box of the lid.",
		"Both orchard crews had packed supper for the ward. Dr. Chen sent the second basket down the hall to the families waiting on the stairs.",
		"A crate of apples went up to Silver Bend. The seamstress sent it on with a small cloth rabbit tucked between every pair of apples."
	],[
		"The theatre sent a paper pattern to Red Bluff. By the next train six tin stars were turning slowly above the children’s beds.",
		"Silver Bend sent the curtain from last winter’s play. Inés cut it into little bags and filled them with lavender for the pillows.",
		"Two companies came out of Silver Bend, each expecting to play the ward alone. By the second song they were taking turns at the foot of every bed."
	]
]
const STORE_NOTES := [
	"The Red Bluff store sent six tin whistles to the children’s room. By midnight the engineer had answered every one.",
	"The Cottonwood clerk wrapped each pear in a page from the store ledger. Dr. Chen found his old school account under the biggest one.",
	"The Silver Bend store had saved every scrap of cloth from the curtains. The children’s new quilt has a little train with twenty-seven cars."
]
const CLOSE := [
	"Marta pocketed the key. The nurse had left the door open for the families on the last train.",
	"The girl had come for her father. Inés walked her to the carriage and gave her the seat by the window.",
	"The night nurse wanted one more song. Mr. Bell led the orchestra down the road and finished the reel beneath her window."
]

static func extra(m) -> int:
	return 12-m.week.best.count(0)-m.hospital.best.count(0)

static func total(m) -> int:
	# Only the Sunday book and its unlocked chapters use the full base.
	return COUNT-12+extra(m)

static func next(m) -> String:
	if 0 in m.week.best: return "Founders’ Week"
	if 0 in m.hospital.best: return "Valley Hospital"
	return "The night register"

static func prompt(m) -> String:
	var i: int = m.week.best.find(0)
	if i>=0: return "Build the model village    •    "+m.DAYS[6+i]
	i = m.hospital.best.find(0)
	if i>=0: return "Open the "+m.DAYS[12+i].to_lower()+"    •    Earn passenger fares"
	return "Read the last entry    •    See what each town earned"

static func ready(c) -> bool:
	return c.markets.job<0 and c.markets.available(c) and c.markets.hospital.unlocked(c.markets) and total(c.markets)==COUNT

static func story(c) -> Array:
	var a: int = c.built[0]
	var b: int = c.built[1]
	var train: String = "The "+c.NAMES[a]+" guild held the evening freight for one more parcel."
	if a!=b: train = c.NAMES[a]+" sent the engine and "+c.NAMES[b]+" sent the crew. They held the train for one more parcel."
	var shop: int = c.markets.hospital.store
	var parcel: String = STORE_NOTES[shop] if shop>=0 else NOTES[c.built[4]][c.built[7]]
	return [OPENING[c.home]+" "+train,parcel,CLOSE[c.home]]

static func page(ui):
	var c = ui.s.council
	if not ready(c): return
	var m = c.markets
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("The night register    /    "+c.NAMES[c.home])
	ui.label(ui.sheet,"54 of 54 milestones    •    "+c.HOMES[c.home]+"    /    1887",17,ui.RED,true)
	for text in story(c): ui.copy(text).custom_minimum_size.x = 780
	ui.label(ui.sheet,"Booking bonuses from Founders’ Week and Valley Hospital",17,ui.GREEN,true)
	var towns := HBoxContainer.new()
	ui.sheet.add_child(towns)
	for i in 3:
		var card = ui.panel(towns,m.PAINT[i],7)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var column := VBoxContainer.new()
		card.add_child(column)
		var crop := AtlasTexture.new()
		crop.atlas = load("res://art/home_"+GUIDE.PHOTOS[i]+".jpg")
		crop.region = GUIDE.CROPS[i]
		var image := TextureRect.new()
		image.texture = crop
		image.custom_minimum_size = Vector2(200,80)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		column.add_child(image)
		var works: int = c.built.count(i)
		ui.label(column,c.NAMES[i]+("    /    1 work" if works==1 else "    /    %d works"%works),17,ui.CREAM,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ui.label(column,"Freight +$%d    •    Passengers +$%d"%[m.week.fee(i),m.hospital.fee(i)],15,ui.CREAM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gate = ui.game.headgate
	for i in 2:
		var chapter = m.week if not i else m.hospital
		var model = gate.toys.village if not i else gate.toys.house
		var name := "Model village" if not i else "Hospital"
		var gold := 0
		var replay := -1
		for j in 6:
			if chapter.best[j]==chapter.targets[j]: gold += 1
			elif replay<0: replay = j
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		var visit = ui.button(row,name+"    /    %d of 6 gold"%gold,model.visit.bind(ui),ui.GREEN)
		visit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if replay>=0:
			var task: String = m.DAYS[6+6*i+replay]
			var title: String = "Replay "+task+"    •    Best %d    /    Gold in %d"%[chapter.best[replay],chapter.targets[replay]]
			ui.button(row,title,chapter.start.bind(ui,replay),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	var title := "M    Mixed shift    /    Pair eight trains"
	if m.mixed.history or m.mixed.plan: title = "M    Shift %d    /    %d of 8 run"%[m.mixed.number,m.mixed.history.size()]
	var play = ui.button(row,title,ui.open.bind("mixed_shift"),ui.RED)
	play.name = "NextChapter"
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Esc    The Sunday book",ui.open.bind("sunday_book"),ui.INK)
