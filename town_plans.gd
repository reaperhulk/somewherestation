extends RefCounted

const Guide = preload("res://home_guide.gd")
const WORK = preload("res://booking_preview.gd").WORK
const PRICE := 90
const FEE := 3
const LOAD := [[0],[3,5],[2]]
const UNLOAD := [[1,2],[0,2],[4,5]]
const ROUTES := [
	"Iron    /    Red Bluff alone, then another town alone",
	"Apples    /    Two stops via Cottonwood, then west or Bend alone",
	"Crew    /    Silver Bend alone, then two stops via the Bend"
]
const GOODS := ["iron","apples","the crew"]
var focus := -1
var partner := -1
var loaded := false
var candidate := -1

func restore(s,data):
	if not data is Array or data.size()!=3 or s.day<2: return
	if not data[0] is int or not data[1] is int or not data[2] is bool: return
	if data[0] in range(3) and s.stamps[data[0]]<3: focus = data[0]
	if data[1] in range(3) and s.stamps[data[1]]==3:
		partner = data[1]
		loaded = data[2] and s.council.home>=0 and s.council.built.size()<9

func complete(s,town: int,notes: Array):
	if focus!=town or s.stamps[town]!=3: return
	focus = -1
	if partner<0:
		partner = town
		notes.append(s.TOWNS[town]+" signed a permanent freight contract.")

func choose(ui,i: int):
	var s = ui.s
	if s.stamps[i]<3:
		focus = -1 if i==focus else i
	else: return
	ui.close()
	ui.game.store_progress()

func hire(ui,i: int):
	var s = ui.s
	if partner>=0 or s.stamps.min()!=3 or s.funds<PRICE: return
	s.funds -= PRICE
	partner = i
	ui.close()
	ui.game.store_progress()

func picks_up(line: int) -> bool:
	return partner>=0 and line in LOAD[partner]

func destination(line: int) -> int:
	if not loaded or line not in UNLOAD[partner]: return -1
	return line-4 if partner==2 else line

func apply(line: int,cargo: Array):
	var town := destination(line)
	if town<0: return
	cargo[partner] += 2
	cargo[town] += 2

func arrive(c,line: int,notes: Array):
	var town := destination(line)
	if town>=0:
		loaded = false
		notes.append("Freight exchange with "+c.NAMES[town]+"    /    +2 "+c.GOODS[partner]+" and +2 "+c.GOODS[town])
	elif not loaded and picks_up(line):
		loaded = true
		notes.append("Aboard from "+c.NAMES[partner]+"    /    "+GOODS[partner])

func tip(c,line: int) -> String:
	if partner<0 or c.built.size()>=9: return ""
	if picks_up(line) and not loaded: return "Collect "+GOODS[partner]+" for "+c.NAMES[partner]
	var town := destination(line)
	if town>=0: return "Freight exchange    •    +2 "+c.GOODS[partner]+" and +2 "+c.GOODS[town]
	return ""

func page(ui):
	var s = ui.s
	var c = s.council
	ui.sheet.add_theme_constant_override("separation",6)
	var hiring: bool = partner<0 and s.stamps.min()==3
	ui.heading("Town plans" if partner<0 else "Freight partner    /    "+s.TOWNS[partner])
	if hiring:
		ui.copy("All three towns are built. Choose one permanent freight partner for $%d. You have $%d."%[PRICE,s.funds])
	elif partner<0:
		ui.copy("Put a town’s train first. Finish its third project while prioritized to sign it as your permanent freight partner for free. Switch anytime until then.")
	else:
		ui.copy("Send freight to "+s.TOWNS[partner]+" with passengers for another town to earn $%d extra. Your railway home is a separate choice."%FEE)
	if partner<0:
		ui.copy("Carry partner freight with another town’s passengers for +$%d."%FEE)
	if c.built.size()<9:
		if loaded:
			ui.copy("Aboard    /    "+GOODS[partner]+"    →    "+c.NAMES[UNLOAD[partner][0]]+" or "+c.NAMES[UNLOAD[partner][1]]+". Earn two supplies from each town.")
		else:
			ui.copy("Choose a home separately. Each partner route then earns +2 supplies per town.")
	for i in 3:
		var n: int = s.stamps[i]
		var title: String = s.TOWNS[i]+"    /    %d of 3"%n
		var next: String = "   •   ".join(WORK[i])
		var action := "Freight partner" if partner==i else "Complete"
		if n<3:
			next = WORK[i][n]+"    →    "+ui.chapter.REWARDS[i][n]
			action = "Clear priority" if focus==i else "Prioritize"
		elif hiring: action = "Review contract    /    $%d"%PRICE
		if c.built.size()<9 and (partner==i or (partner<0 and (hiring or n<3))):
			next += "\n"+ROUTES[i]
		var callback := confirm.bind(ui,i) if hiring else choose.bind(ui,i)
		var b: Button = ui.button(ui.sheet,title+"    •    "+action+"\n"+next,callback,ui.GREEN if i in [focus,partner] else ui.INK)
		b.disabled = n==3 and not hiring
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("h_separation",18)
		b.add_theme_constant_override("icon_max_width",150)
		var photo := AtlasTexture.new()
		photo.atlas = load("res://art/home_"+Guide.PHOTOS[i]+".jpg")
		photo.region = Guide.CROPS[i]
		b.icon = photo
	ui.button(ui.sheet,"Back to the railway",ui.close,ui.INK)

func confirm(ui,i: int):
	candidate = i
	ui.open("freight_contract")

func contract(ui):
	var i := candidate
	ui.heading("Sign with "+ui.s.TOWNS[i]+"?")
	ui.copy("This contract is permanent. Only freight for "+ui.s.TOWNS[i]+" with passengers for another town earns the extra $%d."%FEE)
	ui.button(ui.sheet,"Sign permanently    /    $%d"%PRICE,hire.bind(ui,i),ui.RED).disabled = ui.s.funds<PRICE
	ui.button(ui.sheet,"Compare towns",ui.open.bind("town_plans"),ui.INK)
