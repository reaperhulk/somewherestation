extends RefCounted

# Nine works always give home three sites. The other six are split
# between the neighbours, so there is either one leader or a three-way tie.
const ID := 56
const FAIR := 3
const TITLES := ["First shift","Orchard wagon","Curtain call","Valley fair"]
const RULES := [
	"A Red Bluff crew on its first leg opens the extra seats.",
	"A Cottonwood crew opens the extra seats when another group needs the same stop.",
	"A Silver Bend troupe on its last leg opens the extra seats.",
	"Groups from different towns can share the car. Take one from each town to fill it."
]
const LETTERS := [
	"Marta put the benches back on the tool wagon. “There’s room until the morning shift clocks in.”",
	"Inés tied the lunch baskets in pairs. “Two for the same platform? We can put them underneath.”",
	"Mr. Bell swept the costumes off the seats. “The show’s over. Who’s riding back with us?”",
	"The three stationmasters each sent a bench. No two were quite the same height."
]

static func kind(c) -> int:
	for town in 3:
		if c.built.count(town)>=4: return town
	return FAIR

static func rule(city: int) -> String:
	return TITLES[city]+"    •    "+RULES[city]+" Take up to three groups on the route. Otherwise use ordinary seats."

# Never displace a passenger for a bonus. If the special can't increase
# capacity, leave the usual local and through boarding rules in charge.
static func board(c,o,pos: Array,mask: int) -> Array:
	var city: int = o.special
	var seats := []
	var origins := 0
	var stops := 0
	var repeat := 0
	var orchard := 0
	var invited := false
	for row in 3:
		if pos[row]==6: continue
		var bit := 1<<int(o.stops[6*row+pos[row]])
		if not bit&mask: continue
		var origin: int = c.built[3*row+pos[row]/2]
		origins |= 1<<origin
		repeat |= stops&bit
		stops |= bit
		seats.append(row)
		if origin!=city: continue
		match city:
			0: invited = invited or pos[row]%2==0
			1: orchard |= bit
			2: invited = invited or pos[row]%2==1
	if seats.size()<2: return []
	if city==FAIR: invited = origins==7 if seats.size()==3 else (origins&(origins-1))!=0
	if city==1: invited = bool(orchard&repeat)
	return seats if invited else []

static func page(ui,practice: bool):
	var planner = ui.chapter.board.planner
	var c = planner.forecast(ui.s.council) if practice else ui.s.council
	var o = c.outings
	var city := kind(c)
	ui.heading(TITLES[city]+"    /    "+("Nine works forecast" if practice else "Spring special"))
	var counts := []
	for i in 3: counts.append(c.NAMES[i]+"   ×"+str(c.built.count(i)))
	ui.label(ui.sheet,"      /      ".join(counts),18,ui.GREEN,true)
	ui.copy(LETTERS[city]).custom_minimum_size.x = 775
	ui.copy("Four or more works in a town unlock its train. Three in each town open the Valley fair.").custom_minimum_size.x = 775
	for i in 4:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		var color = ui.RED if i==city else ui.INK
		ui.label(row,("◆  " if i==city else "     ")+(c.NAMES[i] if i<3 else "All towns"),16,color,true).custom_minimum_size.x = 155
		ui.label(row,RULES[i],16,color).custom_minimum_size.x = 618
	ui.copy("When the rule applies, take up to three groups bound for stops on your train. Otherwise, ordinary seats apply. Compare gold targets below.").custom_minimum_size.x = 775
	if not practice:
		ui.copy("Finish for a depot painting, +$1 per booking and help on the host’s unopened autumn letter.").custom_minimum_size.x = 775
		ui.label(ui.sheet,c.mail.RULES[city],16,ui.GREEN,true)
	var sample = o.get_script().new()
	sample.sponsor = planner.preview_host if practice else o.sponsor
	for host in 3:
		sample.prepare(c,host)
		var normal: int = sample.target
		sample.prepare(c,host,ID)
		var summary: String = o.EVENTS[host]+"    /    Ordinary %d    •    "%normal+TITLES[city]+" %d trains"%sample.target
		if not practice and o.panels&(1<<host): summary += "    ★    +$1"
		if practice: ui.label(ui.sheet,summary,18,ui.GREEN,true)
		else: ui.button(ui.sheet,str(host+1)+"    "+summary,o.start.bind(ui,host,ID),ui.GREEN if sample.target<normal else ui.INK)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if not practice: ui.button(row,"Shift W    View plate",ui.view.bind(ui.game.tender_view.bind(true)),ui.GREEN)
	if not practice and o.panels: ui.button(row,"V    Depot paintings",ui.game.enamel_view,ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Esc    Back to coaches",ui.open.bind("coach_forecast" if practice else "spring_coaches"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
